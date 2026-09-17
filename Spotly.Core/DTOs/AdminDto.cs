using System;

namespace Spotly.Core.DTOs;

public class AdminStatsDto
{
    public int TotalUsers { get; set; }
    public int PlacesCreated { get; set; }
    public int TotalPlaces { get; set; }
    public int TotalReviews { get; set; }
    public int TotalMoments { get; set; }
    public int TotalReports { get; set; }
    public int ReportedPlaces { get; set; }
    public int ReportedReviews { get; set; }
    public int ActiveUsersLast30Days { get; set; }
    public long TotalMediaAssets { get; set; }
    public long TotalObjectBytes { get; set; }
    public DateTime? LatestSignupAt { get; set; }
}

public class AdminUserDto
{
    public Guid UserId { get; set; }
    public string Email { get; set; } = string.Empty;
    public string DisplayName { get; set; } = string.Empty;
    public string? AvatarUrl { get; set; }
    public string Role { get; set; } = "user";
    public DateTime CreatedAt { get; set; }
    public int ReviewCount { get; set; }
    public int MomentCount { get; set; }
    public int FollowerCount { get; set; }
    public int FollowingCount { get; set; }
    public bool IsBanned { get; set; }
}

public class AdminPlaceDto
{
    public Guid PlaceId { get; set; }
    public string Name { get; set; } = string.Empty;
    public string Category { get; set; } = string.Empty;
    public string? Area { get; set; }
    public string? Address { get; set; }
    public decimal AvgRating { get; set; }
    public int ReviewCount { get; set; }
    public DateTime CreatedAt { get; set; }
    public Guid CreatedBy { get; set; }
    public string CreatorName { get; set; } = string.Empty;
    public int ReportCount { get; set; }
    public bool IsReported { get; set; }
}

public class AdminReviewDto
{
    public Guid ReviewId { get; set; }
    public int Rating { get; set; }
    public string? Comment { get; set; }
    public DateTime CreatedAt { get; set; }
    public Guid PlaceId { get; set; }
    public string PlaceName { get; set; } = string.Empty;
    public Guid UserId { get; set; }
    public string UserName { get; set; } = string.Empty;
    public int ReportCount { get; set; }
    public bool IsReported { get; set; }
}

public class AdminMomentDto
{
    public Guid MomentId { get; set; }
    public string? Caption { get; set; }
    public DateTime CreatedAt { get; set; }
    public Guid PlaceId { get; set; }
    public string PlaceName { get; set; } = string.Empty;
    public Guid UserId { get; set; }
    public string UserName { get; set; } = string.Empty;
    public string? ImageUrl { get; set; }
}

public class PagedAdminResult<T>
{
    public List<T> Items { get; set; } = new();
    public string? NextCursor { get; set; }
    public int TotalCount { get; set; }
}

public class ReportDto
{
    public Guid Id { get; set; }
    public Guid ReporterId { get; set; }
    public string ReporterName { get; set; } = string.Empty;
    public string? Reason { get; set; }
    public string? Notes { get; set; }
    public string TargetType { get; set; } = string.Empty;
    public Guid TargetId { get; set; }
    public string Status { get; set; } = "open";
    public DateTime CreatedAt { get; set; }
}

public class ModerationActionDto
{
    public string? Reason { get; set; }
    public bool BanUser { get; set; }
}

public class RoleUpdateDto
{
    public string Role { get; set; } = string.Empty;
}

public class ResolveReportRequestDto
{
    public bool Dismiss { get; set; }
    public string? Reason { get; set; }
}

public class CreateReportRequestDto
{
    public string TargetType { get; set; } = string.Empty;
    public Guid TargetId { get; set; }
    public string? Reason { get; set; }
    public string? Notes { get; set; }
}
