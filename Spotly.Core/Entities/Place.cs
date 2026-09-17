using System;
using System.Collections.Generic;
using NetTopologySuite.Geometries;

namespace Spotly.Core.Entities;

public class Place
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public string Name { get; set; } = string.Empty;
    public string Category { get; set; } = string.Empty;
    public string? Description { get; set; }
    public string? Address { get; set; }
    public string? Area { get; set; } 
    public Point Location { get; set; } = null!;
    public decimal AvgRating { get; set; } = 0;
    public int ReviewCount { get; set; } = 0;
    public Guid CreatedBy { get; set; }
    public User Creator { get; set; } = null!;
    public List<string> Tags { get; set; } = new();
    public string? ThumbnailUrl { get; set; }
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    public NpgsqlTypes.NpgsqlTsVector? SearchVector { get; set; }

    
    public List<PlaceHighlight> Highlights { get; set; } = new();
    public List<MediaAsset> Photos { get; set; } = new();
}
