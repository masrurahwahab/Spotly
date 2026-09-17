using System;
using System.Security.Claims;
using System.Threading.Tasks;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Spotly.Core.DTOs.Places;
using Spotly.Core.Interfaces;

namespace Spotly.Api.Controllers;

[ApiController]
[Route("api/places")]
[Authorize]
public class PlacesController : ControllerBase
{
    private readonly IPlaceService _placeService;
    private readonly IVisitedPlaceService _visitedPlaceService;

    public PlacesController(IPlaceService placeService, IVisitedPlaceService visitedPlaceService)
    {
        _placeService = placeService;
        _visitedPlaceService = visitedPlaceService;
    }

    [HttpPost]
    public async Task<IActionResult> CreatePlace(CreatePlaceRequest request)
    {
        var userId = GetUserId();
        var response = await _placeService.CreatePlaceAsync(request, userId);
        return CreatedAtAction(nameof(GetPlace), new { id = response.Id }, response);
    }

    [HttpGet("{id:guid}")]
    [AllowAnonymous]
    public async Task<IActionResult> GetPlace(Guid id)
    {
        var requesterId = TryGetUserId();
        var response = await _placeService.GetPlaceAsync(id, requesterId);
        return Ok(response);
    }

    [HttpPut("{id:guid}")]
    public async Task<IActionResult> UpdatePlace(Guid id, UpdatePlaceRequest request)
    {
        var userId = GetUserId();
        var role = GetUserRole();
        var response = await _placeService.UpdatePlaceAsync(id, request, userId, role);
        return Ok(response);
    }

    [HttpPost("{id:guid}/visit")]
    public async Task<IActionResult> MarkVisited(Guid id)
    {
        var userId = GetUserId();
        await _visitedPlaceService.MarkVisitedAsync(userId, id);
        return Ok(new { message = "marked as visited" });
    }

    [HttpDelete("{id:guid}/visit")]
    public async Task<IActionResult> UnmarkVisited(Guid id)
    {
        var userId = GetUserId();
        await _visitedPlaceService.UnmarkVisitedAsync(userId, id);
        return Ok(new { message = "marked as visited" });
    }

    private Guid GetUserId()
    {
        var userIdString = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
        return Guid.TryParse(userIdString, out var userId) ? userId : Guid.Empty;
    }

    private Guid? TryGetUserId()
    {
        var userIdString = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
        if (Guid.TryParse(userIdString, out var userId)) return userId;
        return null;
    }

    private string GetUserRole()
    {
        return User.FindFirst("role")?.Value ?? "user";
    }
}
