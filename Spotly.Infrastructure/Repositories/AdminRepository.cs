using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;
using Spotly.Core.DTOs;
using Spotly.Core.Entities;
using Spotly.Core.Helpers;
using Spotly.Core.Interfaces;
using Spotly.Core.Settings;
using Spotly.Infrastructure.Data;

namespace Spotly.Infrastructure.Repositories;

public class AdminRepository : IAdminRepository
{
    private readonly AppDbContext _context;
    private readonly string _cdnBaseUrl;

    public AdminRepository(AppDbContext context, IOptions<ObjectStorageSettings> settings)
    {
        _context = context;
        _cdnBaseUrl = settings.Value.PublicCdnBaseUrl;
    }

    public async Task<AdminStatsDto> GetStatsAsync()
    {
        var now = DateTime.UtcNow;
        var last30Days = now.AddDays(-30);

        var totalUsers = await _context.Users.CountAsync();
        var totalPlaces = await _context.Places.CountAsync();
        var placesCreated = await _context.Places.CountAsync(p => p.CreatedAt >= last30Days);
        var totalReviews = await _context.Reviews.CountAsync();
        var totalMoments = await _context.Moments.CountAsync();
        var totalReports = await _context.Reports.CountAsync();
        var activeUsersLast30Days = await _context.Users.CountAsync(u => u.CreatedAt >= last30Days);
        var totalMediaAssets = await _context.MediaAssets.LongCountAsync();
        var totalObjectBytes = await _context.MediaAssets.SumAsync(m => (long?)m.Bytes) ?? 0;

        var reportedPlaces = await _context.Reports
            .Where(r => r.TargetType == "place" && r.Status == "open")
            .Select(r => r.TargetId)
            .Distinct()
            .CountAsync();
        var reportedReviews = await _context.Reports
            .Where(r => r.TargetType == "review" && r.Status == "open")
            .Select(r => r.TargetId)
            .Distinct()
            .CountAsync();

        return new AdminStatsDto
        {
            TotalUsers = totalUsers,
            TotalPlaces = totalPlaces,
            PlacesCreated = placesCreated,
            TotalReviews = totalReviews,
            TotalMoments = totalMoments,
            TotalReports = totalReports,
            ReportedPlaces = reportedPlaces,
            ReportedReviews = reportedReviews,
            ActiveUsersLast30Days = activeUsersLast30Days,
            TotalMediaAssets = totalMediaAssets,
            TotalObjectBytes = totalObjectBytes,
            LatestSignupAt = await _context.Users.MaxAsync(u => (DateTime?)u.CreatedAt)
        };
    }

