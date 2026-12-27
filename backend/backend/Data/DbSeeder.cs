using System.Text.Json;
using backend.Entities;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;

namespace backend.Data;

public static class DbSeeder
{
    public static async Task SeedAsync(AppDbContext db)
    {
        if (await db.Users.AnyAsync())
        {
            return;
        }

        var now = DateTime.UtcNow;
        var today = DateOnly.FromDateTime(now);
        var hasher = new PasswordHasher<User>();

        // 1. Users (Mật khẩu mặc định cho tất cả tài khoản mẫu: 123456)
        var minhAnh = new User
        {
            Username = "minhanh",
            FullName = "Minh Anh",
            FriendCode = "FOOD-MINH",
            CurrentStreak = 3,
            LastPostDate = today,
            CreatedAt = now.AddDays(-10)
        };
        minhAnh.PasswordHash = hasher.HashPassword(minhAnh, "123456");

        var hoangNam = new User
        {
            Username = "hoangnam",
            FullName = "Hoàng Nam",
            FriendCode = "FOOD-NAM1",
            CurrentStreak = 2,
            LastPostDate = today,
            CreatedAt = now.AddDays(-9)
        };
        hoangNam.PasswordHash = hasher.HashPassword(hoangNam, "123456");

        var thaoChi = new User
        {
            Username = "thaochi",
            FullName = "Thảo Chi",
            FriendCode = "FOOD-CHI2",
            CurrentStreak = 1,
            LastPostDate = today.AddDays(-1),
            CreatedAt = now.AddDays(-8)
        };
        thaoChi.PasswordHash = hasher.HashPassword(thaoChi, "123456");

        var ducBao = new User
        {
            Username = "ducbao",
            FullName = "Đức Bảo",
            FriendCode = "FOOD-BAO3",
            CurrentStreak = 0,
            CreatedAt = now.AddDays(-5)
        };
        ducBao.PasswordHash = hasher.HashPassword(ducBao, "123456");

        db.Users.AddRange(minhAnh, hoangNam, thaoChi, ducBao);

        // 2. Friendships (Minh Anh <-> Hoàng Nam, Thảo Chi đã kết bạn; Đức Bảo đang chờ accept)
        db.Friendships.AddRange(
            new Friendship { UserId = minhAnh.Id, FriendId = hoangNam.Id, Status = "ACCEPTED", CreatedAt = now.AddDays(-7) },
            new Friendship { UserId = hoangNam.Id, FriendId = minhAnh.Id, Status = "ACCEPTED", CreatedAt = now.AddDays(-7) },
            new Friendship { UserId = minhAnh.Id, FriendId = thaoChi.Id, Status = "ACCEPTED", CreatedAt = now.AddDays(-6) },
            new Friendship { UserId = thaoChi.Id, FriendId = minhAnh.Id, Status = "ACCEPTED", CreatedAt = now.AddDays(-6) },
            new Friendship { UserId = ducBao.Id, FriendId = minhAnh.Id, Status = "PENDING", CreatedAt = now.AddHours(-3) }
        );

        // 3. Places (Khu vực Hutech / Bình Thạnh / TP.HCM)
        var phoThin = new Place
        {
            Name = "Phở Thìn Bình Thạnh",
            Address = "475A Điện Biên Phủ, Bình Thạnh, TP.HCM",
            Latitude = 10.8025,
            Longitude = 106.7140,
            CreatedByUserId = minhAnh.Id,
            CreatedAt = now.AddDays(-5)
        };

        var comTam = new Place
        {
            Name = "Cơm Tấm Ba Ghiền",
            Address = "84 Đặng Văn Ngữ, Phú Nhuận, TP.HCM",
            Latitude = 10.8012,
            Longitude = 106.7152,
            CreatedByUserId = minhAnh.Id,
            CreatedAt = now.AddDays(-4)
        };

        var bunBo = new Place
        {
            Name = "Bún Bò Huế Sông Hương",
            Address = "120 Ung Văn Khiêm, Bình Thạnh, TP.HCM",
            Latitude = 10.8034,
            Longitude = 106.7128,
            CreatedByUserId = hoangNam.Id,
            CreatedAt = now.AddDays(-3)
        };

        var traSua = new Place
        {
            Name = "Trà Sữa Phúc Long",
            Address = "425 Điện Biên Phủ, Bình Thạnh, TP.HCM",
            Latitude = 10.8005,
            Longitude = 106.7160,
            CreatedByUserId = thaoChi.Id,
            CreatedAt = now.AddDays(-2)
        };

        db.Places.AddRange(phoThin, comTam, bunBo, traSua);

        // 4. FoodPosts
        var postPho1 = new FoodPost
        {
            UserId = minhAnh.Id,
            PlaceId = phoThin.Id,
            IsPrivateLocation = false,
            ImageUrl = "https://images.unsplash.com/photo-1582878826629-29b7ad1cdc43?w=800",
            ThumbnailUrl = "https://images.unsplash.com/photo-1582878826629-29b7ad1cdc43?w=180",
            Rating = "GOOD",
            Caption = "Phở tái lăn nước dùng siêu đậm đà!",
            Tags = JsonSerializer.Serialize(new[] { "#phở_bò", "#ăn_sáng" }),
            Visibility = "FRIENDS",
            CreatedAt = now.AddHours(-2)
        };

        var postPho2 = new FoodPost
        {
            UserId = hoangNam.Id,
            PlaceId = phoThin.Id,
            IsPrivateLocation = false,
            ImageUrl = "https://images.unsplash.com/photo-1555126634-323283e090fa?w=800",
            ThumbnailUrl = "https://images.unsplash.com/photo-1555126634-323283e090fa?w=180",
            Rating = "GOOD",
            Caption = "Quán ruột gần trường, ăn hoài không ngán.",
            Tags = JsonSerializer.Serialize(new[] { "#phở_bò", "#ăn_trưa" }),
            Visibility = "FRIENDS",
            CreatedAt = now.AddHours(-5)
        };

        var postComTam = new FoodPost
        {
            UserId = minhAnh.Id,
            PlaceId = comTam.Id,
            IsPrivateLocation = false,
            ImageUrl = "https://images.unsplash.com/photo-1512058564366-18510be2db19?w=800",
            ThumbnailUrl = "https://images.unsplash.com/photo-1512058564366-18510be2db19?w=180",
            Rating = "GOOD",
            Caption = "Sườn bì chả miếng nào cũng to ụ.",
            Tags = JsonSerializer.Serialize(new[] { "#cơm_tấm", "#ăn_trưa" }),
            Visibility = "FRIENDS",
            CreatedAt = now.AddDays(-1).AddHours(-3)
        };

        var postBunBo = new FoodPost
        {
            UserId = hoangNam.Id,
            PlaceId = bunBo.Id,
            IsPrivateLocation = false,
            ImageUrl = "https://images.unsplash.com/photo-1569718212165-3a8278d5f624?w=800",
            ThumbnailUrl = "https://images.unsplash.com/photo-1569718212165-3a8278d5f624?w=180",
            Rating = "OK",
            Caption = "Nước lèo ổn, hơi ít chả cua xíu.",
            Tags = JsonSerializer.Serialize(new[] { "#bún_bò" }),
            Visibility = "FRIENDS",
            CreatedAt = now.AddDays(-1).AddHours(-6)
        };

        var postTraSua = new FoodPost
        {
            UserId = thaoChi.Id,
            PlaceId = traSua.Id,
            IsPrivateLocation = false,
            ImageUrl = "https://images.unsplash.com/photo-1558857563-b371033873b8?w=800",
            ThumbnailUrl = "https://images.unsplash.com/photo-1558857563-b371033873b8?w=180",
            Rating = "BAD",
            Caption = "Hôm nay pha hơi ngọt quá, chờ cũng lâu.",
            Tags = JsonSerializer.Serialize(new[] { "#trà_sữa", "#đồ_uống" }),
            Visibility = "FRIENDS",
            CreatedAt = now.AddDays(-2).AddHours(-1)
        };

        var postComNha = new FoodPost
        {
            UserId = minhAnh.Id,
            PlaceId = null,
            IsPrivateLocation = true,
            ImageUrl = "https://images.unsplash.com/photo-1546069901-ba9599a7e63c?w=800",
            ThumbnailUrl = "https://images.unsplash.com/photo-1546069901-ba9599a7e63c?w=180",
            Rating = "GOOD",
            Caption = "Bữa tối tự nấu nhẹ nhàng ở nhà.",
            Tags = null,
            Visibility = "FRIENDS",
            CreatedAt = now.AddDays(-2).AddHours(-4)
        };

        db.FoodPosts.AddRange(postPho1, postPho2, postComTam, postBunBo, postTraSua, postComNha);

        // 5. PostReactions
        db.PostReactions.AddRange(
            new PostReaction { PostId = postPho1.Id, UserId = hoangNam.Id, ReactionType = "HEART", CreatedAt = now.AddHours(-1) },
            new PostReaction { PostId = postComTam.Id, UserId = thaoChi.Id, ReactionType = "YUMMY", CreatedAt = now.AddDays(-1) }
        );

        // 6. Conversations & Messages
        var convDirect1 = new Conversation { IsGroup = false, CreatedAt = now.AddDays(-5) };
        var convDirect2 = new Conversation { IsGroup = false, CreatedAt = now.AddDays(-4) };
        var convGroup = new Conversation { Title = "Hội Ăn Trưa Hutech", IsGroup = true, CreatedAt = now.AddDays(-3) };

        db.Conversations.AddRange(convDirect1, convDirect2, convGroup);

        db.ConversationMembers.AddRange(
            new ConversationMember { ConversationId = convDirect1.Id, UserId = minhAnh.Id, JoinedAt = now.AddDays(-5) },
            new ConversationMember { ConversationId = convDirect1.Id, UserId = hoangNam.Id, JoinedAt = now.AddDays(-5) },
            new ConversationMember { ConversationId = convDirect2.Id, UserId = minhAnh.Id, JoinedAt = now.AddDays(-4) },
            new ConversationMember { ConversationId = convDirect2.Id, UserId = thaoChi.Id, JoinedAt = now.AddDays(-4) },
            new ConversationMember { ConversationId = convGroup.Id, UserId = minhAnh.Id, JoinedAt = now.AddDays(-3) },
            new ConversationMember { ConversationId = convGroup.Id, UserId = hoangNam.Id, JoinedAt = now.AddDays(-3) },
            new ConversationMember { ConversationId = convGroup.Id, UserId = thaoChi.Id, JoinedAt = now.AddDays(-3) }
        );

        db.Messages.AddRange(
            new Message
            {
                ConversationId = convDirect1.Id,
                SenderId = hoangNam.Id,
                Content = "Quán phở này sáng mai đi ăn lại không?",
                ReplyToPostId = postPho1.Id,
                CreatedAt = now.AddMinutes(-45)
            },
            new Message
            {
                ConversationId = convDirect1.Id,
                SenderId = minhAnh.Id,
                Content = "Chốt kèo luôn, 7h30 nha!",
                CreatedAt = now.AddMinutes(-30)
            },
            new Message
            {
                ConversationId = convGroup.Id,
                SenderId = thaoChi.Id,
                Content = "Trưa nay ăn gì mọi người ơi?",
                CreatedAt = now.AddHours(-2)
            },
            new Message
            {
                ConversationId = convGroup.Id,
                SenderId = hoangNam.Id,
                Content = "Qua Cơm Tấm Ba Ghiền đi!",
                CreatedAt = now.AddHours(-1)
            }
        );

        await db.SaveChangesAsync();
    }
}
