using System;
using System.Collections.Generic;

namespace Spotly.Core.DTOs;

public class ReviewRequestDto
{
    public int Rating { get; set; }
    public string? Comment { get; set; }
    public List<Guid>? MediaAssetIds { get; set; } 
}

public class ReviewResponseDto
{
    public Guid ReviewId { get; set; }
    public Guid PlaceId { get; set; }
    public int Rating { get; set; }
    public string? Comment { get; set; }
    public string DisplayName { get; set; } = string.Empty;
    public string? AvatarUrl { get; set; }
    public List<string> PhotoUrls { get; set; } = new();
    public decimal NewAvgRating { get; set; }
}

public class ReviewListDto
{
    public Guid Id { get; set; }
    public int Rating { get; set; }
    public string? Comment { get; set; }
    public DateTime CreatedAt { get; set; }
    public Guid UserId { get; set; }
    public string DisplayName { get; set; } = string.Empty;
    public string? AvatarUrl { get; set; }
    public List<string> PhotoUrls { get; set; } = new();
    public string? PlaceName { get; set; } 
    public Guid PlaceId { get; set; }
}