    public async Task<PagedAdminResult<AdminUserDto>> GetUsersAsync(string? query, string? role, string? cursor, int limit)
    {
        if (limit <= 0) limit = 20;
        if (limit > 100) limit = 100;

        var queryable = _context.Users.AsQueryable();

        if (!string.IsNullOrWhiteSpace(query))
        {
            var search = query.Trim();
            queryable = queryable.Where(u =>
                u.DisplayName.ToLower().Contains(search.ToLower()) ||
                u.Email.ToLower().Contains(search.ToLower()));
        }

        if (!string.IsNullOrWhiteSpace(role))
        {
            queryable = queryable.Where(u => u.Role == role.Trim().ToLowerInvariant());
        }

        if (!string.IsNullOrEmpty(cursor) && DateTime.TryParse(cursor, out var parsedCursor))
        {
            queryable = queryable.Where(u => u.CreatedAt < parsedCursor);
        }

        var totalCount = await queryable.CountAsync();

        var users = await queryable
            .OrderByDescending(u => u.CreatedAt)
            .Take(limit)
            .ToListAsync();

        var userIds = users.Select(u => u.Id).ToList();

        var reviewCounts = await _context.Reviews
            .Where(r => userIds.Contains(r.UserId))
            .GroupBy(r => r.UserId)
            .Select(g => new { UserId = g.Key, Count = g.Count() })
            .ToDictionaryAsync(x => x.UserId, x => x.Count);

        var momentCounts = await _context.Moments
            .Where(m => userIds.Contains(m.UserId))
            .GroupBy(m => m.UserId)
            .Select(g => new { UserId = g.Key, Count = g.Count() })
            .ToDictionaryAsync(x => x.UserId, x => x.Count);

        var followerCounts = await _context.Follows
            .Where(f => userIds.Contains(f.FolloweeId))
            .GroupBy(f => f.FolloweeId)
            .Select(g => new { UserId = g.Key, Count = g.Count() })
            .ToDictionaryAsync(x => x.UserId, x => x.Count);

        var followingCounts = await _context.Follows
            .Where(f => userIds.Contains(f.FollowerId))
            .GroupBy(f => f.FollowerId)
            .Select(g => new { UserId = g.Key, Count = g.Count() })
            .ToDictionaryAsync(x => x.UserId, x => x.Count);

        var dtos = users.Select(u => new AdminUserDto
        {
            UserId = u.Id,
            Email = u.Email,
            DisplayName = u.DisplayName,
            AvatarUrl = u.AvatarUrl,
            Role = u.Role,
            CreatedAt = u.CreatedAt,
            ReviewCount = reviewCounts.GetValueOrDefault(u.Id),
            MomentCount = momentCounts.GetValueOrDefault(u.Id),
            FollowerCount = followerCounts.GetValueOrDefault(u.Id),
            FollowingCount = followingCounts.GetValueOrDefault(u.Id),
            IsBanned = u.IsBanned
        }).ToList();

        string? nextCursor = dtos.Count == limit ? dtos.Last().CreatedAt.ToString("O") : null;

        return new PagedAdminResult<AdminUserDto>
        {
            Items = dtos,
            NextCursor = nextCursor,
            TotalCount = totalCount
        };
    }

    public Task<User?> GetUserByIdAsync(Guid userId) =>
        _context.Users.FirstOrDefaultAsync(u => u.Id == userId);

    public async Task UpdateUserAsync(User user)
    {
        _context.Users.Update(user);
        await _context.SaveChangesAsync();
    }

    public async Task<PagedAdminResult<AdminPlaceDto>> GetPlacesAsync(string? query, bool reportedOnly, string? cursor, int limit)
    {
        if (limit <= 0) limit = 20;
        if (limit > 100) limit = 100;

        IQueryable<Report> openReports = _context.Reports.Where(r => r.Status == "open");
        var reportedPlaceIds = openReports.Where(r => r.TargetType == "place").Select(r => r.TargetId);

        var queryable = _context.Places.AsQueryable();

        if (!string.IsNullOrWhiteSpace(query))
        {
            var search = query.Trim();
            queryable = queryable.Where(p =>
                p.Name.ToLower().Contains(search.ToLower()) ||
                (p.Address != null && p.Address.ToLower().Contains(search.ToLower())) ||
                (p.Area != null && p.Area.ToLower().Contains(search.ToLower())));
        }

        if (reportedOnly)
        {
            queryable = queryable.Where(p => reportedPlaceIds.Contains(p.Id));
        }

        if (!string.IsNullOrEmpty(cursor) && DateTime.TryParse(cursor, out var parsedCursor))
        {
            queryable = queryable.Where(p => p.CreatedAt < parsedCursor);
        }

        var totalCount = await queryable.CountAsync();

        var placeReportCounts = await _context.Reports
            .Where(r => r.TargetType == "place" && r.Status == "open")
            .GroupBy(r => r.TargetId)
            .Select(g => new { TargetId = g.Key, Count = g.Count() })
            .ToDictionaryAsync(x => x.TargetId, x => x.Count);

        var places = await queryable
            .Include(p => p.Creator)
            .OrderByDescending(p => p.CreatedAt)
            .Take(limit)
            .ToListAsync();

        var dtos = places.Select(p => new AdminPlaceDto
        {
            PlaceId = p.Id,
            Name = p.Name,
            Category = p.Category,
            Area = p.Area,
            Address = p.Address,
            AvgRating = p.AvgRating,
            ReviewCount = p.ReviewCount,
            CreatedAt = p.CreatedAt,
            CreatedBy = p.CreatedBy,
            CreatorName = p.Creator.DisplayName,
            ReportCount = placeReportCounts.GetValueOrDefault(p.Id),
            IsReported = placeReportCounts.ContainsKey(p.Id)
        }).ToList();

        string? nextCursor = dtos.Count == limit ? dtos.Last().CreatedAt.ToString("O") : null;

        return new PagedAdminResult<AdminPlaceDto>
        {
            Items = dtos,
            NextCursor = nextCursor,
            TotalCount = totalCount
        };
    }

