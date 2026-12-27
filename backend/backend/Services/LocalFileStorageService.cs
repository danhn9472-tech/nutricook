using SixLabors.ImageSharp;
using SixLabors.ImageSharp.Processing;

namespace backend.Services;

public class LocalFileStorageService : IFileStorageService
{
    private readonly IWebHostEnvironment _env;

    public LocalFileStorageService(IWebHostEnvironment env)
    {
        _env = env;
    }

    public async Task<(string ImageUrl, string ThumbnailUrl)> SaveFoodImageAsync(IFormFile file)
    {
        var webRoot = _env.WebRootPath;
        if (string.IsNullOrWhiteSpace(webRoot))
        {
            webRoot = Path.Combine(_env.ContentRootPath, "wwwroot");
        }

        var imagesDir = Path.Combine(webRoot, "uploads", "images");
        var thumbsDir = Path.Combine(webRoot, "uploads", "thumbs");
        Directory.CreateDirectory(imagesDir);
        Directory.CreateDirectory(thumbsDir);

        var fileId = Guid.NewGuid().ToString("N");
        var ext = Path.GetExtension(file.FileName).ToLowerInvariant();
        if (string.IsNullOrEmpty(ext) || (ext != ".jpg" && ext != ".jpeg" && ext != ".png" && ext != ".webp"))
        {
            ext = ".jpg";
        }

        var imageFileName = $"{fileId}{ext}";
        var thumbFileName = $"{fileId}_thumb.jpg";

        var imagePath = Path.Combine(imagesDir, imageFileName);
        var thumbPath = Path.Combine(thumbsDir, thumbFileName);

        using var inputStream = file.OpenReadStream();
        using var image = await Image.LoadAsync(inputStream);

        // Save original (auto-oriented)
        image.Mutate(x => x.AutoOrient());
        await image.SaveAsync(imagePath);

        // Generate 100x100 thumbnail for map markers
        using var thumb = image.Clone(x => x.Resize(new ResizeOptions
        {
            Size = new Size(100, 100),
            Mode = ResizeMode.Crop
        }));
        await thumb.SaveAsJpegAsync(thumbPath);

        return ($"/uploads/images/{imageFileName}", $"/uploads/thumbs/{thumbFileName}");
    }

    public async Task<string> SaveAvatarImageAsync(IFormFile file)
    {
        var webRoot = _env.WebRootPath;
        if (string.IsNullOrWhiteSpace(webRoot))
        {
            webRoot = Path.Combine(_env.ContentRootPath, "wwwroot");
        }

        var avatarsDir = Path.Combine(webRoot, "uploads", "avatars");
        Directory.CreateDirectory(avatarsDir);

        var fileName = $"{Guid.NewGuid():N}.jpg";
        var avatarPath = Path.Combine(avatarsDir, fileName);

        using var inputStream = file.OpenReadStream();
        using var image = await Image.LoadAsync(inputStream);

        image.Mutate(x => x.AutoOrient().Resize(new ResizeOptions
        {
            Size = new Size(400, 400),
            Mode = ResizeMode.Crop
        }));
        await image.SaveAsJpegAsync(avatarPath);

        return $"/uploads/avatars/{fileName}";
    }
}
