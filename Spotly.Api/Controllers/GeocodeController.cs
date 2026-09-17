using System.Threading.Tasks;
using Microsoft.AspNetCore.Mvc;
using Spotly.Core.Interfaces;

namespace Spotly.Api.Controllers;

[ApiController]
[Route("api/geocode")]
public class GeocodeController : ControllerBase
{
    private readonly IGeocodingService _geocodingService;

    public GeocodeController(IGeocodingService geocodingService)
    {
        _geocodingService = geocodingService;
    }

    [HttpGet]
    public async Task<IActionResult> Geocode([FromQuery] string? address)
    {
        if (string.IsNullOrWhiteSpace(address))
        {
            return BadRequest(new { message = "Address is required." });
        }

        var result = await _geocodingService.GeocodeAddressAsync(address);
        if (result == null)
        {
            return NotFound(new { message = "Address not found." });
        }

        return Ok(result);
    }

    [HttpGet("reverse")]
    public async Task<IActionResult> ReverseGeocode([FromQuery] double lat, [FromQuery] double lng)
    {
        if (lat < -90 || lat > 90 || lng < -180 || lng > 180)
        {
            return BadRequest(new { message = "Invalid coordinates." });
        }

        var result = await _geocodingService.ReverseGeocodeAsync(lat, lng);
        if (result == null)
        {
            return NotFound(new { message = "Location not found." });
        }

        return Ok(result);
    }
}