    public Task<Place?> FindPlaceAsync(Guid placeId) =>
        _context.Places.FirstOrDefaultAsync(p => p.Id == placeId);

    public async Task DeletePlaceAsync(Place place)
    {
        _context.Places.Remove(place);
        await _context.SaveChangesAsync();
    }

    public async Task<PagedAdminResult<AdminReviewDto>> GetReviewsAsync(bool reportedOnly, string? cursor, int limit)
    {
        if (limit <= 0) limit = 20;
        if (limit > 100) limit = 100;

        var reportedReviewIds = _context.Reports
            .Where(r => r.TargetType == "review" && r.Status == "open")
            .Select(r => r.TargetId);

        var queryable = _context.Reviews
            .Include(r => r.User)
            .Include(r => r.Place)
            .AsQueryable();

        if (reportedOnly)
        {
            queryable = queryable.Where(r => reportedReviewIds.Contains(r.Id));
        }

        if (!string.IsNullOrEmpty(cursor) && DateTime.TryParse(cursor, out var parsedCursor))
        {
            queryable = queryable.Where(r => r.CreatedAt < parsedCursor);
        }

        var totalCount = await queryable.CountAsync();

        var reviewReportCounts = await _context.Reports
            .Where(r => r.TargetType == "review" && r.Status == "open")
            .GroupBy(r => r.TargetId)
            .Select(g => new { TargetId = g.Key, Count = g.Count() })
            .ToDictionaryAsync(x => x.TargetId, x => x.Count);

        var reviews = await queryable
            .OrderByDescending(r => r.CreatedAt)
            .Take(limit)
            .ToListAsync();

        var dtos = reviews.Select(r => new AdminReviewDto
        {
            ReviewId = r.Id,
            Rating = r.Rating,
            Comment = r.Comment,
            CreatedAt = r.CreatedAt,
            PlaceId = r.PlaceId,
            PlaceName = r.Place.Name,
            UserId = r.UserId,
            UserName = r.User.DisplayName,
            ReportCount = reviewReportCounts.GetValueOrDefault(r.Id),
            IsReported = reviewReportCounts.ContainsKey(r.Id)
        }).ToList();

        string? nextCursor = dtos.Count == limit ? dtos.Last().CreatedAt.ToString("O") : null;

        return new PagedAdminResult<AdminReviewDto>
        {
            Items = dtos,
            NextCursor = nextCursor,
            TotalCount = totalCount
        };
    }

    public Task<Review?> FindReviewAsync(Guid reviewId) =>
        _context.Reviews.FirstOrDefaultAsync(r => r.Id == reviewId);

    public async Task DeleteReviewAsync(Review review)
    {
        _context.Reviews.Remove(review);
        await _context.SaveChangesAsync();
        await RecalculatePlaceRatingAsync(review.PlaceId);
    }

