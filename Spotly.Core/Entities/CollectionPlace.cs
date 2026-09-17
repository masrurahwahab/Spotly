using System;

namespace Spotly.Core.Entities;

public class CollectionPlace
{
    public Guid CollectionId { get; set; }
    public Collection Collection { get; set; } = null!;

    public Guid PlaceId { get; set; }
    public Place Place { get; set; } = null!;

    public DateTime AddedAt { get; set; } = DateTime.UtcNow;
}
