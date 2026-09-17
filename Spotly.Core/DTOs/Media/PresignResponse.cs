using System;

namespace Spotly.Core.DTOs.Media;

public class PresignResponse
{
    public Guid MediaAssetId { get; set; }
    public string UploadUrl { get; set; } = string.Empty;
    public string FileKey { get; set; } = string.Empty;
    public string PublicUrl { get; set; } = string.Empty;
}
