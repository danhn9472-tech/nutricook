using backend.Data;
using backend.DTOs.Friends;
using backend.Entities;
using Microsoft.EntityFrameworkCore;

namespace backend.Services;

public class FriendService : IFriendService
{
    private readonly AppDbContext _db;

    public FriendService(AppDbContext db)
    {
        _db = db;
    }

    public async Task<List<FriendDto>> GetFriendsAsync(Guid userId)
    {
        return await _db.Friendships
            .AsNoTracking()
            .Where(f => f.UserId == userId && f.Status == "ACCEPTED")
            .OrderBy(f => f.Friend.FullName)
            .Select(f => new FriendDto
            {
                Id = f.Friend.Id,
                FullName = f.Friend.FullName,
                AvatarUrl = f.Friend.AvatarUrl,
                FriendCode = f.Friend.FriendCode
            })
            .ToListAsync();
    }

    public async Task<List<FriendDto>> GetPendingRequestsAsync(Guid userId)
    {
        return await _db.Friendships
            .AsNoTracking()
            .Where(f => f.FriendId == userId && f.Status == "PENDING")
            .OrderByDescending(f => f.CreatedAt)
            .Select(f => new FriendDto
            {
                Id = f.User.Id,
                FullName = f.User.FullName,
                AvatarUrl = f.User.AvatarUrl,
                FriendCode = f.User.FriendCode
            })
            .ToListAsync();
    }

    public async Task<(bool Success, int StatusCode, string? Error, FriendDto? Data)> ConnectByCodeAsync(Guid userId, string rawCode)
    {
        var code = NormalizeFriendCode(rawCode);
        if (string.IsNullOrWhiteSpace(code))
        {
            return (false, 400, "Mã kết bạn không hợp lệ.", null);
        }

        var targetUser = await _db.Users.FirstOrDefaultAsync(u => u.FriendCode == code);
        if (targetUser == null)
        {
            return (false, 404, "Không tìm thấy người dùng với mã này.", null);
        }

        if (targetUser.Id == userId)
        {
            return (false, 400, "Không thể tự kết bạn với chính mình.", null);
        }

        var alreadyFriends = await _db.Friendships.AnyAsync(f =>
            f.UserId == userId && f.FriendId == targetUser.Id && f.Status == "ACCEPTED");

        if (alreadyFriends)
        {
            return (false, 400, "Hai bạn đã là bạn bè.", null);
        }

        var alreadySent = await _db.Friendships.AnyAsync(f =>
            f.UserId == userId && f.FriendId == targetUser.Id && f.Status == "PENDING");

        if (alreadySent)
        {
            return (false, 400, "Bạn đã gửi lời mời kết bạn cho người này.", null);
        }

        var incomingExists = await _db.Friendships.AnyAsync(f =>
            f.UserId == targetUser.Id && f.FriendId == userId && f.Status == "PENDING");

        if (incomingExists)
        {
            return (false, 400, "Người này đã gửi lời mời cho bạn. Hãy chấp nhận ở mục Lời mời kết bạn.", null);
        }

        _db.Friendships.Add(new Friendship
        {
            UserId = userId,
            FriendId = targetUser.Id,
            Status = "PENDING",
            CreatedAt = DateTime.UtcNow
        });

        await _db.SaveChangesAsync();

        var friendDto = new FriendDto
        {
            Id = targetUser.Id,
            FullName = targetUser.FullName,
            AvatarUrl = targetUser.AvatarUrl,
            FriendCode = targetUser.FriendCode
        };

        return (true, 200, null, friendDto);
    }

    public async Task<(bool Success, int StatusCode, string? Error, FriendDto? Data)> AcceptRequestAsync(Guid userId, Guid requesterId)
    {
        var request = await _db.Friendships
            .Include(f => f.User)
            .FirstOrDefaultAsync(f =>
                f.UserId == requesterId && f.FriendId == userId && f.Status == "PENDING");

        if (request == null)
        {
            return (false, 404, "Không tìm thấy lời mời kết bạn.", null);
        }

        var now = DateTime.UtcNow;
        request.Status = "ACCEPTED";

        var reverseExists = await _db.Friendships.AnyAsync(f =>
            f.UserId == userId && f.FriendId == requesterId);

        if (!reverseExists)
        {
            _db.Friendships.Add(new Friendship
            {
                UserId = userId,
                FriendId = requesterId,
                Status = "ACCEPTED",
                CreatedAt = now
            });
        }

        // Ensure a 1-1 conversation exists between the two friends
        var hasDirectConv = await _db.Conversations
            .Where(c => !c.IsGroup)
            .AnyAsync(c =>
                _db.ConversationMembers.Any(cm => cm.ConversationId == c.Id && cm.UserId == userId) &&
                _db.ConversationMembers.Any(cm => cm.ConversationId == c.Id && cm.UserId == requesterId));

        if (!hasDirectConv)
        {
            var conv = new Conversation
            {
                IsGroup = false,
                CreatedAt = now
            };
            _db.Conversations.Add(conv);
            _db.ConversationMembers.AddRange(
                new ConversationMember { ConversationId = conv.Id, UserId = userId, JoinedAt = now },
                new ConversationMember { ConversationId = conv.Id, UserId = requesterId, JoinedAt = now }
            );
        }

        await _db.SaveChangesAsync();

        return (true, 200, null, new FriendDto
        {
            Id = request.User.Id,
            FullName = request.User.FullName,
            AvatarUrl = request.User.AvatarUrl,
            FriendCode = request.User.FriendCode
        });
    }

    public async Task<(bool Success, int StatusCode, string? Error)> DeclineRequestAsync(Guid userId, Guid requesterId)
    {
        var request = await _db.Friendships.FirstOrDefaultAsync(f =>
            f.UserId == requesterId && f.FriendId == userId && f.Status == "PENDING");

        if (request == null)
        {
            return (false, 404, "Không tìm thấy lời mời kết bạn.");
        }

        _db.Friendships.Remove(request);
        await _db.SaveChangesAsync();
        return (true, 200, null);
    }

    private static string NormalizeFriendCode(string rawCode)
    {
        var trimmed = rawCode.Trim();
        const string prefix = "foodie://connect?code=";
        if (trimmed.StartsWith(prefix, StringComparison.OrdinalIgnoreCase))
        {
            trimmed = trimmed[prefix.Length..];
        }
        return trimmed.ToUpperInvariant();
    }
}
