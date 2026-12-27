using backend.DTOs.Friends;

namespace backend.Services;

public interface IFriendService
{
    Task<List<FriendDto>> GetFriendsAsync(Guid userId);
    Task<List<FriendDto>> GetPendingRequestsAsync(Guid userId);
    Task<(bool Success, int StatusCode, string? Error, FriendDto? Data)> ConnectByCodeAsync(Guid userId, string rawCode);
    Task<(bool Success, int StatusCode, string? Error, FriendDto? Data)> AcceptRequestAsync(Guid userId, Guid requesterId);
    Task<(bool Success, int StatusCode, string? Error)> DeclineRequestAsync(Guid userId, Guid requesterId);
}
