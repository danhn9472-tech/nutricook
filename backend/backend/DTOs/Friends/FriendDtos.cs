using System.ComponentModel.DataAnnotations;

namespace backend.DTOs.Friends;

public class FriendDto
{
    public Guid Id { get; set; }
    public string FullName { get; set; } = string.Empty;
    public string? AvatarUrl { get; set; }
    public string FriendCode { get; set; } = string.Empty;
}

public class ConnectFriendDto
{
    [Required]
    public string FriendCode { get; set; } = string.Empty;
}
