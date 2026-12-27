using System.ComponentModel.DataAnnotations;

namespace backend.Entities;

public class User
{
    public Guid Id { get; set; } = Guid.NewGuid();

    [Required]
    [MaxLength(50)]
    public string Username { get; set; } = string.Empty;

    [Required]
    [MaxLength(255)]
    public string PasswordHash { get; set; } = string.Empty;

    [Required]
    [MaxLength(100)]
    public string FullName { get; set; } = string.Empty;

    [MaxLength(500)]
    public string? AvatarUrl { get; set; }

    [Required]
    [MaxLength(20)]
    public string FriendCode { get; set; } = string.Empty;

    public int CurrentStreak { get; set; } = 0;

    public DateOnly? LastPostDate { get; set; }

    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
}
