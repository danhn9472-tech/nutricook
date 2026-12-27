using System.Text.Json;
using backend.Common;
using backend.Data;
using backend.DTOs.Posts;
using backend.Entities;
using Microsoft.EntityFrameworkCore;

namespace backend.Services;

public class PostService : IPostService
{
    private static readonly HashSet<string> ValidRatings = new(StringComparer.OrdinalIgnoreCase) { "GOOD", "OK", "BAD" };
    private static readonly HashSet<string> ValidVisibilities = new(StringComparer.OrdinalIgnoreCase) { "FRIENDS", "GROUP", "ONLY_ME" };

    private readonly AppDbContext _db;
    private readonly IFileStorageService _fileStorage;

    public PostService(AppDbContext db, IFileStorageService fileStorage)
    {
        _db = db;
        _fileStorage = fileStorage;
    }

    public async Task<(bool Success, int StatusCode, string? Error, PostCreatedDto? Data)> CreatePostAsync(Guid userId, CreatePostDto dto)
    {
        if (dto.Image == null || dto.Image.Length == 0)
        {
            return (false, 400, "Ảnh món ăn là bắt buộc.", null);
        }
        if (dto.Image.Length > 10 * 1024 * 1024)
        {
            return (false, 400, "Kích thước ảnh tối đa là 10MB.", null);
        }

        var rating = dto.Rating.Trim().ToUpperInvariant();
        if (!ValidRatings.Contains(rating))
        {
            return (false, 400, "Đánh giá không hợp lệ. Chỉ chấp nhận: GOOD, OK, BAD.", null);
        }

        var visibility = string.IsNullOrWhiteSpace(dto.Visibility)
            ? "FRIENDS"
            : dto.Visibility.Trim().ToUpperInvariant();
        if (!ValidVisibilities.Contains(visibility))
        {
            return (false, 400, "Phạm vi chia sẻ không hợp lệ.", null);
        }

        var user = await _db.Users.FirstOrDefaultAsync(u => u.Id == userId);
        if (user == null)
        {
            return (false, 404, "Không tìm thấy người dùng.", null);
        }

        Guid? resolvedPlaceId = null;

        if (!dto.IsPrivateLocation)
        {
            if (dto.PlaceId.HasValue)
            {
                var placeExists = await _db.Places.AnyAsync(p => p.Id == dto.PlaceId.Value);
                if (!placeExists)
                {
                    return (false, 404, "Không tìm thấy địa điểm quán đã chọn.", null);
                }
                resolvedPlaceId = dto.PlaceId.Value;
            }
            else if (!string.IsNullOrWhiteSpace(dto.NewPlaceName))
            {
                if (!dto.Latitude.HasValue || !dto.Longitude.HasValue)
                {
                    return (false, 400, "Toạ độ GPS (latitude, longitude) là bắt buộc khi tạo quán mới.", null);
                }

                var trimmedName = dto.NewPlaceName.Trim();
                var lat = dto.Latitude.Value;
                var lng = dto.Longitude.Value;

                // Deduplication: check within 10m for same place name
                const double degreeDelta = 0.001;
                var nearbyCandidates = await _db.Places
                    .Where(p => p.Latitude >= lat - degreeDelta && p.Latitude <= lat + degreeDelta &&
                                p.Longitude >= lng - degreeDelta && p.Longitude <= lng + degreeDelta)
                    .ToListAsync();

                var existingPlace = nearbyCandidates.FirstOrDefault(p =>
                    string.Equals(p.Name.Trim(), trimmedName, StringComparison.OrdinalIgnoreCase) &&
                    GeoHelper.CalculateDistanceMeters(lat, lng, p.Latitude, p.Longitude) <= 10);

                if (existingPlace != null)
                {
                    resolvedPlaceId = existingPlace.Id;
                }
                else
                {
                    var newPlace = new Place
                    {
                        Name = trimmedName,
                        Address = dto.NewPlaceAddress?.Trim(),
                        Latitude = lat,
                        Longitude = lng,
                        CreatedByUserId = userId,
                        CreatedAt = DateTime.UtcNow
                    };
                    _db.Places.Add(newPlace);
                    resolvedPlaceId = newPlace.Id;
                }
            }
            else
            {
                return (false, 400, "Vui lòng chọn quán ăn hoặc bật chế độ Ẩn vị trí / Cơm nhà.", null);
            }
        }

        string imageUrl;
        string thumbnailUrl;
        try
        {
            (imageUrl, thumbnailUrl) = await _fileStorage.SaveFoodImageAsync(dto.Image);
        }
        catch (Exception)
        {
            return (false, 400, "Tệp tải lên không phải ảnh hợp lệ.", null);
        }

        var now = DateTime.UtcNow;
        var post = new FoodPost
        {
            UserId = userId,
            PlaceId = resolvedPlaceId,
            IsPrivateLocation = dto.IsPrivateLocation,
            ImageUrl = imageUrl,
            ThumbnailUrl = thumbnailUrl,
            Rating = rating,
            Caption = dto.Caption?.Trim(),
            Tags = dto.Tags,
            Visibility = visibility,
            CreatedAt = now
        };
        _db.FoodPosts.Add(post);

        // Update Streak (Vietnam UTC+7)
        var today = StreakHelper.TodayVietnam();
        if (user.LastPostDate == null)
        {
            user.CurrentStreak = 1;
            user.LastPostDate = today;
        }
        else if (user.LastPostDate == today.AddDays(-1))
        {
            user.CurrentStreak += 1;
            user.LastPostDate = today;
        }
        else if (user.LastPostDate < today.AddDays(-1))
        {
            user.CurrentStreak = 1;
            user.LastPostDate = today;
        }

        await _db.SaveChangesAsync();

        var response = new PostCreatedDto
        {
            Id = post.Id,
            PlaceId = post.PlaceId,
            IsPrivateLocation = post.IsPrivateLocation,
            ImageUrl = post.ImageUrl,
            ThumbnailUrl = post.ThumbnailUrl,
            Rating = post.Rating,
            Caption = post.Caption,
            Tags = post.Tags,
            Visibility = post.Visibility,
            CurrentStreak = user.CurrentStreak,
            CreatedAt = post.CreatedAt
        };

        return (true, 201, null, response);
    }

