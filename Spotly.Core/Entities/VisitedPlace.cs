using System;

namespace Spotly.Core.Entities;

public class VisitedPlace
{
    public Guid UserId { get; set; }
    public User User { get; set; } = null!;

    public Guid PlaceId { get; set; }
    public Place Place { get; set; } = null!;

    public DateTime VisitedAt { get; set; } = DateTime.UtcNow;
    public string Source { get; set; } = "manual"; 
}
