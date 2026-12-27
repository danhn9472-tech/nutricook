using System.ComponentModel.DataAnnotations;

namespace backend.Entities;

public class Friendship
{
    public Guid Id { get; set; } = Guid.NewGuid();

    public Guid UserId { get; set; }
    public User User { get; set; } = null!;

    public Guid FriendId { get; set; }
    public User Friend { get; set; } = null!;

    [Required]
    [MaxLength(20)]
    public string Status { get; set; } = "ACCEPTED";

    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
}
