using System;
using System.Collections.Generic;

namespace Spotly.Core.DTOs;

public class SearchResultDto
{
    public Guid PlaceId { get; set; }
    public string Name { get; set; } = string.Empty;
    public string Category { get; set; } = string.Empty;
    public double? DistanceKm { get; set; }
    public double MatchScore { get; set; }
    public List<string> VibeTags { get; set; } = new();
    public decimal AvgRating { get; set; }
    public string? ThumbnailUrl { get; set; }
}

public class SearchResponseDto
{
    public List<SearchResultDto> Results { get; set; } = new();
    public string? NextCursor { get; set; }
    public int TotalCount { get; set; }
}