    public async Task<List<FeedPostDto>> GetFeedAsync(
        Guid userId, int page = 1, int pageSize = 20, Guid? groupId = null, Guid? targetUserId = null)
    {
        page = Math.Max(1, page);
        pageSize = Math.Clamp(pageSize, 1, 50);

        List<Guid> targetUserIds;
        if (targetUserId.HasValue)
        {
            if (targetUserId.Value == userId)
            {
                targetUserIds = new List<Guid> { userId };
            }
            else
            {
                var isFriend = await _db.Friendships
                    .AsNoTracking()
                    .AnyAsync(f => f.UserId == userId && f.FriendId == targetUserId.Value && f.Status == "ACCEPTED");

                if (!isFriend)
                {
                    return new List<FeedPostDto>();
                }
                targetUserIds = new List<Guid> { targetUserId.Value };
            }
        }
        else if (groupId.HasValue)
        {
            var isMember = await _db.ConversationMembers
                .AsNoTracking()
                .AnyAsync(cm => cm.ConversationId == groupId.Value && cm.UserId == userId);

            if (!isMember)
            {
                return new List<FeedPostDto>();
            }

            targetUserIds = await _db.ConversationMembers
                .AsNoTracking()
                .Where(cm => cm.ConversationId == groupId.Value)
                .Select(cm => cm.UserId)
                .ToListAsync();
        }
        else
        {
            var friendIds = await _db.Friendships
                .AsNoTracking()
                .Where(f => f.UserId == userId && f.Status == "ACCEPTED")
                .Select(f => f.FriendId)
                .ToListAsync();

            targetUserIds = friendIds;
            targetUserIds.Add(userId);
        }

        var posts = await _db.FoodPosts
            .AsNoTracking()
            .Where(fp => targetUserIds.Contains(fp.UserId) &&
                         (fp.UserId == userId || fp.Visibility != "ONLY_ME"))
            .OrderByDescending(fp => fp.CreatedAt)
            .Skip((page - 1) * pageSize)
            .Take(pageSize)
            .Select(fp => new
            {
                fp.Id,
                User = new FeedUserDto
                {
                    Id = fp.User.Id,
                    FullName = fp.User.FullName,
                    AvatarUrl = fp.User.AvatarUrl
                },
                Place = fp.Place == null
                    ? null
                    : new FeedPlaceDto
                    {
                        Id = fp.Place.Id,
                        Name = fp.Place.Name,
                        Address = fp.Place.Address,
                        Latitude = fp.Place.Latitude,
                        Longitude = fp.Place.Longitude
                    },
                fp.IsPrivateLocation,
                fp.ImageUrl,
                fp.ThumbnailUrl,
                fp.Rating,
                fp.Caption,
                fp.Tags,
                fp.CreatedAt
            })
            .ToListAsync();

        if (posts.Count == 0)
        {
            return new List<FeedPostDto>();
        }

        var postIds = posts.Select(p => p.Id).ToList();
        var myReactions = await _db.PostReactions
            .AsNoTracking()
            .Where(pr => postIds.Contains(pr.PostId) && pr.UserId == userId)
            .ToDictionaryAsync(pr => pr.PostId, pr => pr.ReactionType);

        return posts.Select(p => new FeedPostDto
        {
            Id = p.Id,
            User = p.User,
            Place = p.Place,
            IsPrivateLocation = p.IsPrivateLocation,
            ImageUrl = p.ImageUrl,
            ThumbnailUrl = p.ThumbnailUrl,
            Rating = p.Rating,
            Caption = p.Caption,
            Tags = ParseTags(p.Tags),
            CreatedAt = p.CreatedAt,
            MyReaction = myReactions.GetValueOrDefault(p.Id)
        }).ToList();
    }

