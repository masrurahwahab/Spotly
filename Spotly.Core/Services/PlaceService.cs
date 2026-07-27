using System;
using System.Threading.Tasks;
using NetTopologySuite.Geometries;
using Spotly.Core.DTOs.Places;
using Spotly.Core.Entities;
using Spotly.Core.Exceptions;
using Spotly.Core.Interfaces;

namespace Spotly.Core.Services;

public class PlaceService : IPlaceService
{
    private readonly IPlaceRepository _placeRepository;

    public PlaceService(IPlaceRepository placeRepository)
    {
        _placeRepository = placeRepository;
    }

    public async Task<PlaceResponse> CreatePlaceAsync(CreatePlaceRequest request, Guid userId)
    {
        var location = new Point(request.Lng, request.Lat) { SRID = 4326 };

        var duplicate = await _placeRepository.FindDuplicateAsync(request.Name, location, 50, 0.6);
        if (duplicate != null)
        {
            throw new ConflictException("A similar place already exists nearby.", duplicate.Id);
        }

        var place = new Place
        {
            Name = request.Name,
            Category = request.Category,
            Description = request.Description,
            Address = request.Address,
            Location = location,
            CreatedBy = userId
        };

        await _placeRepository.AddAsync(place);
        await _placeRepository.SaveChangesAsync();

        return MapToResponse(place);
    }

    public async Task<PlaceResponse> GetPlaceAsync(Guid id)
    {
        var place = await _placeRepository.GetByIdAsync(id);
        if (place == null)
        {
            throw new NotFoundException("Place not found");
        }

        return MapToResponse(place);
    }

    public async Task<PlaceResponse> UpdatePlaceAsync(Guid id, UpdatePlaceRequest request, Guid userId, string userRole)
    {
        var place = await _placeRepository.GetByIdAsync(id);
        if (place == null)
        {
            throw new NotFoundException("Place not found");
        }

        if (place.CreatedBy != userId && userRole != "admin")
        {
            throw new ForbiddenException("Only the creator or an admin can update this place");
        }

        if (request.Name != null) place.Name = request.Name;
        if (request.Category != null) place.Category = request.Category;
        if (request.Description != null) place.Description = request.Description;
        if (request.Address != null) place.Address = request.Address;
        
        if (request.Lat.HasValue && request.Lng.HasValue)
        {
            place.Location = new Point(request.Lng.Value, request.Lat.Value) { SRID = 4326 };
        }

        await _placeRepository.UpdateAsync(place);
        await _placeRepository.SaveChangesAsync();

        return MapToResponse(place);
    }

    private static PlaceResponse MapToResponse(Place place)
    {
        return new PlaceResponse
        {
            Id = place.Id,
            Name = place.Name,
            Category = place.Category,
            Description = place.Description,
            Address = place.Address,
            Lat = place.Location.Y,
            Lng = place.Location.X,
            AvgRating = place.AvgRating,
            ReviewCount = place.ReviewCount,
            CreatedBy = place.CreatedBy,
            CreatedAt = place.CreatedAt
        };
    }
}
