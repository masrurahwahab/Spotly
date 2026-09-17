using System.Threading.Tasks;
using Microsoft.AspNetCore.Mvc;
using Spotly.Core.Interfaces;

namespace Spotly.Api.Controllers;

[ApiController]
[Route("api/places/map")]
public class MapController : ControllerBase
{
    private readonly IMapService _mapService;

    public MapController(IMapService mapService)
    {
        _mapService = mapService;
    }

    [HttpGet]
    public async Task<IActionResult> GetMapPins(
        [FromQuery] double swLat, 
        [FromQuery] double swLng, 
        [FromQuery] double neLat, 
        [FromQuery] double neLng, 
        [FromQuery] string? category,
        [FromQuery] bool visitedOnly = false)
    {
        var userId = TryGetUserId();
        var result = await _mapService.GetPlacesInViewportAsync(swLat, swLng, neLat, neLng, category, userId, visitedOnly);
        return Ok(result);
    }

    private Guid? TryGetUserId()
    {
        var userIdString = User.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)?.Value;
        if (Guid.TryParse(userIdString, out var userId)) return userId;
        return null;
    }
}
