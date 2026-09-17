using System.Threading.Tasks;
using Spotly.Core.DTOs;
using Spotly.Core.Interfaces;

namespace Spotly.Infrastructure.Services;

public class MapService : IMapService
{
    private readonly IPlaceRepository _placeRepository;

    public MapService(IPlaceRepository placeRepository)
    {
        _placeRepository = placeRepository;
    }

    public async Task<MapPlacesResponseDto> GetPlacesInViewportAsync(double swLat, double swLng, double neLat, double neLng, string? category, Guid? userId = null, bool visitedOnly = false)
    {
        var visitedBy = visitedOnly ? userId : null;
        var pins = await _placeRepository.GetMapPinsAsync(swLat, swLng, neLat, neLng, category, visitedBy, userId);
        return new MapPlacesResponseDto { Places = pins };
    }
}
