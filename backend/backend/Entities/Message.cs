using System.ComponentModel.DataAnnotations;

namespace backend.Entities;

public class Message
{
    public Guid Id { get; set; } = Guid.NewGuid();

    public Guid ConversationId { get; set; }
    public Conversation Conversation { get; set; } = null!;

    public Guid SenderId { get; set; }
    public User Sender { get; set; } = null!;

    [Required]
    [MaxLength(1000)]
    public string Content { get; set; } = string.Empty;

    public Guid? ReplyToPostId { get; set; }
    public FoodPost? ReplyToPost { get; set; }

    public Guid? SharedPlaceId { get; set; }
    public Place? SharedPlace { get; set; }

    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
}
