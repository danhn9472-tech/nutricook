using System.ComponentModel.DataAnnotations;
using Microsoft.AspNetCore.Http;

namespace backend.DTOs.Posts;

public class CreatePostDto
{
    [Required]
    public IFormFile Image { get; set; } = null!;

    [Required]
    public string Rating { get; set; } = "GOOD"; // GOOD, OK, BAD

    [MaxLength(100)]
    public string? Caption { get; set; }

    public bool IsPrivateLocation { get; set; } = false;

    public Guid? PlaceId { get; set; }

    [MaxLength(255)]
    public string? NewPlaceName { get; set; }

    [MaxLength(500)]
    public string? NewPlaceAddress { get; set; }

    public double? Latitude { get; set; }
    public double? Longitude { get; set; }

    public string? Tags { get; set; } // JSON array string e.g. ["#phở","#ăn_sáng"]

    public string Visibility { get; set; } = "FRIENDS"; // FRIENDS, GROUP, ONLY_ME
}

public class PostCreatedDto
{
    public Guid Id { get; set; }
    public Guid? PlaceId { get; set; }
    public bool IsPrivateLocation { get; set; }
    public string ImageUrl { get; set; } = string.Empty;
    public string ThumbnailUrl { get; set; } = string.Empty;
    public string Rating { get; set; } = string.Empty;
    public string? Caption { get; set; }
    public string? Tags { get; set; }
    public string Visibility { get; set; } = string.Empty;
    public int CurrentStreak { get; set; }
    public DateTime CreatedAt { get; set; }
}

public class FeedUserDto
{
    public Guid Id { get; set; }
    public string FullName { get; set; } = string.Empty;
    public string? AvatarUrl { get; set; }
}

public class FeedPlaceDto
{
    public Guid Id { get; set; }
    public string Name { get; set; } = string.Empty;
    public string? Address { get; set; }
    public double Latitude { get; set; }
    public double Longitude { get; set; }
}

public class FeedPostDto
{
    public Guid Id { get; set; }
    public FeedUserDto User { get; set; } = null!;
    public FeedPlaceDto? Place { get; set; }
    public bool IsPrivateLocation { get; set; }
    public string ImageUrl { get; set; } = string.Empty;
    public string ThumbnailUrl { get; set; } = string.Empty;
    public string Rating { get; set; } = string.Empty;
    public string? Caption { get; set; }
    public List<string> Tags { get; set; } = new();
    public DateTime CreatedAt { get; set; }
    public string? MyReaction { get; set; }
}

public class CreateReactionDto
{
    [Required]
    [MaxLength(20)]
    public string ReactionType { get; set; } = string.Empty;
}

public class PredictFoodTagsResponseDto
{
    public bool IsFood { get; set; }
    public string? Label { get; set; }
    public double Confidence { get; set; }
    public List<string> Tags { get; set; } = new();
}

public class PostReactionDto
{
    public Guid UserId { get; set; }
    public string FullName { get; set; } = string.Empty;
    public string? AvatarUrl { get; set; }
    public string ReactionType { get; set; } = string.Empty;
    public DateTime CreatedAt { get; set; }
}
