using System;
using System.Collections.Generic;

namespace Spotly.Core.DTOs;

public class PersonalityTagDto
{
    public string Label { get; set; } = string.Empty;
    public string Color { get; set; } = "teal";
}

public class ProfileDto
{
    public Guid UserId { get; set; }
    public string DisplayName { get; set; } = string.Empty;
    public string? Email { get; set; }
    public string? AvatarUrl { get; set; }
    public string? Bio { get; set; }
    public bool? IsProfilePublic { get; set; }
    public string Role { get; set; } = "user";
    public int VisitedCount { get; set; }
    public int ReviewCount { get; set; }
    public int FollowerCount { get; set; }
    public int FollowingCount { get; set; }
    public bool? IsFollowedByRequester { get; set; }
    public List<PersonalityTagDto> PersonalityTags { get; set; } = new();
    public int Level => (VisitedCount / 20) + 1;
    public string LevelLabel => "Explorer";
}

public class UpdateProfileDto
{
    public string? DisplayName { get; set; }
    public string? Bio { get; set; }
    public bool? IsProfilePublic { get; set; }
    public List<PersonalityTagDto>? PersonalityTags { get; set; }
}
