using System;
using System.Collections.Generic;

namespace Spotly.Core.DTOs.Places;

public class PlaceHighlightDto
{
    public string Icon { get; set; } = string.Empty;
    public string Label { get; set; } = string.Empty;
}

public class TopReviewDto
{
    public Guid Id { get; set; }
    public string DisplayName { get; set; } = string.Empty;
    public string? AvatarUrl { get; set; }
    public int Rating { get; set; }
    public string? Comment { get; set; }
    public DateTime CreatedAt { get; set; }
}

public class PlaceResponse
{
    public Guid Id { get; set; }
    public string Name { get; set; } = string.Empty;
    public string Category { get; set; } = string.Empty;
    public string? Description { get; set; }
    public string? Address { get; set; }
    public string? Area { get; set; }
    public double Lat { get; set; }
    public double Lng { get; set; }
    public decimal AvgRating { get; set; }
    public int ReviewCount { get; set; }
    public Guid CreatedBy { get; set; }
    public List<string> Tags { get; set; } = new();
    public DateTime CreatedAt { get; set; }
    public string? ThumbnailUrl { get; set; }
    public List<string> Photos { get; set; } = new();
    public List<PlaceHighlightDto> Highlights { get; set; } = new();
    public List<TopReviewDto> TopReviews { get; set; } = new();
    public bool? IsVisitedByMe { get; set; }
    public bool? IsSavedByMe { get; set; }
}
