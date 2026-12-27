using backend.Common;
using backend.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace backend.Controllers;

[ApiController]
[Authorize]
[Route("api/places")]
public class PlacesController : ControllerBase
{
    private readonly IPlaceService _placeService;

    public PlacesController(IPlaceService placeService)
    {
        _placeService = placeService;
    }

    [HttpGet("nearby-suggestions")]
    public async Task<IActionResult> GetNearbySuggestions(
        [FromQuery] double latitude,
        [FromQuery] double longitude,
        [FromQuery] double radiusMeters = 100)
    {
        var suggestions = await _placeService.GetNearbySuggestionsAsync(
            User.GetUserId(), latitude, longitude, radiusMeters);
        return Ok(suggestions);
    }

    [HttpGet("autocomplete")]
    public async Task<IActionResult> Autocomplete(
        [FromQuery] string query,
        [FromQuery] double latitude,
        [FromQuery] double longitude,
        [FromQuery] int limit = 5)
    {
        var results = await _placeService.AutocompleteAsync(query, latitude, longitude, limit);
        return Ok(results);
    }

    [HttpGet("{id:guid}/timeline")]
    public async Task<IActionResult> GetTimeline(Guid id)
    {
        var timeline = await _placeService.GetPlaceTimelineAsync(User.GetUserId(), id);
        return timeline == null ? NotFound(new { message = "Không tìm thấy địa điểm quán." }) : Ok(timeline);
    }

    [HttpPost("{id:guid}/save")]
    public async Task<IActionResult> ToggleSave(Guid id)
    {
        var (success, statusCode, error, isSaved) = await _placeService.ToggleSavePlaceAsync(User.GetUserId(), id);
        return success ? Ok(new { isSaved }) : StatusCode(statusCode, new { message = error });
    }
}
