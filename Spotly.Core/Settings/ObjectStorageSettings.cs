namespace Spotly.Core.Settings;

public class ObjectStorageSettings
{
    public string Endpoint { get; set; } = string.Empty;
    public string BucketName { get; set; } = string.Empty;
    public string AccessKey { get; set; } = string.Empty;
    public string SecretKey { get; set; } = string.Empty;
    public string Region { get; set; } = string.Empty;
    public string PublicCdnBaseUrl { get; set; } = string.Empty;
}
