using System.Text.Json;
using backend.Common;
using backend.Data;
using backend.DTOs.Map;
using Microsoft.EntityFrameworkCore;

namespace backend.Services;

public class MapService : IMapService
{
    private readonly AppDbContext _db;

    public MapService(AppDbContext db)
    {
        _db = db;
    }

    public async Task<List<MapMarkerDto>> GetMarkersAsync(
        Guid userId, double minLat, double maxLat, double minLng, double maxLng, string? rating = null)
    {
        var friendIds = await _db.Friendships
            .AsNoTracking()
            .Where(f => f.UserId == userId && f.Status == "ACCEPTED")
            .Select(f => f.FriendId)
            .ToListAsync();

        var posts = await _db.FoodPosts
            .AsNoTracking()
            .Where(fp => !fp.IsPrivateLocation &&
                         fp.PlaceId.HasValue &&
                         fp.Place != null &&
                         fp.Place.Latitude >= minLat && fp.Place.Latitude <= maxLat &&
                         fp.Place.Longitude >= minLng && fp.Place.Longitude <= maxLng &&
                         (fp.UserId == userId || (friendIds.Contains(fp.UserId) && fp.Visibility != "ONLY_ME")))
            .OrderByDescending(fp => fp.CreatedAt)
            .Select(fp => new
            {
                PlaceId = fp.PlaceId!.Value,
                PlaceName = fp.Place!.Name,
                fp.Place.Latitude,
                fp.Place.Longitude,
                fp.UserId,
                fp.ThumbnailUrl,
                fp.Rating,
                fp.CreatedAt
            })
            .ToListAsync();

        var normalizedRating = string.IsNullOrWhiteSpace(rating) || rating.Equals("ALL", StringComparison.OrdinalIgnoreCase)
            ? null
            : rating.Trim().ToUpperInvariant();

        var savedPlaces = await _db.SavedPlaces
            .AsNoTracking()
            .Where(sp => sp.UserId == userId &&
                         sp.Place.Latitude >= minLat && sp.Place.Latitude <= maxLat &&
                         sp.Place.Longitude >= minLng && sp.Place.Longitude <= maxLng)
            .Select(sp => new
            {
                sp.PlaceId,
                sp.Place.Name,
                sp.Place.Latitude,
                sp.Place.Longitude
            })
            .ToListAsync();

        var savedPlaceIds = savedPlaces.Select(sp => sp.PlaceId).ToHashSet();

        var markers = posts
            .GroupBy(p => p.PlaceId)
            .Select(g =>
            {
                var latest = g.First(); // already ordered by CreatedAt DESC
                return new MapMarkerDto
                {
                    PlaceId = g.Key,
                    Name = latest.PlaceName,
                    Latitude = latest.Latitude,
                    Longitude = latest.Longitude,
                    ThumbnailUrl = latest.ThumbnailUrl,
                    LatestRating = latest.Rating,
                    MyVisitCount = g.Count(x => x.UserId == userId),
                    IsSaved = savedPlaceIds.Contains(g.Key)
                };
            })
            .Where(m => normalizedRating == null || m.LatestRating == normalizedRating)
            .ToList();

        if (normalizedRating == null)
        {
            var existingPlaceIds = markers.Select(m => m.PlaceId).ToHashSet();
            foreach (var sp in savedPlaces)
            {
                if (!existingPlaceIds.Contains(sp.PlaceId))
                {
                    markers.Add(new MapMarkerDto
                    {
                        PlaceId = sp.PlaceId,
                        Name = sp.Name,
                        Latitude = sp.Latitude,
                        Longitude = sp.Longitude,
                        ThumbnailUrl = string.Empty,
                        LatestRating = "SAVED",
                        MyVisitCount = 0,
                        IsSaved = true
                    });
                }
            }
        }

        return markers;
    }

