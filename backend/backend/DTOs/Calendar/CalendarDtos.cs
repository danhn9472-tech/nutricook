namespace backend.DTOs.Calendar;

public class CalendarDayDto
{
    public string Date { get; set; } = string.Empty; // yyyy-MM-dd
    public int PostCount { get; set; }
    public string ThumbnailUrl { get; set; } = string.Empty;
}

public class CalendarOverviewDto
{
    public int CurrentStreak { get; set; }
    public List<CalendarDayDto> Days { get; set; } = new();
}

public class CalendarDayDetailDto
{
    public Guid Id { get; set; }
    public string? PlaceName { get; set; }
    public bool IsPrivateLocation { get; set; }
    public string ImageUrl { get; set; } = string.Empty;
    public string ThumbnailUrl { get; set; } = string.Empty;
    public string Rating { get; set; } = string.Empty;
    public string? Caption { get; set; }
    public DateTime CreatedAt { get; set; }
}
