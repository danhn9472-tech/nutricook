using System.Globalization;
using System.Net.Http.Headers;
using System.Text;
using System.Text.Json;
using System.Text.Json.Serialization;
using backend.Common;
using backend.DTOs.Posts;

namespace backend.Services;

public interface IFoodAiService
{
    Task<(bool Success, int StatusCode, string? Error, PredictFoodTagsResponseDto? Data)> PredictTagsAsync(
        IFormFile image,
        CancellationToken cancellationToken = default);
}

public class FoodAiService : IFoodAiService
{
    private static readonly JsonSerializerOptions JsonOptions = new()
    {
        PropertyNameCaseInsensitive = true
    };

    private static readonly string[] DrinkKeywords =
    {
        "ca phe", "coffee", "bac xiu", "espresso", "latte", "cappuccino", "americano",
        "tra sua", "milk tea", "tra dao", "tra chanh", "tra vai", "tra sen", "matcha",
        "sinh to", "smoothie", "nuoc ep", "nuoc mia", "nuoc dua", "nuoc ngot", "juice",
        "soda", "cocktail", "mocktail", "cacao", "chocolate", "yogurt", "sua chua",
        "bia", "beer", "drink", "beverage", "tea", "che"
    };

    private readonly IHttpClientFactory _httpClientFactory;
    private readonly IConfiguration _configuration;
    private readonly ILogger<FoodAiService> _logger;

    public FoodAiService(
        IHttpClientFactory httpClientFactory,
        IConfiguration configuration,
        ILogger<FoodAiService> logger)
    {
        _httpClientFactory = httpClientFactory;
        _configuration = configuration;
        _logger = logger;
    }

    public async Task<(bool Success, int StatusCode, string? Error, PredictFoodTagsResponseDto? Data)> PredictTagsAsync(
        IFormFile image,
        CancellationToken cancellationToken = default)
    {
        var aiBaseUrl = (_configuration["AiService:BaseUrl"] ?? "http://localhost:8000").TrimEnd('/');
        var predictUrl = $"{aiBaseUrl}/predict-tag";

        try
        {
            using var client = _httpClientFactory.CreateClient();
            client.Timeout = TimeSpan.FromSeconds(30);

            using var form = new MultipartFormDataContent();
            await using var stream = image.OpenReadStream();
            using var fileContent = new StreamContent(stream);
            if (!string.IsNullOrWhiteSpace(image.ContentType))
            {
                fileContent.Headers.ContentType = MediaTypeHeaderValue.Parse(image.ContentType);
            }

            var fileName = string.IsNullOrWhiteSpace(image.FileName) ? "photo.jpg" : image.FileName;
            form.Add(fileContent, "file", fileName);

            using var response = await client.PostAsync(predictUrl, form, cancellationToken);
            var body = await response.Content.ReadAsStringAsync(cancellationToken);

            if (!response.IsSuccessStatusCode)
            {
                _logger.LogWarning("AI service returned {StatusCode}: {Body}", response.StatusCode, body);
                return (false, StatusCodes.Status502BadGateway, "Dịch vụ AI trả về lỗi.", null);
            }

            var aiResult = JsonSerializer.Deserialize<AiPredictResponse>(body, JsonOptions);
            if (aiResult == null)
            {
                return (false, StatusCodes.Status502BadGateway, "Không thể đọc kết quả từ dịch vụ AI.", null);
            }

            var result = BuildFoodTagsResponse(aiResult, DateTime.UtcNow);
            return (true, StatusCodes.Status200OK, null, result);
        }
        catch (Exception ex) when (ex is HttpRequestException or TaskCanceledException)
        {
            _logger.LogError(ex, "Failed to call AI service at {Url}", predictUrl);
            return (false, StatusCodes.Status503ServiceUnavailable, "Không thể kết nối tới dịch vụ AI.", null);
        }
    }

