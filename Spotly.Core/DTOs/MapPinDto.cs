using System;

namespace Spotly.Core.DTOs;

public class MapPinDto
{
    public Guid PlaceId { get; set; }
    public string Name { get; set; } = string.Empty;
    public double Lat { get; set; }
    public double Lng { get; set; }
    public string Category { get; set; } = string.Empty;
    public decimal AvgRating { get; set; }
    public string? ThumbnailUrl { get; set; }
    public bool IsCreatedByMe { get; set; }
}

public class MapPlacesResponseDto
{
    public List<MapPinDto> Places { get; set; } = new();
}
