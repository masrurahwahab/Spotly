using System.Threading.Tasks;
using Spotly.Core.DTOs;

namespace Spotly.Core.Interfaces;

public interface IMapService
{
    Task<MapPlacesResponseDto> GetPlacesInViewportAsync(double swLat, double swLng, double neLat, double neLng, string? category, Guid? userId = null, bool visitedOnly = false);
}
