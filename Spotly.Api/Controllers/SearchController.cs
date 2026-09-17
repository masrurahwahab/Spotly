using System.Text.Json;
using System.Threading.Tasks;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Caching.Distributed;
using Spotly.Core.Interfaces;

namespace Spotly.Api.Controllers;

[ApiController]
[Route("api/[controller]")]
public class SearchController : ControllerBase
{
    private readonly ISearchService _searchService;
    private readonly IDistributedCache _cache;

    public SearchController(ISearchService searchService, IDistributedCache cache)
    {
        _searchService = searchService;
        _cache = cache;
    }

    [HttpGet]
    public async Task<IActionResult> GetSearch([FromQuery] string? q, [FromQuery] double? lat, [FromQuery] double? lng, [FromQuery] double? radiusKm, [FromQuery] string? category, [FromQuery] string? tags, [FromQuery] string? cursor, [FromQuery] int limit = 20)
    {
        if (radiusKm.HasValue && radiusKm.Value > 100)
        {
            return UnprocessableEntity(new { message = "Radius cannot exceed 100km." });
        }
        
        if (radiusKm.HasValue && (!lat.HasValue || !lng.HasValue))
        {
            return BadRequest(new { message = "Lat and lng are required when radiusKm is provided." });
        }

        
        var cacheKey = $"search:{q}:{lat}:{lng}:{radiusKm}:{category}:{tags}:{limit}".ToLowerInvariant();
        if (string.IsNullOrEmpty(cursor))
        {
            try
            {
                var cached = await _cache.GetStringAsync(cacheKey);
                if (cached != null)
                {
                    var cachedResult = JsonSerializer.Deserialize<object>(cached);
                    return Ok(cachedResult);
                }
            }
            catch
            {
                
            }
        }

        var result = await _searchService.SearchAsync(q, lat, lng, radiusKm, category, tags, cursor, limit);

        if (string.IsNullOrEmpty(cursor))
        {
            try
            {
                var json = JsonSerializer.Serialize(result);
                await _cache.SetStringAsync(cacheKey, json, new DistributedCacheEntryOptions
                {
                    AbsoluteExpirationRelativeToNow = System.TimeSpan.FromMinutes(5)
                });
            }
            catch
            {
                
            }
        }

        return Ok(result);
    }
}