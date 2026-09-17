using System;
using System.Collections.Generic;

namespace Spotly.Core.Entities;

public class Collection
{
    public Guid Id { get; set; } = Guid.NewGuid();
    
    public Guid UserId { get; set; }
    public User User { get; set; } = null!;

    public string Name { get; set; } = string.Empty;
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    public ICollection<CollectionPlace> CollectionPlaces { get; set; } = new List<CollectionPlace>();
}
