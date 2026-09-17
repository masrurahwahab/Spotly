using System;
using System.Collections.Generic;
using System.Threading.Tasks;
using NetTopologySuite.Geometries;
using Spotly.Core.Entities;
using Spotly.Core.DTOs;
using Spotly.Core.DTOs.Places;

namespace Spotly.Core.Interfaces;

public interface IPlaceRepository
{
    Task<Place?> GetByIdAsync(Guid id);
    Task<Place?> GetByIdDetailedAsync(Guid id, Guid? requesterId = null);
    Task<Place?> FindDuplicateAsync(string name, Point location, double distanceMeters, double similarityThreshold);
    Task AddAsync(Place place);
    Task UpdateAsync(Place place);
    Task SaveChangesAsync();
    Task RecalculateRatingAsync(Guid placeId);
    
    Task<SearchResponseDto> SearchPlacesAsync(string? query, double? lat, double? lng, double? radiusKm, string? category, List<string>? tags, string? cursor, int limit);
    Task<List<MapPinDto>> GetMapPinsAsync(double swLat, double swLng, double neLat, double neLng, string? category, Guid? visitedByUserId = null, Guid? requesterId = null);
    Task<List<TrendingSpotDto>> GetTrendingPlacesAsync(Guid? requesterId, int limit);
    Task<List<VibeDto>> GetPopularVibesAsync(int limit);
}
