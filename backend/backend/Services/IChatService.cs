using backend.DTOs.Chat;

namespace backend.Services;

public interface IChatService
{
    Task<List<ConversationDto>> GetConversationsAsync(Guid userId);
    Task<(bool Success, int StatusCode, string? Error, ConversationCreatedDto? Data)> GetOrCreateDirectConversationAsync(Guid userId, Guid friendId);
    Task<(bool Success, int StatusCode, string? Error, ConversationCreatedDto? Data)> CreateGroupAsync(Guid userId, CreateConversationDto dto);
    Task<(bool Success, int StatusCode, string? Error, List<MessageDto>? Data)> GetMessagesAsync(Guid userId, Guid conversationId, int page = 1, int pageSize = 50);
    Task<(bool Success, int StatusCode, string? Error, MessageDto? Data)> SendMessageAsync(Guid userId, Guid conversationId, SendMessageDto dto);
    Task<(bool Success, int StatusCode, string? Error, PrivateReplyResponseDto? Data)> PrivateReplyAsync(Guid userId, Guid postId, string content);
}
