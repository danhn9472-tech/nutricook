using backend.DTOs.Map;

namespace backend.Services;

public interface IMapService
{
    Task<List<MapMarkerDto>> GetMarkersAsync(
        Guid userId, double minLat, double maxLat, double minLng, double maxLng, string? rating = null);

    Task<MapSearchResponseDto> SearchAsync(
        Guid userId, string keyword, double? latitude = null, double? longitude = null);
}
