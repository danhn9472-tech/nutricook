namespace backend.DTOs.Places;

public class PlaceSuggestionDto
{
    public Guid Id { get; set; }
    public string Name { get; set; } = string.Empty;
    public string? Address { get; set; }
    public double Latitude { get; set; }
    public double Longitude { get; set; }
    public double DistanceMeters { get; set; }
    public int UserVisitCount { get; set; }
    public List<string> FriendsVisited { get; set; } = new();
}

public class PlaceDetailDto
{
    public Guid Id { get; set; }
    public string Name { get; set; } = string.Empty;
    public string? Address { get; set; }
    public double Latitude { get; set; }
    public double Longitude { get; set; }
    public bool IsSavedByMe { get; set; }
}

public class MyTimelinePostDto
{
    public Guid PostId { get; set; }
    public string ImageUrl { get; set; } = string.Empty;
    public string Rating { get; set; } = string.Empty;
    public string? Caption { get; set; }
    public DateTime CreatedAt { get; set; }
}

public class TimelineUserDto
{
    public Guid Id { get; set; }
    public string FullName { get; set; } = string.Empty;
    public string? AvatarUrl { get; set; }
}

public class FriendTimelinePostDto
{
    public Guid PostId { get; set; }
    public TimelineUserDto User { get; set; } = null!;
    public string ImageUrl { get; set; } = string.Empty;
    public string Rating { get; set; } = string.Empty;
    public string? Caption { get; set; }
    public DateTime CreatedAt { get; set; }
}

public class PlaceTimelineDto
{
    public PlaceDetailDto Place { get; set; } = null!;
    public List<MyTimelinePostDto> MyTimeline { get; set; } = new();
    public List<FriendTimelinePostDto> FriendsPosts { get; set; } = new();
}
