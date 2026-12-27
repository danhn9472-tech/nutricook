using System.Globalization;
using System.Text;
using backend.Common;
using backend.Data;
using backend.DTOs.Places;
using backend.Entities;
using Microsoft.EntityFrameworkCore;

namespace backend.Services;

public class PlaceService : IPlaceService
{
    private readonly AppDbContext _db;

    public PlaceService(AppDbContext db)
    {
        _db = db;
    }

    public async Task<List<PlaceSuggestionDto>> GetNearbySuggestionsAsync(
        Guid userId, double latitude, double longitude, double radiusMeters = 100)
    {
        radiusMeters = Math.Clamp(radiusMeters, 10, 500);
        const double degreeDelta = 0.005; // ~550m bounding box

        var candidatePlaces = await _db.Places
            .AsNoTracking()
            .Where(p =>
                p.Latitude >= latitude - degreeDelta && p.Latitude <= latitude + degreeDelta &&
                p.Longitude >= longitude - degreeDelta && p.Longitude <= longitude + degreeDelta)
            .ToListAsync();

        var nearby = candidatePlaces
            .Select(p => new
            {
                Place = p,
                Distance = GeoHelper.CalculateDistanceMeters(latitude, longitude, p.Latitude, p.Longitude)
            })
            .Where(x => x.Distance <= radiusMeters)
            .ToList();

        if (nearby.Count == 0)
        {
            return new List<PlaceSuggestionDto>();
        }

        var friendIds = await _db.Friendships
            .AsNoTracking()
            .Where(f => f.UserId == userId && f.Status == "ACCEPTED")
            .Select(f => f.FriendId)
            .ToListAsync();

        var placeIds = nearby.Select(x => x.Place.Id).ToList();

        var relevantPosts = await _db.FoodPosts
            .AsNoTracking()
            .Where(fp => fp.PlaceId.HasValue && placeIds.Contains(fp.PlaceId.Value) &&
                         (fp.UserId == userId || (friendIds.Contains(fp.UserId) && fp.Visibility == "FRIENDS")))
            .Select(fp => new { fp.PlaceId, fp.UserId, UserFullName = fp.User.FullName })
            .ToListAsync();

        var result = nearby.Select(x =>
        {
            var postsAtPlace = relevantPosts.Where(p => p.PlaceId == x.Place.Id).ToList();
            var userVisitCount = postsAtPlace.Count(p => p.UserId == userId);
            var friendsVisited = postsAtPlace
                .Where(p => p.UserId != userId)
                .Select(p => p.UserFullName)
                .Distinct()
                .ToList();

            return new PlaceSuggestionDto
            {
                Id = x.Place.Id,
                Name = x.Place.Name,
                Address = x.Place.Address,
                Latitude = x.Place.Latitude,
                Longitude = x.Place.Longitude,
                DistanceMeters = Math.Round(x.Distance, 1),
                UserVisitCount = userVisitCount,
                FriendsVisited = friendsVisited
            };
        })
        .OrderByDescending(s => s.UserVisitCount > 0 ? 2 : (s.FriendsVisited.Count > 0 ? 1 : 0))
        .ThenBy(s => s.DistanceMeters)
        .ToList();

        return result;
    }

    public async Task<List<PlaceSuggestionDto>> AutocompleteAsync(
        string query, double latitude, double longitude, int limit = 5)
    {
        var trimmed = query.Trim();
        if (trimmed.Length < 2)
        {
            return new List<PlaceSuggestionDto>();
        }

        limit = Math.Clamp(limit, 1, 15);
        var normalizedQuery = RemoveDiacritics(trimmed);
        var matches = await _db.Places
            .AsNoTracking()
            .Where(p => EF.Functions.ILike(p.Name, $"%{trimmed}%"))
            .Take(40)
            .ToListAsync();

        if (matches.Count < limit)
        {
            var candidates = await _db.Places
                .AsNoTracking()
                .OrderByDescending(p => p.CreatedAt)
                .Take(200)
                .ToListAsync();

            var existingIds = matches.Select(m => m.Id).ToHashSet();
            foreach (var p in candidates)
            {
                if (!existingIds.Contains(p.Id) &&
                    RemoveDiacritics(p.Name).Contains(normalizedQuery, StringComparison.OrdinalIgnoreCase))
                {
                    matches.Add(p);
                }
            }
        }

        return matches
            .Select(p => new PlaceSuggestionDto
            {
                Id = p.Id,
                Name = p.Name,
                Address = p.Address,
                Latitude = p.Latitude,
                Longitude = p.Longitude,
                DistanceMeters = Math.Round(
                    GeoHelper.CalculateDistanceMeters(latitude, longitude, p.Latitude, p.Longitude), 1)
            })
            .OrderBy(p => p.DistanceMeters)
            .Take(limit)
            .ToList();
    }

