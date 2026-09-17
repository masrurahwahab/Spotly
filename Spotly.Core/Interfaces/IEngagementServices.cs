using System;
using System.Collections.Generic;
using System.Threading.Tasks;
using Spotly.Core.DTOs;

namespace Spotly.Core.Interfaces;

public interface IReviewService
{
    Task<ReviewResponseDto> AddReviewAsync(Guid userId, Guid placeId, ReviewRequestDto request);
    Task<decimal> UpdateReviewAsync(Guid userId, Guid reviewId, ReviewRequestDto request);
    Task DeleteReviewAsync(Guid userId, Guid reviewId);
    Task<List<ReviewListDto>> GetPlaceReviewsAsync(Guid placeId, string? cursor, int limit);
    Task<List<ReviewListDto>> GetUserReviewsAsync(Guid userId, string? cursor, int limit);
}

public interface IVisitedPlaceService
{
    Task MarkVisitedAsync(Guid userId, Guid placeId, string source = "manual");
    Task UnmarkVisitedAsync(Guid userId, Guid placeId);
    Task<List<PlaceSummaryDto>> GetVisitedPlacesAsync(Guid requesterId, Guid targetUserId, string? cursor, int limit, string sortBy = "recent");
}

public interface ICollectionService
{
    Task<Guid> CreateCollectionAsync(Guid userId, CollectionRequestDto request);
    Task<List<CollectionListDto>> GetUserCollectionsAsync(Guid userId);
    Task<CollectionDetailsDto?> GetCollectionDetailsAsync(Guid requesterId, Guid collectionId);
    Task AddPlaceToCollectionAsync(Guid userId, Guid collectionId, Guid placeId);
    Task RemovePlaceFromCollectionAsync(Guid userId, Guid collectionId, Guid placeId);
    Task DeleteCollectionAsync(Guid userId, Guid collectionId);
}

public interface IProfileService
{
    Task<ProfileDto> GetProfileAsync(Guid requesterId, Guid targetUserId);
    Task UpdateProfileAsync(Guid userId, UpdateProfileDto request);
}
