using System;
using System.IO;

namespace Spotly.Core.DTOs.Media;

public class MediaUploadResponse
{
    public Guid MediaAssetId { get; set; }
    public string FileKey { get; set; } = string.Empty;
    public string PublicUrl { get; set; } = string.Empty;
    public string MimeType { get; set; } = string.Empty;
    public long Bytes { get; set; }
}

public class MediaUploadResultDto
{
    public Stream Stream { get; set; } = null!;
    public string ContentType { get; set; } = string.Empty;
}
