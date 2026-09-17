using System;

namespace Spotly.Core.Entities;

public class ReviewMedia
{
    public Guid ReviewId { get; set; }
    public Review Review { get; set; } = null!;
    public Guid MediaAssetId { get; set; }
    public MediaAsset MediaAsset { get; set; } = null!;
    public int Order { get; set; }
}
