using System;
using System.Security.Claims;
using System.Threading.Tasks;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Spotly.Core.DTOs;
using Spotly.Core.Interfaces;

namespace Spotly.Api.Controllers;

[ApiController]
[Route("api/admin")]
[Authorize(Policy = "adminOnly")]
public class AdminController : ControllerBase
{
    private readonly IAdminService _adminService;

    public AdminController(IAdminService adminService)
    {
        _adminService = adminService;
    }

    [HttpGet("stats")]
    public async Task<IActionResult> GetStats()
    {
        var stats = await _adminService.GetStatsAsync();
        return Ok(stats);
    }

    [HttpGet("users")]
    public async Task<IActionResult> GetUsers([FromQuery] string? query, [FromQuery] string? role, [FromQuery] string? cursor, [FromQuery] int limit = 20)
    {
        var result = await _adminService.GetUsersAsync(query, role, cursor, limit);
        return Ok(result);
    }

    [HttpPatch("users/{id:guid}/role")]
    public async Task<IActionResult> UpdateUserRole(Guid id, [FromBody] RoleUpdateDto request)
    {
        await _adminService.UpdateUserRoleAsync(id, request.Role);
        return NoContent();
    }

    [HttpPost("users/{id:guid}/ban")]
    public async Task<IActionResult> BanUser(Guid id, [FromBody] ModerationActionDto? request)
    {
        await _adminService.SetUserBanAsync(id, true, request?.Reason);
        return NoContent();
    }

    [HttpPost("users/{id:guid}/unban")]
    public async Task<IActionResult> UnbanUser(Guid id)
    {
        await _adminService.SetUserBanAsync(id, false, null);
        return NoContent();
    }

    [HttpGet("places")]
    public async Task<IActionResult> GetPlaces([FromQuery] string? query, [FromQuery] bool reportedOnly = false, [FromQuery] string? cursor = null, [FromQuery] int limit = 20)
    {
        var result = await _adminService.GetPlacesAsync(query, reportedOnly, cursor, limit);
        return Ok(result);
    }

    [HttpDelete("places/{id:guid}")]
    public async Task<IActionResult> DeletePlace(Guid id)
    {
        await _adminService.DeletePlaceAsync(id);
        return NoContent();
    }

    [HttpGet("reviews")]
    public async Task<IActionResult> GetReviews([FromQuery] bool reportedOnly = false, [FromQuery] string? cursor = null, [FromQuery] int limit = 20)
    {
        var result = await _adminService.GetReviewsAsync(reportedOnly, cursor, limit);
        return Ok(result);
    }

    [HttpDelete("reviews/{id:guid}")]
    public async Task<IActionResult> DeleteReview(Guid id)
    {
        await _adminService.DeleteReviewAsync(id);
        return NoContent();
    }

    [HttpGet("moments")]
    public async Task<IActionResult> GetMoments([FromQuery] string? cursor, [FromQuery] int limit = 20)
    {
        var result = await _adminService.GetMomentsAsync(cursor, limit);
        return Ok(result);
    }

    [HttpDelete("moments/{id:guid}")]
    public async Task<IActionResult> DeleteMoment(Guid id)
    {
        await _adminService.DeleteMomentAsync(id);
        return NoContent();
    }

    [HttpGet("reports")]
    public async Task<IActionResult> GetReports([FromQuery] string? status, [FromQuery] string? cursor, [FromQuery] int limit = 20)
    {
        var reports = await _adminService.GetReportsAsync(status, cursor, limit);
        return Ok(reports);
    }

    [HttpPost("reports/{id:guid}/resolve")]
    public async Task<IActionResult> ResolveReport(Guid id, [FromBody] ResolveReportRequestDto? request)
    {
        var adminId = GetUserId();
        await _adminService.ResolveReportAsync(id, adminId, request?.Dismiss ?? false);
        return NoContent();
    }

    private Guid GetUserId()
    {
        var userIdString = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
        return Guid.TryParse(userIdString, out var userId) ? userId : Guid.Empty;
    }
}