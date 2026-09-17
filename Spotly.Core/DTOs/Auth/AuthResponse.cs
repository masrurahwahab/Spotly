using System;

namespace Spotly.Core.DTOs.Auth;

public class AuthResponse
{
    public Guid UserId { get; set; }
    public string AccessToken { get; set; } = string.Empty;
    public string RefreshToken { get; set; } = string.Empty;
    public int ExpiresIn { get; set; } 
    public string Role { get; set; } = "user";
}
