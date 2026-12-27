namespace backend.Entities;

public class SavedPlace
{
    public Guid Id { get; set; } = Guid.NewGuid();

    public Guid UserId { get; set; }
    public User User { get; set; } = null!;

    public Guid PlaceId { get; set; }
    public Place Place { get; set; } = null!;

    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
}
