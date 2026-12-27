using backend.Entities;
using Microsoft.EntityFrameworkCore;

namespace backend.Data;

public class AppDbContext : DbContext
{
    public AppDbContext(DbContextOptions<AppDbContext> options) : base(options) { }

    public DbSet<User> Users => Set<User>();
    public DbSet<Friendship> Friendships => Set<Friendship>();
    public DbSet<Place> Places => Set<Place>();
    public DbSet<FoodPost> FoodPosts => Set<FoodPost>();
    public DbSet<PostReaction> PostReactions => Set<PostReaction>();
    public DbSet<Conversation> Conversations => Set<Conversation>();
    public DbSet<ConversationMember> ConversationMembers => Set<ConversationMember>();
    public DbSet<Message> Messages => Set<Message>();
    public DbSet<SavedPlace> SavedPlaces => Set<SavedPlace>();

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        base.OnModelCreating(modelBuilder);

        // Users
        modelBuilder.Entity<User>(entity =>
        {
            entity.HasIndex(u => u.Username).IsUnique();
            entity.HasIndex(u => u.FriendCode).IsUnique();
        });

        // Friendships
        modelBuilder.Entity<Friendship>(entity =>
        {
            entity.HasIndex(f => new { f.UserId, f.FriendId }).IsUnique();

            entity.HasOne(f => f.User)
                .WithMany()
                .HasForeignKey(f => f.UserId)
                .OnDelete(DeleteBehavior.Restrict);

            entity.HasOne(f => f.Friend)
                .WithMany()
                .HasForeignKey(f => f.FriendId)
                .OnDelete(DeleteBehavior.Restrict);
        });

        // Places
        modelBuilder.Entity<Place>(entity =>
        {
            entity.HasIndex(p => new { p.Latitude, p.Longitude });

            entity.HasOne(p => p.CreatedByUser)
                .WithMany()
                .HasForeignKey(p => p.CreatedByUserId)
                .OnDelete(DeleteBehavior.Restrict);
        });

        // FoodPosts
        modelBuilder.Entity<FoodPost>(entity =>
        {
            entity.HasIndex(fp => new { fp.UserId, fp.CreatedAt })
                .IsDescending(false, true);
            entity.HasIndex(fp => fp.PlaceId);

            entity.HasOne(fp => fp.User)
                .WithMany()
                .HasForeignKey(fp => fp.UserId)
                .OnDelete(DeleteBehavior.Restrict);

            entity.HasOne(fp => fp.Place)
                .WithMany()
                .HasForeignKey(fp => fp.PlaceId)
                .OnDelete(DeleteBehavior.SetNull);
        });

        // PostReactions (Strict Single Reaction per User-Post)
        modelBuilder.Entity<PostReaction>(entity =>
        {
            entity.HasIndex(pr => new { pr.PostId, pr.UserId })
                .IsUnique()
                .HasDatabaseName("UQ_Post_User_Reaction");

            entity.HasOne(pr => pr.Post)
                .WithMany()
                .HasForeignKey(pr => pr.PostId)
                .OnDelete(DeleteBehavior.Cascade);

            entity.HasOne(pr => pr.User)
                .WithMany()
                .HasForeignKey(pr => pr.UserId)
                .OnDelete(DeleteBehavior.Restrict);
        });

        // ConversationMembers
        modelBuilder.Entity<ConversationMember>(entity =>
        {
            entity.HasIndex(cm => new { cm.ConversationId, cm.UserId }).IsUnique();

            entity.HasOne(cm => cm.Conversation)
                .WithMany()
                .HasForeignKey(cm => cm.ConversationId)
                .OnDelete(DeleteBehavior.Cascade);

            entity.HasOne(cm => cm.User)
                .WithMany()
                .HasForeignKey(cm => cm.UserId)
                .OnDelete(DeleteBehavior.Restrict);
        });

        // Messages
        modelBuilder.Entity<Message>(entity =>
        {
            entity.HasIndex(m => new { m.ConversationId, m.CreatedAt })
                .IsDescending(false, true);

            entity.HasOne(m => m.Conversation)
                .WithMany()
                .HasForeignKey(m => m.ConversationId)
                .OnDelete(DeleteBehavior.Cascade);

            entity.HasOne(m => m.Sender)
                .WithMany()
                .HasForeignKey(m => m.SenderId)
                .OnDelete(DeleteBehavior.Restrict);

            entity.HasOne(m => m.ReplyToPost)
                .WithMany()
                .HasForeignKey(m => m.ReplyToPostId)
                .OnDelete(DeleteBehavior.SetNull);

            entity.HasOne(m => m.SharedPlace)
                .WithMany()
                .HasForeignKey(m => m.SharedPlaceId)
                .OnDelete(DeleteBehavior.SetNull);
        });

        // SavedPlaces
        modelBuilder.Entity<SavedPlace>(entity =>
        {
            entity.HasIndex(sp => new { sp.UserId, sp.PlaceId }).IsUnique();

            entity.HasOne(sp => sp.User)
                .WithMany()
                .HasForeignKey(sp => sp.UserId)
                .OnDelete(DeleteBehavior.Cascade);

            entity.HasOne(sp => sp.Place)
                .WithMany()
                .HasForeignKey(sp => sp.PlaceId)
                .OnDelete(DeleteBehavior.Cascade);
        });
    }
}
