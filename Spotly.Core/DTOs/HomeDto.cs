using System;
using System.Collections.Generic;

namespace Spotly.Core.DTOs;

public class VibeDto
{
    public string Label { get; set; } = string.Empty;
    public string BadgeLabel { get; set; } = string.Empty;
    public string Subtitle { get; set; } = string.Empty;
    public string? ImageUrl { get; set; }
    public string Query { get; set; } = string.Empty;
}

public class TrendingSpotDto
{
    public Guid PlaceId { get; set; }
    public string Name { get; set; } = string.Empty;
    public string Category { get; set; } = string.Empty;
    public string? Area { get; set; }
    public string? ThumbnailUrl { get; set; }
    public decimal AvgRating { get; set; }
    public List<string> Tags { get; set; } = new();
    public bool IsSavedByMe { get; set; }
}

public class HomeFeedDto
{
    public List<VibeDto> Vibes { get; set; } = new();
    public List<MomentListDto> Activity { get; set; } = new();
    public List<TrendingSpotDto> Trending { get; set; } = new();
}