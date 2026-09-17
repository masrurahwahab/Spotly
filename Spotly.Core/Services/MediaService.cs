using System;
using System.IO;
using System.Threading.Tasks;
using Spotly.Core.DTOs.Media;
using Spotly.Core.Entities;
using Spotly.Core.Exceptions;
using Spotly.Core.Interfaces;
using Spotly.Core.Settings;
using Microsoft.Extensions.Options;

namespace Spotly.Core.Services;

public class MediaService : IMediaService
{
    private readonly IMediaRepository _mediaRepository;
    private readonly IObjectStorageService _objectStorageService;
    private readonly ObjectStorageSettings _settings;

    public MediaService(
        IMediaRepository mediaRepository,
        IObjectStorageService objectStorageService,
        IOptions<ObjectStorageSettings> settings)
    {
        _mediaRepository = mediaRepository;
        _objectStorageService = objectStorageService;
        _settings = settings.Value;
    }

public async Task<PresignResponse> PresignUploadAsync(Guid userId, PresignRequest request)
    {
        var allowedMimeTypes = new[] { "image/jpeg", "image/png", "image/webp" };
        if (!allowedMimeTypes.Contains(request.MimeType))
        {
            throw new BadRequestException("Invalid mime type");
        }

        if (request.FileSizeBytes > 10 * 1024 * 1024) 
        {
            throw new BadRequestException("File too large");
        }

        var mediaAsset = new MediaAsset
        {
            OwnerId = userId,
            FileKey = $"places/{Guid.NewGuid()}{GetExtension(request.MimeType)}",
            MimeType = request.MimeType,
            Bytes = request.FileSizeBytes
        };

        var uploadUrl = await _objectStorageService.GeneratePresignedUploadUrlAsync(mediaAsset.FileKey, mediaAsset.MimeType);
        
        await _mediaRepository.AddAsync(mediaAsset);
        await _mediaRepository.SaveChangesAsync();

        return new PresignResponse
        {
            MediaAssetId = mediaAsset.Id,
            UploadUrl = uploadUrl,
            FileKey = mediaAsset.FileKey,
            PublicUrl = $"{_settings.PublicCdnBaseUrl}/{mediaAsset.FileKey}"
        };
    }

    public async Task<string> ConfirmUploadAsync(Guid userId, Guid mediaAssetId, Guid placeId)
    {
        var mediaAsset = await _mediaRepository.GetByIdAsync(mediaAssetId);
        if (mediaAsset == null || mediaAsset.OwnerId != userId)
        {
            throw new NotFoundException("Media asset not found or unauthorized");
        }

        mediaAsset.PlaceId = placeId;
        await _mediaRepository.SaveChangesAsync();

        return $"{_settings.PublicCdnBaseUrl}/{mediaAsset.FileKey}";
    }

    public async Task<MediaUploadResponse> UploadAsync(Guid userId, string mimeType, byte[] bytes)
    {
        var allowedMimeTypes = new[] { "image/jpeg", "image/png", "image/webp" };
        if (!allowedMimeTypes.Contains(mimeType))
        {
            throw new BadRequestException("Invalid mime type");
        }

        if (bytes.Length == 0 || bytes.Length > 10 * 1024 * 1024) 
        {
            throw new BadRequestException("File too large or empty");
        }

        var mediaAsset = new MediaAsset
        {
            OwnerId = userId,
            FileKey = $"places/{Guid.NewGuid()}{GetExtension(mimeType)}",
            MimeType = mimeType,
            Bytes = bytes.Length
        };

        await _objectStorageService.PutObjectAsync(mediaAsset.FileKey, bytes, mimeType);
        await _mediaRepository.AddAsync(mediaAsset);
        await _mediaRepository.SaveChangesAsync();

        return new MediaUploadResponse
        {
            MediaAssetId = mediaAsset.Id,
            FileKey = mediaAsset.FileKey,
            MimeType = mediaAsset.MimeType,
            Bytes = mediaAsset.Bytes,
            PublicUrl = $"{_settings.PublicCdnBaseUrl.TrimEnd('/')}/{mediaAsset.FileKey}"
        };
    }

public async Task<MediaUploadResultDto?> GetFileAsync(string fileKey)
    {
        var stream = await _objectStorageService.GetObjectStreamAsync(fileKey);
        if (stream == null)
        {
            stream = await _objectStorageService.GetObjectStreamAsync(NormalizeFileKey(fileKey));
        }

        if (stream == null)
        {
            return null;
        }

        var mime = fileKey.ToLowerInvariant().EndsWith(".png") ? "image/png"
            : fileKey.ToLowerInvariant().EndsWith(".webp") ? "image/webp"
            : "image/jpeg";

        return new MediaUploadResultDto { Stream = stream, ContentType = mime };
    }

    // Guards against legacy keys recorded without a dot before the extension
    // (e.g. "places/{guid}jpg" instead of "places/{guid}.jpg").
    private static string NormalizeFileKey(string fileKey)
    {
        var lower = fileKey.ToLowerInvariant();
        if (lower.EndsWith(".jpg") || lower.EndsWith(".jpeg") ||
            lower.EndsWith(".png") || lower.EndsWith(".webp"))
        {
            return fileKey;
        }

        return lower.EndsWith("jpg") ? fileKey + ".jpg"
            : lower.EndsWith("png") ? fileKey + ".png"
            : lower.EndsWith("webp") ? fileKey + ".webp"
            : fileKey;
    }

    private string GetExtension(string mimeType)
    {
        return mimeType switch
        {
            "image/jpeg" => ".jpg",
            "image/png" => ".png",
            "image/webp" => ".webp",
            _ => ""
        };
    }
}