    public async Task<MapSearchResponseDto> SearchAsync(
        Guid userId, string keyword, double? latitude = null, double? longitude = null)
    {
        var kw = keyword?.Trim() ?? string.Empty;
        if (string.IsNullOrEmpty(kw))
        {
            return new MapSearchResponseDto();
        }

        var friendIds = await _db.Friendships
            .AsNoTracking()
            .Where(f => f.UserId == userId && f.Status == "ACCEPTED")
            .Select(f => f.FriendId)
            .ToListAsync();

        var pattern = $"%{kw}%";

        // Visible posts at places that match either place name/address or post tags/caption
        var matchingPosts = await _db.FoodPosts
            .AsNoTracking()
            .Where(fp => !fp.IsPrivateLocation &&
                         fp.PlaceId.HasValue &&
                         fp.Place != null &&
                         (fp.UserId == userId || (friendIds.Contains(fp.UserId) && fp.Visibility != "ONLY_ME")) &&
                         (EF.Functions.ILike(fp.Place.Name, pattern) ||
                          (fp.Place.Address != null && EF.Functions.ILike(fp.Place.Address, pattern)) ||
                          (fp.Tags != null && EF.Functions.ILike(fp.Tags, pattern)) ||
                          (fp.Caption != null && EF.Functions.ILike(fp.Caption, pattern))))
            .OrderByDescending(fp => fp.CreatedAt)
            .Select(fp => new
            {
                PlaceId = fp.PlaceId!.Value,
                PlaceName = fp.Place!.Name,
                PlaceAddress = fp.Place.Address,
                fp.Place.Latitude,
                fp.Place.Longitude,
                fp.ThumbnailUrl,
                fp.Rating,
                fp.Tags
            })
            .ToListAsync();

        // Group matching tags
        var tagPlaceMap = new Dictionary<string, HashSet<Guid>>(StringComparer.OrdinalIgnoreCase);
        var cleanKw = kw.TrimStart('#');

        foreach (var post in matchingPosts)
        {
            if (string.IsNullOrWhiteSpace(post.Tags)) continue;
            List<string>? parsedTags;
            try
            {
                parsedTags = JsonSerializer.Deserialize<List<string>>(post.Tags);
            }
            catch
            {
                continue;
            }
            if (parsedTags == null) continue;

            foreach (var rawTag in parsedTags)
            {
                var tag = rawTag.Trim();
                if (tag.Contains(cleanKw, StringComparison.OrdinalIgnoreCase))
                {
                    if (!tagPlaceMap.TryGetValue(tag, out var placeSet))
                    {
                        placeSet = new HashSet<Guid>();
                        tagPlaceMap[tag] = placeSet;
                    }
                    placeSet.Add(post.PlaceId);
                }
            }
        }

        var matchedTags = tagPlaceMap
            .Select(kvp => new MatchedTagDto
            {
                Tag = kvp.Key,
                MatchingPlacesCount = kvp.Value.Count
            })
            .OrderByDescending(t => t.MatchingPlacesCount)
            .Take(10)
            .ToList();

        // Group matching places (latest post per place)
        var matchedPlacesQuery = matchingPosts
            .GroupBy(p => p.PlaceId)
            .Select(g =>
            {
                var latest = g.First();
                double? distance = (latitude.HasValue && longitude.HasValue)
                    ? Math.Round(GeoHelper.CalculateDistanceMeters(latitude.Value, longitude.Value, latest.Latitude, latest.Longitude), 1)
                    : null;

                return new MatchedPlaceDto
                {
                    PlaceId = g.Key,
                    Name = latest.PlaceName,
                    Address = latest.PlaceAddress,
                    Latitude = latest.Latitude,
                    Longitude = latest.Longitude,
                    DistanceMeters = distance,
                    LatestRating = latest.Rating,
                    ThumbnailUrl = latest.ThumbnailUrl
                };
            });

        var matchedPlaces = (latitude.HasValue && longitude.HasValue
                ? matchedPlacesQuery.OrderBy(p => p.DistanceMeters)
                : matchedPlacesQuery.OrderBy(p => p.Name))
            .Take(20)
            .ToList();

        return new MapSearchResponseDto
        {
            MatchedTags = matchedTags,
            MatchedPlaces = matchedPlaces
        };
    }
}
