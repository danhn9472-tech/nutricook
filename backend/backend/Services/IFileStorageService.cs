using Microsoft.AspNetCore.Http;

namespace backend.Services;

public interface IFileStorageService
{
    Task<(string ImageUrl, string ThumbnailUrl)> SaveFoodImageAsync(IFormFile file);
    Task<string> SaveAvatarImageAsync(IFormFile file);
}
