using backend.DTOs.Auth;

namespace backend.Services;

public interface IAuthService
{
    Task<(bool Success, int StatusCode, string? Error, AuthResponseDto? Data)> RegisterAsync(RegisterDto dto);
    Task<(bool Success, int StatusCode, string? Error, AuthResponseDto? Data)> LoginAsync(LoginDto dto);
    Task<UserProfileDto?> GetProfileAsync(Guid userId);
    Task<(bool Success, int StatusCode, string? Error, UserProfileDto? Data)> UpdateProfileAsync(Guid userId, UpdateProfileDto dto);
}