    public async Task<(bool Success, int StatusCode, string? Error)> DeletePostAsync(Guid userId, Guid postId)
    {
        var post = await _db.FoodPosts.FirstOrDefaultAsync(fp => fp.Id == postId);
        if (post == null)
        {
            return (false, 404, "Không tìm thấy bài viết.");
        }

        if (post.UserId != userId)
        {
            return (false, 403, "Bạn không có quyền xóa bài viết này.");
        }

        _db.FoodPosts.Remove(post);
        await _db.SaveChangesAsync();

        var user = await _db.Users.FirstOrDefaultAsync(u => u.Id == userId);
        if (user != null)
        {
            await StreakHelper.RecalculateStreakAsync(_db, user);
            await _db.SaveChangesAsync();
        }

        return (true, 204, null);
    }

    public async Task<(bool Success, int StatusCode, string? Error)> AddReactionAsync(Guid userId, Guid postId, string reactionType)
    {
        var postExists = await _db.FoodPosts.AsNoTracking().AnyAsync(fp => fp.Id == postId);
        if (!postExists)
        {
            return (false, 404, "Không tìm thấy bài viết.");
        }

        var alreadyReacted = await _db.PostReactions
            .AsNoTracking()
            .AnyAsync(pr => pr.PostId == postId && pr.UserId == userId);

        if (alreadyReacted)
        {
            return (false, 409, "Bạn đã thả biểu cảm cho bài viết này rồi, không thể đổi hoặc gửi lại.");
        }

        _db.PostReactions.Add(new PostReaction
        {
            PostId = postId,
            UserId = userId,
            ReactionType = reactionType.Trim().ToUpperInvariant(),
            CreatedAt = DateTime.UtcNow
        });

        await _db.SaveChangesAsync();
        return (true, 201, null);
    }

    public async Task<(bool Success, int StatusCode, string? Error, List<PostReactionDto>? Data)> GetReactionsAsync(Guid userId, Guid postId)
    {
        var postOwnerId = await _db.FoodPosts
            .AsNoTracking()
            .Where(fp => fp.Id == postId)
            .Select(fp => (Guid?)fp.UserId)
            .FirstOrDefaultAsync();

        if (postOwnerId == null)
        {
            return (false, 404, "Không tìm thấy bài viết.", null);
        }

        if (postOwnerId.Value != userId)
        {
            return (false, 403, "Chỉ chủ bài viết mới có quyền xem danh sách biểu cảm.", null);
        }

        var reactions = await _db.PostReactions
            .AsNoTracking()
            .Where(pr => pr.PostId == postId)
            .OrderByDescending(pr => pr.CreatedAt)
            .Select(pr => new PostReactionDto
            {
                UserId = pr.UserId,
                FullName = pr.User.FullName,
                AvatarUrl = pr.User.AvatarUrl,
                ReactionType = pr.ReactionType,
                CreatedAt = pr.CreatedAt
            })
            .ToListAsync();

        return (true, 200, null, reactions);
    }

    private static List<string> ParseTags(string? tagsJson)
    {
        if (string.IsNullOrWhiteSpace(tagsJson))
        {
            return new List<string>();
        }
        try
        {
            return JsonSerializer.Deserialize<List<string>>(tagsJson) ?? new List<string>();
        }
        catch
        {
            return new List<string>();
        }
    }
}
