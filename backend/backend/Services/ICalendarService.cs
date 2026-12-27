using backend.DTOs.Calendar;

namespace backend.Services;

public interface ICalendarService
{
    Task<CalendarOverviewDto> GetOverviewAsync(Guid userId, int month, int year);
    Task<List<CalendarDayDetailDto>> GetDayDetailsAsync(Guid userId, DateOnly date);
}
