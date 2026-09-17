using System;
using System.Collections.Generic;
using System.Text.Json;
using System.Threading.Tasks;
using Spotly.Core.DTOs;
using Spotly.Core.Entities;
using Spotly.Core.Exceptions;
using Spotly.Core.Interfaces;

namespace Spotly.Core.Services;

public class EngagementService : IReviewService, IVisitedPlaceService, ICollectionService
{
    private readonly IReviewRepository _reviewRepo;
    private readonly IVisitedPlaceRepository _visitedRepo;
    private readonly ICollectionRepository _collectionRepo;
    private readonly IPlaceRepository _placeRepo;

    public EngagementService(
        IReviewRepository reviewRepo,
        IVisitedPlaceRepository visitedRepo,
        ICollectionRepository collectionRepo,
        IPlaceRepository placeRepo)
    {
        _reviewRepo = reviewRepo;
        _visitedRepo = visitedRepo;
        _collectionRepo = collectionRepo;
        _placeRepo = placeRepo;
    }

    
    public async Task<ReviewResponseDto> AddReviewAsync(Guid userId, Guid placeId, ReviewRequestDto request)
    {
        var existing = await _reviewRepo.GetByUserAndPlaceAsync(userId, placeId);
        if (existing != null)
            throw new ConflictException("You have already reviewed this place.");

        var review = new Review
        {
            UserId = userId,
            PlaceId = placeId,
            Rating = request.Rating,
            Comment = request.Comment
        };

        await _reviewRepo.AddAsync(review, request.MediaAssetIds);
        await _placeRepo.RecalculateRatingAsync(placeId);

        var newAvg = await GetPlaceAverageRatingAsync(placeId);

        return new ReviewResponseDto
        {
            ReviewId = review.Id,
            PlaceId = placeId,
            Rating = review.Rating,
            Comment = review.Comment,
            PhotoUrls = [],
            NewAvgRating = newAvg,
        };
    }

    public async Task<decimal> UpdateReviewAsync(Guid userId, Guid reviewId, ReviewRequestDto request)
    {
        var review = await _reviewRepo.GetByIdAsync(reviewId);
        if (review == null) throw new NotFoundException("Review not found");
        if (review.UserId != userId) throw new ForbiddenException("You cannot edit this review");

        review.Rating = request.Rating;
        review.Comment = request.Comment;
        await _reviewRepo.UpdateAsync(review);
        await _placeRepo.RecalculateRatingAsync(review.PlaceId);

        return await GetPlaceAverageRatingAsync(review.PlaceId);
    }

    public async Task DeleteReviewAsync(Guid userId, Guid reviewId)
    {
        var review = await _reviewRepo.GetByIdAsync(reviewId);
        if (review == null) throw new NotFoundException("Review not found");
        if (review.UserId != userId) throw new ForbiddenException("You cannot delete this review");
        await _reviewRepo.DeleteAsync(review);
        await _placeRepo.RecalculateRatingAsync(review.PlaceId);
    }

    private async Task<decimal> GetPlaceAverageRatingAsync(Guid placeId)
    {
        var place = await _placeRepo.GetByIdAsync(placeId);
        return place?.AvgRating ?? 0;
    }

    public Task<List<ReviewListDto>> GetPlaceReviewsAsync(Guid placeId, string? cursor, int limit) =>
        _reviewRepo.GetByPlaceIdAsync(placeId, cursor, limit);

    public Task<List<ReviewListDto>> GetUserReviewsAsync(Guid userId, string? cursor, int limit) =>
        _reviewRepo.GetByUserIdAsync(userId, cursor, limit);

    
    public async Task MarkVisitedAsync(Guid userId, Guid placeId, string source = "manual")
    {
        var existing = await _visitedRepo.GetAsync(userId, placeId);
        if (existing != null) return; 

        await _visitedRepo.AddAsync(new VisitedPlace
        {
            UserId = userId,
            PlaceId = placeId,
            Source = source,
            VisitedAt = DateTime.UtcNow
        });
    }

    public async Task UnmarkVisitedAsync(Guid userId, Guid placeId)
    {
        var vp = await _visitedRepo.GetAsync(userId, placeId);
        if (vp == null) return;
        await _visitedRepo.DeleteAsync(vp);
    }

    public Task<List<PlaceSummaryDto>> GetVisitedPlacesAsync(Guid requesterId, Guid targetUserId, string? cursor, int limit, string sortBy = "recent") =>
        _visitedRepo.GetUserVisitedPlacesAsync(targetUserId, cursor, limit, sortBy);

    
    public async Task<Guid> CreateCollectionAsync(Guid userId, CollectionRequestDto request)
    {
        var collection = new Collection { UserId = userId, Name = request.Name };
        await _collectionRepo.AddAsync(collection);
        return collection.Id;
    }

    public Task<List<CollectionListDto>> GetUserCollectionsAsync(Guid userId) =>
        _collectionRepo.GetUserCollectionsAsync(userId);

    public Task<CollectionDetailsDto?> GetCollectionDetailsAsync(Guid requesterId, Guid collectionId) =>
        _collectionRepo.GetCollectionDetailsAsync(collectionId);

    public async Task AddPlaceToCollectionAsync(Guid userId, Guid collectionId, Guid placeId)
    {
        var collection = await _collectionRepo.GetByIdAsync(collectionId);
        if (collection == null || collection.UserId != userId)
            throw new ForbiddenException("Collection not found or access denied");

        var existing = await _collectionRepo.GetCollectionPlaceAsync(collectionId, placeId);
        if (existing != null) return;

        await _collectionRepo.AddPlaceAsync(new CollectionPlace
        {
            CollectionId = collectionId,
            PlaceId = placeId,
            AddedAt = DateTime.UtcNow
        });
    }

    public async Task RemovePlaceFromCollectionAsync(Guid userId, Guid collectionId, Guid placeId)
    {
        var cp = await _collectionRepo.GetCollectionPlaceAsync(collectionId, placeId);
        if (cp == null) return;
        await _collectionRepo.RemovePlaceAsync(cp);
    }

    public async Task DeleteCollectionAsync(Guid userId, Guid collectionId)
    {
        var collection = await _collectionRepo.GetByIdAsync(collectionId);
        if (collection == null) return;
        if (collection.UserId != userId) throw new ForbiddenException("Not your collection");
        await _collectionRepo.DeleteAsync(collection);
    }
}
