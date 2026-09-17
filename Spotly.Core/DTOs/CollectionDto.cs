using System;
using System.Collections.Generic;

namespace Spotly.Core.DTOs;

public class CollectionRequestDto
{
    public string Name { get; set; } = string.Empty;
}

public class CollectionAddPlaceDto
{
    public Guid PlaceId { get; set; }
}

public class CollectionListDto
{
    public Guid Id { get; set; }
    public string Name { get; set; } = string.Empty;
    public int PlaceCount { get; set; }
}

public class CollectionDetailsDto : CollectionListDto
{
    public List<PlaceSummaryDto> Places { get; set; } = new();
}

public class PlaceSummaryDto
{
    public Guid PlaceId { get; set; }
    public string Name { get; set; } = string.Empty;
    public string Category { get; set; } = string.Empty;
    public string? ThumbnailUrl { get; set; }
    public string? Area { get; set; }
    public List<string> Tags { get; set; } = new();
    public decimal AvgRating { get; set; }
    public DateTime? VisitedAt { get; set; }
    public bool HasReview { get; set; }
    public bool IsSaved { get; set; }
}
