using System;

namespace Spotly.Core.Entities;

public class PlaceHighlight
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid PlaceId { get; set; }
    public Place Place { get; set; } = null!;
    public string Icon { get; set; } = string.Empty; 
    public string Label { get; set; } = string.Empty;
    public int Order { get; set; }
}