    private static string RemoveDiacritics(string text)
    {
        var normalized = text.Normalize(NormalizationForm.FormD);
        var sb = new StringBuilder(normalized.Length);
        foreach (var ch in normalized)
        {
            if (CharUnicodeInfo.GetUnicodeCategory(ch) != UnicodeCategory.NonSpacingMark)
            {
                sb.Append(ch switch
                {
                    'đ' => 'd',
                    'Đ' => 'D',
                    _ => ch
                });
            }
        }
        return sb.ToString().Normalize(NormalizationForm.FormC);
    }

    public async Task<PlaceTimelineDto?> GetPlaceTimelineAsync(Guid userId, Guid placeId)
    {
        var place = await _db.Places
            .AsNoTracking()
            .FirstOrDefaultAsync(p => p.Id == placeId);

        if (place == null)
        {
            return null;
        }

        var friendIds = await _db.Friendships
            .AsNoTracking()
            .Where(f => f.UserId == userId && f.Status == "ACCEPTED")
            .Select(f => f.FriendId)
            .ToListAsync();

        var posts = await _db.FoodPosts
            .AsNoTracking()
            .Where(fp => !fp.IsPrivateLocation &&
                         fp.PlaceId == placeId &&
                         (fp.UserId == userId || (friendIds.Contains(fp.UserId) && fp.Visibility != "ONLY_ME")))
            .OrderByDescending(fp => fp.CreatedAt)
            .Select(fp => new
            {
                fp.Id,
                fp.UserId,
                UserFullName = fp.User.FullName,
                UserAvatarUrl = fp.User.AvatarUrl,
                fp.ImageUrl,
                fp.Rating,
                fp.Caption,
                fp.CreatedAt
            })
            .ToListAsync();

        var isSavedByMe = await _db.SavedPlaces
            .AsNoTracking()
            .AnyAsync(sp => sp.UserId == userId && sp.PlaceId == placeId);

        return new PlaceTimelineDto
        {
            Place = new PlaceDetailDto
            {
                Id = place.Id,
                Name = place.Name,
                Address = place.Address,
                Latitude = place.Latitude,
                Longitude = place.Longitude,
                IsSavedByMe = isSavedByMe
            },
            MyTimeline = posts
                .Where(p => p.UserId == userId)
                .Select(p => new MyTimelinePostDto
                {
                    PostId = p.Id,
                    ImageUrl = p.ImageUrl,
                    Rating = p.Rating,
                    Caption = p.Caption,
                    CreatedAt = p.CreatedAt
                })
                .ToList(),
            FriendsPosts = posts
                .Where(p => p.UserId != userId)
                .Select(p => new FriendTimelinePostDto
                {
                    PostId = p.Id,
                    User = new TimelineUserDto
                    {
                        Id = p.UserId,
                        FullName = p.UserFullName,
                        AvatarUrl = p.UserAvatarUrl
                    },
                    ImageUrl = p.ImageUrl,
                    Rating = p.Rating,
                    Caption = p.Caption,
                    CreatedAt = p.CreatedAt
                })
                .ToList()
        };
    }

    public async Task<(bool Success, int StatusCode, string? Error, bool IsSaved)> ToggleSavePlaceAsync(
        Guid userId,
        Guid placeId)
    {
        var placeExists = await _db.Places.AsNoTracking().AnyAsync(p => p.Id == placeId);
        if (!placeExists)
        {
            return (false, 404, "Không tìm thấy địa điểm quán.", false);
        }

        var existing = await _db.SavedPlaces
            .FirstOrDefaultAsync(sp => sp.UserId == userId && sp.PlaceId == placeId);

        if (existing != null)
        {
            _db.SavedPlaces.Remove(existing);
            await _db.SaveChangesAsync();
            return (true, 200, null, false);
        }

        _db.SavedPlaces.Add(new SavedPlace
        {
            UserId = userId,
            PlaceId = placeId,
            CreatedAt = DateTime.UtcNow
        });
        await _db.SaveChangesAsync();
        return (true, 200, null, true);
    }
}
