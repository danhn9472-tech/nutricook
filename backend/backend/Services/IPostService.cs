using backend.DTOs.Posts;

namespace backend.Services;

public interface IPostService
{
    Task<(bool Success, int StatusCode, string? Error, PostCreatedDto? Data)> CreatePostAsync(Guid userId, CreatePostDto dto);
    Task<List<FeedPostDto>> GetFeedAsync(Guid userId, int page = 1, int pageSize = 20, Guid? groupId = null, Guid? targetUserId = null);
    Task<(bool Success, int StatusCode, string? Error)> DeletePostAsync(Guid userId, Guid postId);
    Task<(bool Success, int StatusCode, string? Error)> AddReactionAsync(Guid userId, Guid postId, string reactionType);
    Task<(bool Success, int StatusCode, string? Error, List<PostReactionDto>? Data)> GetReactionsAsync(Guid userId, Guid postId);
}
