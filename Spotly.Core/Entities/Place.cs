using System;
using NetTopologySuite.Geometries;

namespace Spotly.Core.Entities;

public class Place
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public string Name { get; set; } = string.Empty;
    public string Category { get; set; } = string.Empty;
    public string? Description { get; set; }
    public string? Address { get; set; }
    public Point Location { get; set; } = null!;
    public decimal AvgRating { get; set; } = 0;
    public int ReviewCount { get; set; } = 0;
    public Guid CreatedBy { get; set; }
    public User Creator { get; set; } = null!;
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
}
