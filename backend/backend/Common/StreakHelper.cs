using backend.Data;
using backend.Entities;
using Microsoft.EntityFrameworkCore;

namespace backend.Common;

public static class StreakHelper
{
    public static readonly TimeSpan VietnamOffset = TimeSpan.FromHours(7);

    public static DateOnly ToVietnamDate(DateTime utcDateTime)
    {
        var utc = DateTime.SpecifyKind(utcDateTime, DateTimeKind.Utc);
        return DateOnly.FromDateTime(utc + VietnamOffset);
    }

    public static DateOnly TodayVietnam() => ToVietnamDate(DateTime.UtcNow);

    public static int GetActiveStreak(int currentStreak, DateOnly? lastPostDate)
    {
        var today = TodayVietnam();
        return (lastPostDate == today || lastPostDate == today.AddDays(-1))
            ? currentStreak
            : 0;
    }

    public static int GetActiveStreak(User user) =>
        GetActiveStreak(user.CurrentStreak, user.LastPostDate);

    public static async Task RecalculateStreakAsync(AppDbContext db, User user)
    {
        var postTimestamps = await db.FoodPosts
            .AsNoTracking()
            .Where(fp => fp.UserId == user.Id)
            .Select(fp => fp.CreatedAt)
            .ToListAsync();

        if (postTimestamps.Count == 0)
        {
            user.CurrentStreak = 0;
            user.LastPostDate = null;
            return;
        }

        var distinctDates = postTimestamps
            .Select(ToVietnamDate)
            .Distinct()
            .OrderByDescending(d => d)
            .ToList();

        var latestDate = distinctDates[0];
        user.LastPostDate = latestDate;

        var today = TodayVietnam();
        if (latestDate != today && latestDate != today.AddDays(-1))
        {
            user.CurrentStreak = 0;
            return;
        }

        int streak = 1;
        var expected = latestDate.AddDays(-1);
        for (int i = 1; i < distinctDates.Count; i++)
        {
            if (distinctDates[i] == expected)
            {
                streak++;
                expected = expected.AddDays(-1);
            }
            else if (distinctDates[i] < expected)
            {
                break;
            }
        }

        user.CurrentStreak = streak;
    }
}
