using backend.Data;
using backend.DTOs.Chat;
using backend.Entities;
using Microsoft.EntityFrameworkCore;

namespace backend.Services;

public class ChatService : IChatService
{
    private readonly AppDbContext _db;

    public ChatService(AppDbContext db)
    {
        _db = db;
    }

    public async Task<List<ConversationDto>> GetConversationsAsync(Guid userId)
    {
        var convIds = await _db.ConversationMembers
            .AsNoTracking()
            .Where(cm => cm.UserId == userId)
            .Select(cm => cm.ConversationId)
            .ToListAsync();

        if (convIds.Count == 0)
        {
            return new List<ConversationDto>();
        }

        var conversations = await _db.Conversations
            .AsNoTracking()
            .Where(c => convIds.Contains(c.Id))
            .ToListAsync();

        var members = await _db.ConversationMembers
            .AsNoTracking()
            .Where(cm => convIds.Contains(cm.ConversationId) && cm.UserId != userId)
            .Select(cm => new { cm.ConversationId, cm.User.FullName, cm.User.AvatarUrl })
            .ToListAsync();

        var lastMessages = await _db.Messages
            .AsNoTracking()
            .Where(m => convIds.Contains(m.ConversationId))
            .GroupBy(m => m.ConversationId)
            .Select(g => g.OrderByDescending(m => m.CreatedAt).Select(m => new
            {
                m.ConversationId,
                m.Content,
                m.CreatedAt
            }).First())
            .ToListAsync();

        var lastMsgMap = lastMessages.ToDictionary(x => x.ConversationId);

        var result = conversations.Select(c =>
        {
            var other = members.FirstOrDefault(m => m.ConversationId == c.Id);
            var title = c.IsGroup
                ? (c.Title ?? "Nhóm chat")
                : (other?.FullName ?? "Người dùng");
            var avatarUrl = c.IsGroup ? null : other?.AvatarUrl;

            lastMsgMap.TryGetValue(c.Id, out var lastMsg);

            return new
            {
                Dto = new ConversationDto
                {
                    Id = c.Id,
                    Title = title,
                    AvatarUrl = avatarUrl,
                    IsGroup = c.IsGroup,
                    LastMessage = lastMsg == null
                        ? null
                        : new LastMessageDto { Content = lastMsg.Content, CreatedAt = lastMsg.CreatedAt }
                },
                SortTime = lastMsg?.CreatedAt ?? c.CreatedAt
            };
        })
        .OrderByDescending(x => x.SortTime)
        .Select(x => x.Dto)
        .ToList();

        return result;
    }

    public async Task<(bool Success, int StatusCode, string? Error, ConversationCreatedDto? Data)> GetOrCreateDirectConversationAsync(Guid userId, Guid friendId)
    {
        if (friendId == userId)
        {
            return (false, 400, "Không thể tạo hội thoại với chính mình.", null);
        }

        var areFriends = await _db.Friendships.AnyAsync(f =>
            f.UserId == userId && f.FriendId == friendId && f.Status == "ACCEPTED");

        if (!areFriends)
        {
            return (false, 403, "Hai bạn chưa phải là bạn bè.", null);
        }

        var friendName = await _db.Users
            .AsNoTracking()
            .Where(u => u.Id == friendId)
            .Select(u => u.FullName)
            .FirstOrDefaultAsync();

        if (friendName == null)
        {
            return (false, 404, "Không tìm thấy người dùng.", null);
        }

        var existingConvId = await _db.Conversations
            .AsNoTracking()
            .Where(c => !c.IsGroup &&
                        _db.ConversationMembers.Any(cm => cm.ConversationId == c.Id && cm.UserId == userId) &&
                        _db.ConversationMembers.Any(cm => cm.ConversationId == c.Id && cm.UserId == friendId))
            .Select(c => (Guid?)c.Id)
            .FirstOrDefaultAsync();

        if (existingConvId.HasValue)
        {
            return (true, 200, null, new ConversationCreatedDto
            {
                Id = existingConvId.Value,
                Title = friendName
            });
        }

        var now = DateTime.UtcNow;
        var conv = new Conversation
        {
            Title = null,
            IsGroup = false,
            CreatedAt = now
        };
        _db.Conversations.Add(conv);
        _db.ConversationMembers.AddRange(
            new ConversationMember { ConversationId = conv.Id, UserId = userId, JoinedAt = now },
            new ConversationMember { ConversationId = conv.Id, UserId = friendId, JoinedAt = now }
        );
        await _db.SaveChangesAsync();

        return (true, 201, null, new ConversationCreatedDto
        {
            Id = conv.Id,
            Title = friendName
        });
    }

