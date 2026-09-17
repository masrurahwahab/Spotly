using System;
using System.Collections.Generic;
using System.Threading.Tasks;
using Spotly.Core.DTOs;

namespace Spotly.Core.Interfaces;

public interface IAdminService
{
    Task<AdminStatsDto> GetStatsAsync();
    Task<PagedAdminResult<AdminUserDto>> GetUsersAsync(string? query, string? role, string? cursor, int limit);
    Task UpdateUserRoleAsync(Guid userId, string role);
    Task SetUserBanAsync(Guid userId, bool isBanned, string? reason);
    Task DeletePlaceAsync(Guid placeId);
    Task DeleteReviewAsync(Guid reviewId);
    Task DeleteMomentAsync(Guid momentId);
    Task<PagedAdminResult<AdminPlaceDto>> GetPlacesAsync(string? query, bool reportedOnly, string? cursor, int limit);
    Task<PagedAdminResult<AdminReviewDto>> GetReviewsAsync(bool reportedOnly, string? cursor, int limit);
    Task<PagedAdminResult<AdminMomentDto>> GetMomentsAsync(string? cursor, int limit);
    Task<List<ReportDto>> GetReportsAsync(string? status, string? cursor, int limit);
    Task<Guid> CreateReportAsync(Guid reporterId, string targetType, Guid targetId, string? reason, string? notes);
    Task ResolveReportAsync(Guid reportId, Guid adminId, bool dismiss);
}

public interface IAdminRepository
{
    Task<AdminStatsDto> GetStatsAsync();
    Task<PagedAdminResult<AdminUserDto>> GetUsersAsync(string? query, string? role, string? cursor, int limit);
    Task<Spotly.Core.Entities.User?> GetUserByIdAsync(Guid userId);
    Task UpdateUserAsync(Spotly.Core.Entities.User user);
    Task<PagedAdminResult<AdminPlaceDto>> GetPlacesAsync(string? query, bool reportedOnly, string? cursor, int limit);
    Task<Spotly.Core.Entities.Place?> FindPlaceAsync(Guid placeId);
    Task DeletePlaceAsync(Spotly.Core.Entities.Place place);
    Task<PagedAdminResult<AdminReviewDto>> GetReviewsAsync(bool reportedOnly, string? cursor, int limit);
    Task<Spotly.Core.Entities.Review?> FindReviewAsync(Guid reviewId);
    Task DeleteReviewAsync(Spotly.Core.Entities.Review review);
    Task<PagedAdminResult<AdminMomentDto>> GetMomentsAsync(string? cursor, int limit);
    Task<Spotly.Core.Entities.Moment?> FindMomentAsync(Guid momentId);
    Task DeleteMomentAsync(Spotly.Core.Entities.Moment moment);
    Task<List<ReportDto>> GetReportsAsync(string? status, string? cursor, int limit);
    Task<Spotly.Core.Entities.Report?> GetReportByIdAsync(Guid reportId);
    Task AddReportAsync(Spotly.Core.Entities.Report report);
    Task UpdateReportAsync(Spotly.Core.Entities.Report report);
}