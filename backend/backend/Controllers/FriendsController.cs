using backend.Common;
using backend.DTOs.Friends;
using backend.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace backend.Controllers;

[ApiController]
[Authorize]
[Route("api/friends")]
public class FriendsController : ControllerBase
{
    private readonly IFriendService _friendService;

    public FriendsController(IFriendService friendService)
    {
        _friendService = friendService;
    }

    [HttpGet]
    public async Task<IActionResult> GetFriends()
    {
        var friends = await _friendService.GetFriendsAsync(User.GetUserId());
        return Ok(friends);
    }

    [HttpGet("requests")]
    public async Task<IActionResult> GetPendingRequests()
    {
        var requests = await _friendService.GetPendingRequestsAsync(User.GetUserId());
        return Ok(requests);
    }

    [HttpPost("connect")]
    public async Task<IActionResult> Connect([FromBody] ConnectFriendDto dto)
    {
        var (success, statusCode, error, data) = await _friendService.ConnectByCodeAsync(User.GetUserId(), dto.FriendCode);
        return success ? Ok(data) : StatusCode(statusCode, new { message = error });
    }

    [HttpPost("requests/{friendId:guid}/accept")]
    public async Task<IActionResult> AcceptRequest(Guid friendId)
    {
        var (success, statusCode, error, data) = await _friendService.AcceptRequestAsync(User.GetUserId(), friendId);
        return success ? Ok(data) : StatusCode(statusCode, new { message = error });
    }

    [HttpPost("requests/{friendId:guid}/decline")]
    public async Task<IActionResult> DeclineRequest(Guid friendId)
    {
        var (success, statusCode, error) = await _friendService.DeclineRequestAsync(User.GetUserId(), friendId);
        return success ? Ok() : StatusCode(statusCode, new { message = error });
    }
}
