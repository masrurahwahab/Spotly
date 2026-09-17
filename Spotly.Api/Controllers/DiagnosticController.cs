using System;
using System.Linq;
using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Spotly.Infrastructure.Data;

namespace Spotly.Api.Controllers;

[ApiController]
[Route("api/diagnostic")]
public class DiagnosticController : ControllerBase
{
    private readonly AppDbContext _db;

    public DiagnosticController(AppDbContext db)
    {
        _db = db;
    }

    
    
    
    
    [HttpGet("claims")]
    [AllowAnonymous]
    public IActionResult GetClaims()
    {
        var claims = User.Claims?.Select(c => new { c.Type, c.Value }).ToList() ?? new();
        return Ok(new
        {
            IsAuthenticated = User.Identity?.IsAuthenticated ?? false,
            Claims = claims,
            RoleClaim = User.FindFirst("role")?.Value,
            RoleClaimByType = User.FindFirst(ClaimTypes.Role)?.Value,
            UserIdClaim = User.FindFirst(ClaimTypes.NameIdentifier)?.Value,
            EmailClaim = User.FindFirst(ClaimTypes.Email)?.Value
        });
    }

    
    
    
    [HttpGet("users")]
    [AllowAnonymous]
    public async Task<IActionResult> ListUsers()
    {
        var users = await _db.Users
            .Select(u => new { u.Id, u.Email, u.DisplayName, u.Role, u.IsBanned })
            .ToListAsync();
        return Ok(users);
    }

    
    
    
    [HttpPost("promote")]
    [AllowAnonymous]
    public async Task<IActionResult> PromoteUser([FromQuery] string email)
    {
        if (string.IsNullOrEmpty(email))
            return BadRequest("Email is required");

        var user = await _db.Users.FirstOrDefaultAsync(u => u.Email == email);
        if (user == null)
            return NotFound($"User with email {email} not found");

        user.Role = "admin";
        await _db.SaveChangesAsync();

        return Ok(new
        {
            message = $"User {user.Email} promoted to admin",
            userId = user.Id,
            role = user.Role
        });
    }
}
