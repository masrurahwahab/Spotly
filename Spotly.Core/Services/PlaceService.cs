using System;
using System.Linq;
using System.Text.Json;
using System.Threading.Tasks;
using Microsoft.Extensions.Options;
using NetTopologySuite.Geometries;
using Spotly.Core.DTOs;
using Spotly.Core.DTOs.Places;
using Spotly.Core.Entities;
using Spotly.Core.Exceptions;
using Spotly.Core.Helpers;
using Spotly.Core.Interfaces;
using Spotly.Core.Settings;

namespace Spotly.Core.Services;

public class PlaceService : IPlaceService
{
    private readonly IPlaceRepository _placeRepository;
    private readonly IReviewRepository _reviewRepository;
    private readonly string _cdnBaseUrl;

    public PlaceService(
        IPlaceRepository placeRepository,
        IReviewRepository reviewRepository,
        IOptions<ObjectStorageSettings> settings)
    {
        _placeRepository = placeRepository;
        _reviewRepository = reviewRepository;
        _cdnBaseUrl = settings.Value.PublicCdnBaseUrl;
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
            CreatedBy = userId,
            Tags = request.Tags
        };

        await _placeRepository.AddAsync(place);
        await _placeRepository.SaveChangesAsync();

        return MapToResponse(place, new List<TopReviewDto>());
    }

    public async Task<PlaceResponse> GetPlaceAsync(Guid id, Guid? requesterId = null)
    {
        var place = await _placeRepository.GetByIdDetailedAsync(id, requesterId);
        if (place == null)
        {
            throw new NotFoundException("Place not found");
        }

        var topReviews = await _reviewRepository.GetTopReviewsAsync(id, 2);

        return MapToResponse(place, topReviews);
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

        return MapToResponse(place, new List<TopReviewDto>());
    }

    private PlaceResponse MapToResponse(Place place, List<TopReviewDto> topReviews)
    {
        return new PlaceResponse
        {
            Id = place.Id,
            Name = place.Name,
            Category = place.Category,
            Description = place.Description,
            Address = place.Address,
            Area = place.Area,
            Lat = place.Location.Y,
            Lng = place.Location.X,
            AvgRating = place.AvgRating,
            ReviewCount = place.ReviewCount,
            CreatedBy = place.CreatedBy,
            CreatedAt = place.CreatedAt,
            Tags = place.Tags,
            ThumbnailUrl = MediaUrl.Resolve(_cdnBaseUrl, place.ThumbnailUrl),
            Photos = place.Photos.Select(p => MediaUrl.Resolve(_cdnBaseUrl, p.FileKey) ?? string.Empty).ToList(),
            Highlights = place.Highlights.Select(h => new PlaceHighlightDto
            {
                Icon = h.Icon,
                Label = h.Label
            }).ToList(),
            TopReviews = topReviews
        };
    }
}
