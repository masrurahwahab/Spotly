using System;
using System.Security.Claims;
using System.Threading.Tasks;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Spotly.Core.DTOs;
using Spotly.Core.Interfaces;

namespace Spotly.Api.Controllers;

[ApiController]
[Route("api/reports")]
[Authorize]
public class ReportsController : ControllerBase
{
    private readonly IAdminService _adminService;

    public ReportsController(IAdminService adminService)
    {
        _adminService = adminService;
    }

    [HttpPost]
    public async Task<IActionResult> CreateReport([FromBody] CreateReportRequestDto request)
    {
        var reporterId = GetUserId();
        var reportId = await _adminService.CreateReportAsync(reporterId, request.TargetType, request.TargetId, request.Reason, request.Notes);
        return Created(string.Empty, new { reportId });
    }

    private Guid GetUserId()
    {
        var userIdString = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
        return Guid.TryParse(userIdString, out var userId) ? userId : Guid.Empty;
    }
}