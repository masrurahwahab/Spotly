using System;
using System.Threading.Tasks;
using Spotly.Core.DTOs;
using Spotly.Core.Entities;
using Spotly.Core.Exceptions;
using Spotly.Core.Interfaces;

namespace Spotly.Core.Services;

public class AdminService : IAdminService
{
    private readonly IAdminRepository _adminRepo;
    private readonly IUserRepository _userRepo;

    public AdminService(IAdminRepository adminRepo, IUserRepository userRepo)
    {
        _adminRepo = adminRepo;
        _userRepo = userRepo;
    }

    public Task<AdminStatsDto> GetStatsAsync() => _adminRepo.GetStatsAsync();

    public Task<PagedAdminResult<AdminUserDto>> GetUsersAsync(string? query, string? role, string? cursor, int limit) =>
        _adminRepo.GetUsersAsync(query, role, cursor, limit);

    public async Task UpdateUserRoleAsync(Guid userId, string role)
    {
        var user = await _userRepo.GetByIdAsync(userId);
        if (user == null) throw new NotFoundException("User not found");

        var normalized = role?.Trim().ToLowerInvariant();
        if (normalized is not ("user" or "mod" or "admin"))
        {
            throw new BadRequestException("Invalid role. Allowed roles: user, mod, admin.");
        }

        user.Role = normalized;
        await _userRepo.SaveChangesAsync();
    }

    public async Task SetUserBanAsync(Guid userId, bool isBanned, string? reason)
    {
        var user = await _userRepo.GetByIdAsync(userId);
        if (user == null) throw new NotFoundException("User not found");

        user.IsBanned = isBanned;
        user.BannedAt = isBanned ? DateTime.UtcNow : null;
        user.BanReason = isBanned ? reason : null;
        await _userRepo.SaveChangesAsync();
    }

    public async Task DeletePlaceAsync(Guid placeId)
    {
        var place = await _adminRepo.FindPlaceAsync(placeId);
        if (place == null) throw new NotFoundException("Place not found");
        await _adminRepo.DeletePlaceAsync(place);
    }

    public async Task DeleteReviewAsync(Guid reviewId)
    {
        var review = await _adminRepo.FindReviewAsync(reviewId);
        if (review == null) throw new NotFoundException("Review not found");
        await _adminRepo.DeleteReviewAsync(review);
    }

    public async Task DeleteMomentAsync(Guid momentId)
    {
        var moment = await _adminRepo.FindMomentAsync(momentId);
        if (moment == null) throw new NotFoundException("Moment not found");
        await _adminRepo.DeleteMomentAsync(moment);
    }

    public Task<PagedAdminResult<AdminPlaceDto>> GetPlacesAsync(string? query, bool reportedOnly, string? cursor, int limit) =>
        _adminRepo.GetPlacesAsync(query, reportedOnly, cursor, limit);

    public Task<PagedAdminResult<AdminReviewDto>> GetReviewsAsync(bool reportedOnly, string? cursor, int limit) =>
        _adminRepo.GetReviewsAsync(reportedOnly, cursor, limit);

    public Task<PagedAdminResult<AdminMomentDto>> GetMomentsAsync(string? cursor, int limit) =>
        _adminRepo.GetMomentsAsync(cursor, limit);

    public Task<List<ReportDto>> GetReportsAsync(string? status, string? cursor, int limit) =>
        _adminRepo.GetReportsAsync(status, cursor, limit);

    public async Task<Guid> CreateReportAsync(Guid reporterId, string targetType, Guid targetId, string? reason, string? notes)
    {
        var normalizedType = targetType?.Trim().ToLowerInvariant();
        if (normalizedType is not ("place" or "review" or "moment" or "user"))
        {
            throw new BadRequestException("Invalid report target type.");
        }

        var report = new Report
        {
            ReporterId = reporterId,
            TargetType = normalizedType!,
            TargetId = targetId,
            Reason = reason,
            Notes = notes
        };

        await _adminRepo.AddReportAsync(report);
        return report.Id;
    }

    public async Task ResolveReportAsync(Guid reportId, Guid adminId, bool dismiss)
    {
        var report = await _adminRepo.GetReportByIdAsync(reportId);
        if (report == null) throw new NotFoundException("Report not found");

        report.Status = dismiss ? "dismissed" : "resolved";
        report.ResolvedAt = DateTime.UtcNow;
        report.ResolvedBy = adminId;
        await _adminRepo.UpdateReportAsync(report);
    }
}