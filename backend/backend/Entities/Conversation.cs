using System.ComponentModel.DataAnnotations;

namespace backend.Entities;

public class Conversation
{
    public Guid Id { get; set; } = Guid.NewGuid();

    [MaxLength(100)]
    public string? Title { get; set; }

    public bool IsGroup { get; set; } = false;

    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
}
