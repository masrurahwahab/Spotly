namespace Spotly.Core.DTOs.Auth;

public class ExternalLoginRequest
{
    public string IdToken { get; set; } = string.Empty;
    public string? DisplayName { get; set; }
}
