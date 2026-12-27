using backend.Common;
using backend.DTOs.Chat;
using backend.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace backend.Controllers;

[ApiController]
[Authorize]
[Route("api/conversations")]
public class ChatController : ControllerBase
{
    private readonly IChatService _chatService;

    public ChatController(IChatService chatService)
    {
        _chatService = chatService;
    }

    [HttpGet]
    public async Task<IActionResult> GetConversations()
    {
        var conversations = await _chatService.GetConversationsAsync(User.GetUserId());
        return Ok(conversations);
    }

    [HttpPost]
    public async Task<IActionResult> CreateGroup([FromBody] CreateConversationDto dto)
    {
        var (success, statusCode, error, data) = await _chatService.CreateGroupAsync(User.GetUserId(), dto);
        return success ? StatusCode(statusCode, data) : StatusCode(statusCode, new { message = error });
    }

    [HttpPost("direct/{friendId:guid}")]
    public async Task<IActionResult> GetOrCreateDirect(Guid friendId)
    {
        var (success, statusCode, error, data) = await _chatService.GetOrCreateDirectConversationAsync(User.GetUserId(), friendId);
        return success ? StatusCode(statusCode, data) : StatusCode(statusCode, new { message = error });
    }

    [HttpGet("{id:guid}/messages")]
    public async Task<IActionResult> GetMessages(
        Guid id,
        [FromQuery] int page = 1,
        [FromQuery] int pageSize = 50)
    {
        var (success, statusCode, error, data) = await _chatService.GetMessagesAsync(User.GetUserId(), id, page, pageSize);
        return success ? Ok(data) : StatusCode(statusCode, new { message = error });
    }

    [HttpPost("{id:guid}/messages")]
    public async Task<IActionResult> SendMessage(Guid id, [FromBody] SendMessageDto dto)
    {
        var (success, statusCode, error, data) = await _chatService.SendMessageAsync(User.GetUserId(), id, dto);
        return success ? StatusCode(statusCode, data) : StatusCode(statusCode, new { message = error });
    }
}
