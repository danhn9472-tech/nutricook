namespace backend.DTOs.Map;

public class MapMarkerDto
{
    public Guid PlaceId { get; set; }
    public string Name { get; set; } = string.Empty;
    public double Latitude { get; set; }
    public double Longitude { get; set; }
    public string ThumbnailUrl { get; set; } = string.Empty;
    public string LatestRating { get; set; } = string.Empty;
    public int MyVisitCount { get; set; }
    public bool IsSaved { get; set; }
}

public class MatchedTagDto
{
    public string Tag { get; set; } = string.Empty;
    public int MatchingPlacesCount { get; set; }
}

public class MatchedPlaceDto
{
    public Guid PlaceId { get; set; }
    public string Name { get; set; } = string.Empty;
    public string? Address { get; set; }
    public double Latitude { get; set; }
    public double Longitude { get; set; }
    public double? DistanceMeters { get; set; }
    public string LatestRating { get; set; } = string.Empty;
    public string ThumbnailUrl { get; set; } = string.Empty;
}

public class MapSearchResponseDto
{
    public List<MatchedTagDto> MatchedTags { get; set; } = new();
    public List<MatchedPlaceDto> MatchedPlaces { get; set; } = new();
}