    public static PredictFoodTagsResponseDto BuildFoodTagsResponse(AiPredictResponse aiResult, DateTime utcNow)
    {
        if (!aiResult.IsFood)
        {
            return new PredictFoodTagsResponseDto
            {
                IsFood = false,
                Label = null,
                Confidence = aiResult.Confidence,
                Tags = new List<string>()
            };
        }

        var rawLabel = !string.IsNullOrWhiteSpace(aiResult.Label)
            ? aiResult.Label.Trim()
            : aiResult.Tag?.Trim().TrimStart('#') ?? string.Empty;

        var tags = new List<string>();
        var foodTag = FormatHashtag(rawLabel);
        if (!string.IsNullOrEmpty(foodTag))
        {
            tags.Add(foodTag);
        }

        var vietnamNow = DateTime.SpecifyKind(utcNow, DateTimeKind.Utc) + StreakHelper.VietnamOffset;
        var hour = vietnamNow.Hour;
        var isDrink = IsDrinkLabel(rawLabel);

        if (isDrink)
        {
            if (hour >= 22 || hour <= 5)
            {
                AddUniqueTag(tags, "#quán_cafe_24h");
                AddUniqueTag(tags, "#24h");
            }
        }
        else
        {
            if (hour >= 5 && hour <= 8)
            {
                AddUniqueTag(tags, "#ăn_sáng");
            }
            else if (hour >= 11 && hour <= 13)
            {
                AddUniqueTag(tags, "#ăn_trưa");
            }
            else if (hour >= 18 && hour <= 21)
            {
                AddUniqueTag(tags, "#ăn_tối");
            }
            else if (hour >= 22 || hour <= 4)
            {
                AddUniqueTag(tags, "#ăn_khuya");
            }
        }

        return new PredictFoodTagsResponseDto
        {
            IsFood = true,
            Label = string.IsNullOrWhiteSpace(rawLabel) ? null : rawLabel,
            Confidence = aiResult.Confidence,
            Tags = tags
        };
    }

    private static void AddUniqueTag(List<string> tags, string tag)
    {
        if (!tags.Contains(tag, StringComparer.OrdinalIgnoreCase))
        {
            tags.Add(tag);
        }
    }

    private static string FormatHashtag(string raw)
    {
        if (string.IsNullOrWhiteSpace(raw)) return string.Empty;
        var normalized = string.Join(
            '_',
            raw.Trim()
                .TrimStart('#')
                .Split(new[] { ' ', '-', '\t' }, StringSplitOptions.RemoveEmptyEntries))
            .ToLowerInvariant();
        return string.IsNullOrEmpty(normalized) ? string.Empty : $"#{normalized}";
    }

    private static bool IsDrinkLabel(string label)
    {
        if (string.IsNullOrWhiteSpace(label)) return false;
        var ascii = RemoveVietnameseDiacritics(label).ToLowerInvariant();
        foreach (var keyword in DrinkKeywords)
        {
            if (keyword == "che" || keyword == "tea")
            {
                var words = ascii.Split(new[] { ' ', '_', '-' }, StringSplitOptions.RemoveEmptyEntries);
                if (words.Contains(keyword)) return true;
            }
            else if (ascii.Contains(keyword, StringComparison.Ordinal))
            {
                return true;
            }
        }
        return false;
    }

    private static string RemoveVietnameseDiacritics(string text)
    {
        var normalized = text.Normalize(NormalizationForm.FormD);
        var sb = new StringBuilder(normalized.Length);
        foreach (var ch in normalized)
        {
            if (CharUnicodeInfo.GetUnicodeCategory(ch) != UnicodeCategory.NonSpacingMark)
            {
                sb.Append(ch == 'đ' ? 'd' : ch == 'Đ' ? 'D' : ch);
            }
        }
        return sb.ToString().Normalize(NormalizationForm.FormC);
    }

    public sealed class AiPredictResponse
    {
        [JsonPropertyName("is_food")]
        public bool IsFood { get; set; }

        [JsonPropertyName("tag")]
        public string? Tag { get; set; }

        [JsonPropertyName("label")]
        public string? Label { get; set; }

        [JsonPropertyName("confidence")]
        public double Confidence { get; set; }
    }
}
