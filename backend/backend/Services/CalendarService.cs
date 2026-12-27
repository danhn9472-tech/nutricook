using backend.Common;
using backend.Data;
using backend.DTOs.Calendar;
using Microsoft.EntityFrameworkCore;

namespace backend.Services;

public class CalendarService : ICalendarService
{
    private readonly AppDbContext _db;

    public CalendarService(AppDbContext db)
    {
        _db = db;
    }

    public async Task<CalendarOverviewDto> GetOverviewAsync(Guid userId, int month, int year)
    {
        var user = await _db.Users
            .AsNoTracking()
            .Where(u => u.Id == userId)
            .Select(u => new { u.CurrentStreak, u.LastPostDate })
            .FirstOrDefaultAsync();

        var activeStreak = user != null
            ? StreakHelper.GetActiveStreak(user.CurrentStreak, user.LastPostDate)
            : 0;

        var startUtc = DateTime.SpecifyKind(
            new DateTime(year, month, 1, 0, 0, 0) - StreakHelper.VietnamOffset,
            DateTimeKind.Utc);
        var endUtc = startUtc.AddMonths(1);

        var posts = await _db.FoodPosts
            .AsNoTracking()
            .Where(fp => fp.UserId == userId && fp.CreatedAt >= startUtc && fp.CreatedAt < endUtc)
            .OrderByDescending(fp => fp.CreatedAt)
            .Select(fp => new { fp.CreatedAt, fp.ThumbnailUrl })
            .ToListAsync();

        var days = posts
            .GroupBy(p => StreakHelper.ToVietnamDate(p.CreatedAt))
            .OrderBy(g => g.Key)
            .Select(g => new CalendarDayDto
            {
                Date = g.Key.ToString("yyyy-MM-dd"),
                PostCount = g.Count(),
                ThumbnailUrl = g.First().ThumbnailUrl
            })
            .ToList();

        return new CalendarOverviewDto
        {
            CurrentStreak = activeStreak,
            Days = days
        };
    }

    public async Task<List<CalendarDayDetailDto>> GetDayDetailsAsync(Guid userId, DateOnly date)
    {
        var startUtc = DateTime.SpecifyKind(
            date.ToDateTime(TimeOnly.MinValue) - StreakHelper.VietnamOffset,
            DateTimeKind.Utc);
        var endUtc = startUtc.AddDays(1);

        return await _db.FoodPosts
            .AsNoTracking()
            .Where(fp => fp.UserId == userId && fp.CreatedAt >= startUtc && fp.CreatedAt < endUtc)
            .OrderByDescending(fp => fp.CreatedAt)
            .Select(fp => new CalendarDayDetailDto
            {
                Id = fp.Id,
                PlaceName = fp.Place != null ? fp.Place.Name : null,
                IsPrivateLocation = fp.IsPrivateLocation,
                ImageUrl = fp.ImageUrl,
                ThumbnailUrl = fp.ThumbnailUrl,
                Rating = fp.Rating,
                Caption = fp.Caption,
                CreatedAt = fp.CreatedAt
            })
            .ToListAsync();
    }
}
