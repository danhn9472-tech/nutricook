using System.ComponentModel.DataAnnotations;

namespace backend.Entities;

public class FoodPost
{
    public Guid Id { get; set; } = Guid.NewGuid();

    public Guid UserId { get; set; }
    public User User { get; set; } = null!;

    public Guid? PlaceId { get; set; }
    public Place? Place { get; set; }

    public bool IsPrivateLocation { get; set; } = false;

    [Required]
    [MaxLength(500)]
    public string ImageUrl { get; set; } = string.Empty;

    [Required]
    [MaxLength(500)]
    public string ThumbnailUrl { get; set; } = string.Empty;

    [Required]
    [MaxLength(10)]
    public string Rating { get; set; } = "GOOD"; // GOOD, OK, BAD

    [MaxLength(100)]
    public string? Caption { get; set; }

    public string? Tags { get; set; } // JSON array string

    [Required]
    [MaxLength(20)]
    public string Visibility { get; set; } = "FRIENDS"; // FRIENDS, GROUP, ONLY_ME

    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
}
