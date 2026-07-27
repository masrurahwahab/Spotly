using System;

namespace Spotly.Core.Entities;

public class User
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public string Email { get; set; } = string.Empty;
    public string PasswordHash { get; set; } = string.Empty;
    public string DisplayName { get; set; } = string.Empty;
    public string? AvatarUrl { get; set; }
    public string? Bio { get; set; }
    public bool IsPrivate { get; set; } = false;
    public string Role { get; set; } = "user"; // "user" | "mod" | "admin"
    public string? GoogleId { get; set; }
    public string? AppleId { get; set; }
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
}
