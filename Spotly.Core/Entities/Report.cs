using System;

namespace Spotly.Core.Entities;

public class Report
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid ReporterId { get; set; }
    public User Reporter { get; set; } = null!;

    public string TargetType { get; set; } = string.Empty; 
    public Guid TargetId { get; set; }

    public string? Reason { get; set; }
    public string? Notes { get; set; }

    public string Status { get; set; } = "open"; 
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    public DateTime? ResolvedAt { get; set; }
    public Guid? ResolvedBy { get; set; }
}