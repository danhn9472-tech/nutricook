using backend.DTOs.Places;

namespace backend.Services;

public interface IPlaceService
{
    Task<List<PlaceSuggestionDto>> GetNearbySuggestionsAsync(Guid userId, double latitude, double longitude, double radiusMeters = 100);
    Task<List<PlaceSuggestionDto>> AutocompleteAsync(string query, double latitude, double longitude, int limit = 5);
    Task<PlaceTimelineDto?> GetPlaceTimelineAsync(Guid userId, Guid placeId);
    Task<(bool Success, int StatusCode, string? Error, bool IsSaved)> ToggleSavePlaceAsync(Guid userId, Guid placeId);
}
