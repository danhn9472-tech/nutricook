using backend.Common;
using backend.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace backend.Controllers;

[ApiController]
[Authorize]
[Route("api/map")]
public class MapController : ControllerBase
{
    private readonly IMapService _mapService;

    public MapController(IMapService mapService)
    {
        _mapService = mapService;
    }

    [HttpGet("markers")]
    public async Task<IActionResult> GetMarkers(
        [FromQuery] double minLat,
        [FromQuery] double maxLat,
        [FromQuery] double minLng,
        [FromQuery] double maxLng,
        [FromQuery] string? rating = "ALL")
    {
        var markers = await _mapService.GetMarkersAsync(
            User.GetUserId(), minLat, maxLat, minLng, maxLng, rating);
        return Ok(markers);
    }

    [HttpGet("search")]
    public async Task<IActionResult> Search(
        [FromQuery] string keyword,
        [FromQuery] double? latitude = null,
        [FromQuery] double? longitude = null)
    {
        var result = await _mapService.SearchAsync(User.GetUserId(), keyword, latitude, longitude);
        return Ok(result);
    }
}