    public async Task<(bool Success, int StatusCode, string? Error, ConversationCreatedDto? Data)> CreateGroupAsync(Guid userId, CreateConversationDto dto)
    {
        var memberIds = dto.MemberIds.Append(userId).Distinct().ToList();
        var validCount = await _db.Users.AsNoTracking().CountAsync(u => memberIds.Contains(u.Id));
        if (validCount != memberIds.Count)
        {
            return (false, 400, "Một hoặc nhiều thành viên không tồn tại.", null);
        }

        var now = DateTime.UtcNow;
        var conversation = new Conversation
        {
            Title = dto.Title.Trim(),
            IsGroup = true,
            CreatedAt = now
        };
        _db.Conversations.Add(conversation);

        foreach (var memberId in memberIds)
        {
            _db.ConversationMembers.Add(new ConversationMember
            {
                ConversationId = conversation.Id,
                UserId = memberId,
                JoinedAt = now
            });
        }

        await _db.SaveChangesAsync();

        return (true, 201, null, new ConversationCreatedDto
        {
            Id = conversation.Id,
            Title = conversation.Title
        });
    }

    public async Task<(bool Success, int StatusCode, string? Error, List<MessageDto>? Data)> GetMessagesAsync(
        Guid userId, Guid conversationId, int page = 1, int pageSize = 50)
    {
        var isMember = await _db.ConversationMembers
            .AsNoTracking()
            .AnyAsync(cm => cm.ConversationId == conversationId && cm.UserId == userId);

        if (!isMember)
        {
            return (false, 403, "Bạn không có quyền xem cuộc hội thoại này.", null);
        }

        page = Math.Max(1, page);
        pageSize = Math.Clamp(pageSize, 1, 100);

        var messages = await _db.Messages
            .AsNoTracking()
            .Where(m => m.ConversationId == conversationId)
            .OrderByDescending(m => m.CreatedAt)
            .Skip((page - 1) * pageSize)
            .Take(pageSize)
            .Select(m => new MessageDto
            {
                Id = m.Id,
                Sender = new MessageSenderDto
                {
                    Id = m.Sender.Id,
                    FullName = m.Sender.FullName,
                    AvatarUrl = m.Sender.AvatarUrl
                },
                Content = m.Content,
                ReplyToPost = m.ReplyToPost == null
                    ? null
                    : new ReplyPostPreviewDto
                    {
                        Id = m.ReplyToPost.Id,
                        ThumbnailUrl = m.ReplyToPost.ThumbnailUrl,
                        Caption = m.ReplyToPost.Caption
                    },
                SharedPlace = m.SharedPlace == null
                    ? null
                    : new SharedPlaceDto
                    {
                        Id = m.SharedPlace.Id,
                        Name = m.SharedPlace.Name,
                        Address = m.SharedPlace.Address,
                        Latitude = m.SharedPlace.Latitude,
                        Longitude = m.SharedPlace.Longitude
                    },
                CreatedAt = m.CreatedAt
            })
            .ToListAsync();

        return (true, 200, null, messages);
    }

