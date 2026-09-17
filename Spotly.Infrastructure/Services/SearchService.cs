using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Spotly.Core.DTOs;
using Spotly.Core.Interfaces;

namespace Spotly.Infrastructure.Services;

public class SearchService : ISearchService
{
    private readonly IPlaceRepository _placeRepository;

    public SearchService(IPlaceRepository placeRepository)
    {
        _placeRepository = placeRepository;
    }

    public async Task<SearchResponseDto> SearchAsync(string? q, double? lat, double? lng, double? radiusKm, string? category, string? tagsCsv, string? cursor, int limit)
    {
        List<string>? tags = null;
        if (!string.IsNullOrEmpty(tagsCsv))
        {
            tags = tagsCsv.Split(',').Select(t => t.Trim()).Where(t => !string.IsNullOrEmpty(t)).ToList();
        }

        if (limit <= 0) limit = 20;
        if (limit > 100) limit = 100;
        
        if (radiusKm.HasValue && radiusKm.Value > 100)
            radiusKm = 100;

        return await _placeRepository.SearchPlacesAsync(q, lat, lng, radiusKm, category, tags, cursor, limit);
    }
}
