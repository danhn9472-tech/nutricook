using System.Security.Cryptography;
using backend.Common;
using backend.Data;
using backend.DTOs.Auth;
using backend.Entities;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;

namespace backend.Services;

public class AuthService : IAuthService
{
    private readonly AppDbContext _db;
    private readonly JwtHelper _jwtHelper;
    private readonly IFileStorageService _fileStorageService;
    private readonly PasswordHasher<User> _passwordHasher = new();

    public AuthService(AppDbContext db, JwtHelper jwtHelper, IFileStorageService fileStorageService)
    {
        _db = db;
        _jwtHelper = jwtHelper;
        _fileStorageService = fileStorageService;
    }

    public async Task<(bool Success, int StatusCode, string? Error, AuthResponseDto? Data)> RegisterAsync(RegisterDto dto)
    {
        var username = dto.Username.Trim().ToLowerInvariant();
        if (await _db.Users.AnyAsync(u => u.Username == username))
        {
            return (false, 409, "Tên đăng nhập đã tồn tại.", null);
        }

        var friendCode = await GenerateUniqueFriendCodeAsync();

        var user = new User
        {
            Username = username,
            FullName = dto.FullName.Trim(),
            FriendCode = friendCode,
            CreatedAt = DateTime.UtcNow
        };
        user.PasswordHash = _passwordHasher.HashPassword(user, dto.Password);

        _db.Users.Add(user);
        await _db.SaveChangesAsync();

        var response = new AuthResponseDto
        {
            Token = _jwtHelper.GenerateToken(user),
            User = MapToProfile(user)
        };

        return (true, 201, null, response);
    }

    public async Task<(bool Success, int StatusCode, string? Error, AuthResponseDto? Data)> LoginAsync(LoginDto dto)
    {
        var username = dto.Username.Trim().ToLowerInvariant();
        var user = await _db.Users.FirstOrDefaultAsync(u => u.Username == username);

        if (user == null)
        {
            return (false, 401, "Sai tên đăng nhập hoặc mật khẩu.", null);
        }

        var verifyResult = _passwordHasher.VerifyHashedPassword(user, user.PasswordHash, dto.Password);
        if (verifyResult == PasswordVerificationResult.Failed)
        {
            return (false, 401, "Sai tên đăng nhập hoặc mật khẩu.", null);
        }

        var response = new AuthResponseDto
        {
            Token = _jwtHelper.GenerateToken(user),
            User = MapToProfile(user)
        };

        return (true, 200, null, response);
    }

    public async Task<UserProfileDto?> GetProfileAsync(Guid userId)
    {
        var user = await _db.Users.AsNoTracking().FirstOrDefaultAsync(u => u.Id == userId);
        return user == null ? null : MapToProfile(user);
    }

    public async Task<(bool Success, int StatusCode, string? Error, UserProfileDto? Data)> UpdateProfileAsync(
        Guid userId,
        UpdateProfileDto dto)
    {
        var user = await _db.Users.FirstOrDefaultAsync(u => u.Id == userId);
        if (user == null)
        {
            return (false, 404, "Không tìm thấy tài khoản.", null);
        }

        if (dto.FullName != null)
        {
            var trimmed = dto.FullName.Trim();
            if (string.IsNullOrWhiteSpace(trimmed))
            {
                return (false, 400, "Họ tên không được để trống.", null);
            }
            user.FullName = trimmed;
        }

        if (dto.Avatar != null && dto.Avatar.Length > 0)
        {
            user.AvatarUrl = await _fileStorageService.SaveAvatarImageAsync(dto.Avatar);
        }
        else if (dto.RemoveAvatar)
        {
            user.AvatarUrl = null;
        }

        await _db.SaveChangesAsync();
        return (true, 200, null, MapToProfile(user));
    }

    private async Task<string> GenerateUniqueFriendCodeAsync()
    {
        const string chars = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
        for (int attempt = 0; attempt < 10; attempt++)
        {
            var suffix = new char[4];
            for (int i = 0; i < suffix.Length; i++)
            {
                suffix[i] = chars[RandomNumberGenerator.GetInt32(chars.Length)];
            }
            var code = $"FOOD-{new string(suffix)}";
            if (!await _db.Users.AnyAsync(u => u.FriendCode == code))
            {
                return code;
            }
        }
        return $"FOOD-{Guid.NewGuid().ToString("N")[..6].ToUpperInvariant()}";
    }

    private static UserProfileDto MapToProfile(User user) => new()
    {
        Id = user.Id,
        Username = user.Username,
        FullName = user.FullName,
        AvatarUrl = user.AvatarUrl,
        FriendCode = user.FriendCode,
        CurrentStreak = StreakHelper.GetActiveStreak(user)
    };
}