    public async Task<(bool Success, int StatusCode, string? Error, MessageDto? Data)> SendMessageAsync(
        Guid userId, Guid conversationId, SendMessageDto dto)
    {
        var isMember = await _db.ConversationMembers
            .AsNoTracking()
            .AnyAsync(cm => cm.ConversationId == conversationId && cm.UserId == userId);

        if (!isMember)
        {
            return (false, 403, "Bạn không có quyền gửi tin nhắn vào cuộc hội thoại này.", null);
        }

        ReplyPostPreviewDto? replyPreview = null;
        if (dto.ReplyToPostId.HasValue)
        {
            replyPreview = await _db.FoodPosts
                .AsNoTracking()
                .Where(fp => fp.Id == dto.ReplyToPostId.Value)
                .Select(fp => new ReplyPostPreviewDto
                {
                    Id = fp.Id,
                    ThumbnailUrl = fp.ThumbnailUrl,
                    Caption = fp.Caption
                })
                .FirstOrDefaultAsync();

            if (replyPreview == null)
            {
                return (false, 404, "Không tìm thấy bài viết được trích dẫn.", null);
            }
        }

        SharedPlaceDto? sharedPlace = null;
        if (dto.SharedPlaceId.HasValue)
        {
            sharedPlace = await _db.Places
                .AsNoTracking()
                .Where(p => p.Id == dto.SharedPlaceId.Value)
                .Select(p => new SharedPlaceDto
                {
                    Id = p.Id,
                    Name = p.Name,
                    Address = p.Address,
                    Latitude = p.Latitude,
                    Longitude = p.Longitude
                })
                .FirstOrDefaultAsync();

            if (sharedPlace == null)
            {
                return (false, 404, "Không tìm thấy quán ăn được chia sẻ.", null);
            }
        }

        var sender = await _db.Users
            .AsNoTracking()
            .Where(u => u.Id == userId)
            .Select(u => new MessageSenderDto
            {
                Id = u.Id,
                FullName = u.FullName,
                AvatarUrl = u.AvatarUrl
            })
            .FirstAsync();

        var message = new Message
        {
            ConversationId = conversationId,
            SenderId = userId,
            Content = dto.Content.Trim(),
            ReplyToPostId = dto.ReplyToPostId,
            SharedPlaceId = dto.SharedPlaceId,
            CreatedAt = DateTime.UtcNow
        };
        _db.Messages.Add(message);
        await _db.SaveChangesAsync();

        return (true, 201, null, new MessageDto
        {
            Id = message.Id,
            Sender = sender,
            Content = message.Content,
            ReplyToPost = replyPreview,
            SharedPlace = sharedPlace,
            CreatedAt = message.CreatedAt
        });
    }

    public async Task<(bool Success, int StatusCode, string? Error, PrivateReplyResponseDto? Data)> PrivateReplyAsync(
        Guid userId, Guid postId, string content)
    {
        var post = await _db.FoodPosts
            .AsNoTracking()
            .Where(fp => fp.Id == postId)
            .Select(fp => new { fp.Id, fp.UserId })
            .FirstOrDefaultAsync();

        if (post == null)
        {
            return (false, 404, "Không tìm thấy bài viết.", null);
        }

        if (post.UserId == userId)
        {
            return (false, 400, "Không thể tự nhắn tin phản hồi bài viết của chính mình.", null);
        }

        // Find existing 1-1 conversation between userId and post.UserId
        var existingConvId = await _db.Conversations
            .AsNoTracking()
            .Where(c => !c.IsGroup &&
                        _db.ConversationMembers.Any(cm => cm.ConversationId == c.Id && cm.UserId == userId) &&
                        _db.ConversationMembers.Any(cm => cm.ConversationId == c.Id && cm.UserId == post.UserId))
            .Select(c => (Guid?)c.Id)
            .FirstOrDefaultAsync();

        var now = DateTime.UtcNow;
        Guid conversationId;

        if (existingConvId.HasValue)
        {
            conversationId = existingConvId.Value;
        }
        else
        {
            var conv = new Conversation
            {
                Title = null,
                IsGroup = false,
                CreatedAt = now
            };
            _db.Conversations.Add(conv);
            _db.ConversationMembers.AddRange(
                new ConversationMember { ConversationId = conv.Id, UserId = userId, JoinedAt = now },
                new ConversationMember { ConversationId = conv.Id, UserId = post.UserId, JoinedAt = now }
            );
            conversationId = conv.Id;
        }

        var message = new Message
        {
            ConversationId = conversationId,
            SenderId = userId,
            Content = content.Trim(),
            ReplyToPostId = post.Id,
            CreatedAt = now
        };
        _db.Messages.Add(message);

        await _db.SaveChangesAsync();

        return (true, 201, null, new PrivateReplyResponseDto
        {
            ConversationId = conversationId,
            MessageId = message.Id
        });
    }
}
