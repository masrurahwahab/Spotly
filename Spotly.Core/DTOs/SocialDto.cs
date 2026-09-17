using System;

namespace Spotly.Core.DTOs;

public class FollowUserDto
{
    public Guid UserId { get; set; }
    public string DisplayName { get; set; } = string.Empty;
    public string? AvatarUrl { get; set; }
    public bool? IsFollowedByRequester { get; set; }
}

public class MomentRequestDto
{
    public Guid PlaceId { get; set; }
    public Guid MediaAssetId { get; set; }
    public string? Caption { get; set; }
}

public class MomentResponseDto
{
    public Guid MomentId { get; set; }
}

public class MomentListDto
{
    public Guid MomentId { get; set; }
    public Guid UserId { get; set; }
    public string DisplayName { get; set; } = string.Empty;
    public string? AvatarUrl { get; set; }
    public Guid PlaceId { get; set; }
    public string PlaceName { get; set; } = string.Empty;
    public string? ImageUrl { get; set; }
    public string? Caption { get; set; }
    public DateTime CreatedAt { get; set; }
}
