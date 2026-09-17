using System;
using System.IO;
using System.Threading.Tasks;
using Spotly.Core.DTOs.Media;

namespace Spotly.Core.Interfaces;

public interface IMediaService
{
    Task<PresignResponse> PresignUploadAsync(Guid userId, PresignRequest request);
    Task<string> ConfirmUploadAsync(Guid userId, Guid mediaAssetId, Guid placeId);
    Task<MediaUploadResponse> UploadAsync(Guid userId, string mimeType, byte[] bytes);
    Task<MediaUploadResultDto?> GetFileAsync(string fileKey);
}
