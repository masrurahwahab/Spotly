using System;
using System.Collections.Generic;

namespace Spotly.Core.Entities;

public class Review
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid UserId { get; set; }
    public User User { get; set; } = null!;
    
    public Guid PlaceId { get; set; }
    public Place Place { get; set; } = null!;
    
    public int Rating { get; set; } 
    public string? Comment { get; set; }
    
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    public DateTime UpdatedAt { get; set; } = DateTime.UtcNow;

    
    public List<ReviewMedia> Media { get; set; } = new();
}
