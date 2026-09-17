using System;
using System.Collections.Generic;
using System.Threading.Tasks;
using Spotly.Core.Entities;
using Spotly.Core.DTOs;
using Spotly.Core.DTOs.Places;

namespace Spotly.Core.Interfaces;

public interface IReviewRepository
{
    Task<Review?> GetByIdAsync(Guid id);
    Task<Review?> GetByUserAndPlaceAsync(Guid userId, Guid placeId);
    Task AddAsync(Review review, List<Guid>? mediaAssetIds = null);
    Task UpdateAsync(Review review);
    Task DeleteAsync(Review review);
    Task<List<ReviewListDto>> GetByPlaceIdAsync(Guid placeId, string? cursor, int limit);
    Task<List<ReviewListDto>> GetByUserIdAsync(Guid userId, string? cursor, int limit);
    Task<List<TopReviewDto>> GetTopReviewsAsync(Guid placeId, int limit);
    Task<int> GetCountByUserIdAsync(Guid userId);
}

public interface IVisitedPlaceRepository
{
    Task<VisitedPlace?> GetAsync(Guid userId, Guid placeId);
    Task AddAsync(VisitedPlace visitedPlace);
    Task DeleteAsync(VisitedPlace visitedPlace);
    Task<List<PlaceSummaryDto>> GetUserVisitedPlacesAsync(Guid userId, string? cursor, int limit, string sortBy = "recent");
    Task<int> GetCountAsync(Guid userId);
}

public interface ICollectionRepository
{
    Task<Collection?> GetByIdAsync(Guid id);
    Task AddAsync(Collection collection);
    Task DeleteAsync(Collection collection);
    Task<List<CollectionListDto>> GetUserCollectionsAsync(Guid userId);
    Task<CollectionDetailsDto?> GetCollectionDetailsAsync(Guid collectionId);
    Task<CollectionPlace?> GetCollectionPlaceAsync(Guid collectionId, Guid placeId);
    Task AddPlaceAsync(CollectionPlace cp);
    Task RemovePlaceAsync(CollectionPlace cp);
}
