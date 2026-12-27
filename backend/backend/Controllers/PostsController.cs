using backend.Common;
using backend.DTOs.Chat;
using backend.DTOs.Posts;
using backend.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace backend.Controllers;

[ApiController]
[Authorize]
[Route("api/posts")]
public class PostsController : ControllerBase
{
    private readonly IPostService _postService;
    private readonly IChatService _chatService;
    private readonly IFoodAiService _foodAiService;

    public PostsController(
        IPostService postService,
        IChatService chatService,
        IFoodAiService foodAiService)
    {
        _postService = postService;
        _chatService = chatService;
        _foodAiService = foodAiService;
    }

    [HttpPost("predict-tags")]
    [Consumes("multipart/form-data")]
    public async Task<IActionResult> PredictTags(IFormFile? image, CancellationToken cancellationToken)
    {
        if (image == null || image.Length == 0)
            return BadRequest(new { message = "Vui lòng chọn ảnh để nhận diện." });

        var (success, statusCode, error, data) = await _foodAiService.PredictTagsAsync(image, cancellationToken);
        return success ? StatusCode(statusCode, data) : StatusCode(statusCode, new { message = error });
    }

    [HttpPost]
    [Consumes("multipart/form-data")]
    public async Task<IActionResult> CreatePost([FromForm] CreatePostDto dto)
    {
        var (success, statusCode, error, data) = await _postService.CreatePostAsync(User.GetUserId(), dto);
        return success ? StatusCode(statusCode, data) : StatusCode(statusCode, new { message = error });
    }

    [HttpGet("/api/feed")]
    public async Task<IActionResult> GetFeed(
        [FromQuery] int page = 1,
        [FromQuery] int pageSize = 20,
        [FromQuery] Guid? groupId = null,
        [FromQuery] Guid? targetUserId = null)
    {
        var feed = await _postService.GetFeedAsync(User.GetUserId(), page, pageSize, groupId, targetUserId);
        return Ok(feed);
    }

    [HttpDelete("{id:guid}")]
    public async Task<IActionResult> DeletePost(Guid id)
    {
        var (success, statusCode, error) = await _postService.DeletePostAsync(User.GetUserId(), id);
        return success ? NoContent() : StatusCode(statusCode, new { message = error });
    }

    [HttpPost("{id:guid}/reactions")]
    public async Task<IActionResult> AddReaction(Guid id, [FromBody] CreateReactionDto dto)
    {
        var (success, statusCode, error) = await _postService.AddReactionAsync(User.GetUserId(), id, dto.ReactionType);
        return success ? StatusCode(statusCode) : StatusCode(statusCode, new { message = error });
    }

    [HttpGet("{id:guid}/reactions")]
    public async Task<IActionResult> GetReactions(Guid id)
    {
        var (success, statusCode, error, data) = await _postService.GetReactionsAsync(User.GetUserId(), id);
        return success ? Ok(data) : StatusCode(statusCode, new { message = error });
    }

    [HttpPost("{id:guid}/private-reply")]
    public async Task<IActionResult> PrivateReply(Guid id, [FromBody] PrivateReplyDto dto)
    {
        var (success, statusCode, error, data) = await _chatService.PrivateReplyAsync(User.GetUserId(), id, dto.Content);
        return success ? StatusCode(statusCode, data) : StatusCode(statusCode, new { message = error });
    }
}
