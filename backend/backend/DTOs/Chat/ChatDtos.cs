using System.ComponentModel.DataAnnotations;

namespace backend.DTOs.Chat;

public class LastMessageDto
{
    public string Content { get; set; } = string.Empty;
    public DateTime CreatedAt { get; set; }
}

public class ConversationDto
{
    public Guid Id { get; set; }
    public string Title { get; set; } = string.Empty;
    public string? AvatarUrl { get; set; }
    public bool IsGroup { get; set; }
    public LastMessageDto? LastMessage { get; set; }
}

public class CreateConversationDto
{
    [Required]
    [MaxLength(100)]
    public string Title { get; set; } = string.Empty;

    [Required]
    [MinLength(1)]
    public List<Guid> MemberIds { get; set; } = new();
}

public class ConversationCreatedDto
{
    public Guid Id { get; set; }
    public string Title { get; set; } = string.Empty;
}

public class MessageSenderDto
{
    public Guid Id { get; set; }
    public string FullName { get; set; } = string.Empty;
    public string? AvatarUrl { get; set; }
}

public class ReplyPostPreviewDto
{
    public Guid Id { get; set; }
    public string ThumbnailUrl { get; set; } = string.Empty;
    public string? Caption { get; set; }
}

public class SharedPlaceDto
{
    public Guid Id { get; set; }
    public string Name { get; set; } = string.Empty;
    public string? Address { get; set; }
    public double Latitude { get; set; }
    public double Longitude { get; set; }
}

public class MessageDto
{
    public Guid Id { get; set; }
    public MessageSenderDto Sender { get; set; } = null!;
    public string Content { get; set; } = string.Empty;
    public ReplyPostPreviewDto? ReplyToPost { get; set; }
    public SharedPlaceDto? SharedPlace { get; set; }
    public DateTime CreatedAt { get; set; }
}

public class SendMessageDto
{
    [Required]
    [MaxLength(1000)]
    public string Content { get; set; } = string.Empty;

    public Guid? ReplyToPostId { get; set; }

    public Guid? SharedPlaceId { get; set; }
}

public class PrivateReplyDto
{
    [Required]
    [MaxLength(1000)]
    public string Content { get; set; } = string.Empty;
}

public class PrivateReplyResponseDto
{
    public Guid ConversationId { get; set; }
    public Guid MessageId { get; set; }
}
