using backend.Common;
using backend.DTOs.Auth;
using backend.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace backend.Controllers;

[ApiController]
[Route("api/auth")]
public class AuthController : ControllerBase
{
    private readonly IAuthService _authService;

    public AuthController(IAuthService authService)
    {
        _authService = authService;
    }

    [HttpPost("register")]
    public async Task<IActionResult> Register([FromBody] RegisterDto dto)
    {
        var (success, statusCode, error, data) = await _authService.RegisterAsync(dto);
        return success ? StatusCode(statusCode, data) : StatusCode(statusCode, new { message = error });
    }

    [HttpPost("login")]
    public async Task<IActionResult> Login([FromBody] LoginDto dto)
    {
        var (success, statusCode, error, data) = await _authService.LoginAsync(dto);
        return success ? Ok(data) : StatusCode(statusCode, new { message = error });
    }

    [Authorize]
    [HttpGet("me")]
    public async Task<IActionResult> Me()
    {
        var profile = await _authService.GetProfileAsync(User.GetUserId());
        return profile == null ? NotFound() : Ok(profile);
    }

    [Authorize]
    [HttpPut("me")]
    [Consumes("multipart/form-data")]
    public async Task<IActionResult> UpdateMe([FromForm] UpdateProfileDto dto)
    {
        var (success, statusCode, error, data) = await _authService.UpdateProfileAsync(User.GetUserId(), dto);
        return success ? Ok(data) : StatusCode(statusCode, new { message = error });
    }
}
