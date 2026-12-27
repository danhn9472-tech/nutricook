using backend.Common;
using backend.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace backend.Controllers;

[ApiController]
[Authorize]
[Route("api/calendar")]
public class CalendarController : ControllerBase
{
    private readonly ICalendarService _calendarService;

    public CalendarController(ICalendarService calendarService)
    {
        _calendarService = calendarService;
    }

    [HttpGet("overview")]
    public async Task<IActionResult> GetOverview([FromQuery] int month, [FromQuery] int year)
    {
        if (month < 1 || month > 12 || year < 2000 || year > 2100)
        {
            return BadRequest(new { message = "Tháng hoặc năm không hợp lệ." });
        }

        var overview = await _calendarService.GetOverviewAsync(User.GetUserId(), month, year);
        return Ok(overview);
    }

    [HttpGet("day-details")]
    public async Task<IActionResult> GetDayDetails([FromQuery] DateOnly date)
    {
        var details = await _calendarService.GetDayDetailsAsync(User.GetUserId(), date);
        return Ok(details);
    }
}