    private async Task RecalculatePlaceRatingAsync(Guid placeId)
    {
        var place = await _context.Places.FirstOrDefaultAsync(p => p.Id == placeId);
        if (place == null) return;

        var stats = await _context.Reviews
            .Where(r => r.PlaceId == placeId)
            .GroupBy(r => r.PlaceId)
            .Select(g => new { Avg = g.Average(r => (decimal)r.Rating), Count = g.Count() })
            .FirstOrDefaultAsync();

        place.AvgRating = stats?.Avg ?? 0;
        place.ReviewCount = stats?.Count ?? 0;
        await _context.SaveChangesAsync();
    }

    public async Task<PagedAdminResult<AdminMomentDto>> GetMomentsAsync(string? cursor, int limit)
    {
        if (limit <= 0) limit = 20;
        if (limit > 100) limit = 100;

        var queryable = _context.Moments
            .Include(m => m.User)
            .Include(m => m.Place)
            .Include(m => m.MediaAsset)
            .AsQueryable();

        if (!string.IsNullOrEmpty(cursor) && DateTime.TryParse(cursor, out var parsedCursor))
        {
            queryable = queryable.Where(m => m.CreatedAt < parsedCursor);
        }

        var totalCount = await queryable.CountAsync();

        var moments = await queryable
            .OrderByDescending(m => m.CreatedAt)
            .Take(limit)
            .ToListAsync();

        var dtos = moments.Select(m => new AdminMomentDto
        {
            MomentId = m.Id,
            Caption = m.Caption,
            CreatedAt = m.CreatedAt,
            PlaceId = m.PlaceId,
            PlaceName = m.Place.Name,
            UserId = m.UserId,
            UserName = m.User.DisplayName,
            ImageUrl = m.MediaAsset != null ? MediaUrl.Resolve(_cdnBaseUrl, m.MediaAsset.FileKey) : null
        }).ToList();

        string? nextCursor = dtos.Count == limit ? dtos.Last().CreatedAt.ToString("O") : null;

        return new PagedAdminResult<AdminMomentDto>
        {
            Items = dtos,
            NextCursor = nextCursor,
            TotalCount = totalCount
        };
    }

    public Task<Moment?> FindMomentAsync(Guid momentId) =>
        _context.Moments.FirstOrDefaultAsync(m => m.Id == momentId);

    public async Task DeleteMomentAsync(Moment moment)
    {
        _context.Moments.Remove(moment);
        await _context.SaveChangesAsync();
    }

    public async Task<List<ReportDto>> GetReportsAsync(string? status, string? cursor, int limit)
    {
        if (limit <= 0) limit = 20;
        if (limit > 100) limit = 100;

        var queryable = _context.Reports
            .Include(r => r.Reporter)
            .AsQueryable();

        if (!string.IsNullOrWhiteSpace(status))
        {
            queryable = queryable.Where(r => r.Status == status.Trim().ToLowerInvariant());
        }
        else
        {
            queryable = queryable.Where(r => r.Status == "open");
        }

        if (!string.IsNullOrEmpty(cursor) && DateTime.TryParse(cursor, out var parsedCursor))
        {
            queryable = queryable.Where(r => r.CreatedAt < parsedCursor);
        }

        return await queryable
            .OrderByDescending(r => r.CreatedAt)
            .Take(limit)
            .Select(r => new ReportDto
            {
                Id = r.Id,
                ReporterId = r.ReporterId,
                ReporterName = r.Reporter.DisplayName,
                Reason = r.Reason,
                Notes = r.Notes,
                TargetType = r.TargetType,
                TargetId = r.TargetId,
                Status = r.Status,
                CreatedAt = r.CreatedAt
            })
            .ToListAsync();
    }

    public Task<Report?> GetReportByIdAsync(Guid reportId) =>
        _context.Reports.FirstOrDefaultAsync(r => r.Id == reportId);

    public async Task AddReportAsync(Report report)
    {
        _context.Reports.Add(report);
        await _context.SaveChangesAsync();
    }

    public async Task UpdateReportAsync(Report report)
    {
        _context.Reports.Update(report);
        await _context.SaveChangesAsync();
    }
}