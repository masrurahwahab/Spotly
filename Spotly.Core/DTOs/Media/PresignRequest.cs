namespace Spotly.Core.DTOs.Media;

public class PresignRequest
{
    public string MimeType { get; set; } = string.Empty;
    public long FileSizeBytes { get; set; }
}
