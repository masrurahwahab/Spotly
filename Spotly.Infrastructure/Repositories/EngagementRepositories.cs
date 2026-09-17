using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;
using Spotly.Core.DTOs;
using Spotly.Core.DTOs.Places;
using Spotly.Core.Entities;
using Spotly.Core.Helpers;
using Spotly.Core.Interfaces;
using Spotly.Core.Settings;
using Spotly.Infrastructure.Data;

namespace Spotly.Infrastructure.Repositories;

public class ReviewRepository : IReviewRepository
{
    private readonly AppDbContext _context;
    private readonly string _cdnBaseUrl;

    public ReviewRepository(AppDbContext context, IOptions<ObjectStorageSettings> settings)
    {
        _context = context;
        _cdnBaseUrl = settings.Value.PublicCdnBaseUrl;
    }

    public async Task<Review?> GetByIdAsync(Guid id) =>
        await _context.Reviews.Include(r => r.Media).FirstOrDefaultAsync(r => r.Id == id);

    public async Task<Review?> GetByUserAndPlaceAsync(Guid userId, Guid placeId) =>
        await _context.Reviews.FirstOrDefaultAsync(r => r.UserId == userId && r.PlaceId == placeId);

    public async Task AddAsync(Review review, List<Guid>? mediaAssetIds = null)
    {
        _context.Reviews.Add(review);
        await _context.SaveChangesAsync();

        if (mediaAssetIds != null && mediaAssetIds.Count > 0)
        {
            var order = 0;
            foreach (var assetId in mediaAssetIds.Take(4))
            {
                _context.ReviewMedias.Add(new ReviewMedia
                {
                    ReviewId = review.Id,
                    MediaAssetId = assetId,
                    Order = order++
                });
            }
            await _context.SaveChangesAsync();
        }
    }

    public async Task UpdateAsync(Review review)
    {
        review.UpdatedAt = DateTime.UtcNow;
        _context.Reviews.Update(review);
        await _context.SaveChangesAsync();
    }

    public async Task DeleteAsync(Review review)
    {
        _context.Reviews.Remove(review);
        await _context.SaveChangesAsync();
    }

    public async Task<List<ReviewListDto>> GetByPlaceIdAsync(Guid placeId, string? cursor, int limit)
    {
        var query = _context.Reviews
            .Include(r => r.User)
            .Include(r => r.Media).ThenInclude(m => m.MediaAsset)
            .Where(r => r.PlaceId == placeId);

        if (!string.IsNullOrEmpty(cursor) && DateTime.TryParse(cursor, out var parsedCursor))
        {
            query = query.Where(r => r.CreatedAt < parsedCursor);
        }

        var reviews = await query
            .OrderByDescending(r => r.CreatedAt)
            .Take(limit)
            .ToListAsync();

        return reviews.Select(r => new ReviewListDto
        {
            Id = r.Id,
            Rating = r.Rating,
            Comment = r.Comment,
            CreatedAt = r.CreatedAt,
            UserId = r.UserId,
            PlaceId = r.PlaceId,
            DisplayName = r.User.DisplayName,
            AvatarUrl = r.User.AvatarUrl,
            PhotoUrls = r.Media.OrderBy(m => m.Order).Select(m => MediaUrl.Resolve(_cdnBaseUrl, m.MediaAsset.FileKey) ?? string.Empty).ToList()
        }).ToList();
    }

    public async Task<List<ReviewListDto>> GetByUserIdAsync(Guid userId, string? cursor, int limit)
    {
        var query = _context.Reviews
            .Include(r => r.User)
            .Include(r => r.Place)
            .Include(r => r.Media).ThenInclude(m => m.MediaAsset)
            .Where(r => r.UserId == userId);

        if (!string.IsNullOrEmpty(cursor) && DateTime.TryParse(cursor, out var parsedCursor))
        {
            query = query.Where(r => r.CreatedAt < parsedCursor);
        }

        var reviews = await query
            .OrderByDescending(r => r.CreatedAt)
            .Take(limit)
            .ToListAsync();

        return reviews.Select(r => new ReviewListDto
        {
            Id = r.Id,
            Rating = r.Rating,
            Comment = r.Comment,
            CreatedAt = r.CreatedAt,
            UserId = r.UserId,
            PlaceId = r.PlaceId,
            PlaceName = r.Place.Name,
            DisplayName = r.User.DisplayName,
            AvatarUrl = r.User.AvatarUrl,
            PhotoUrls = r.Media.OrderBy(m => m.Order).Select(m => MediaUrl.Resolve(_cdnBaseUrl, m.MediaAsset.FileKey) ?? string.Empty).ToList()
        }).ToList();
    }

    public async Task<List<TopReviewDto>> GetTopReviewsAsync(Guid placeId, int limit)
    {
        return await _context.Reviews
            .Include(r => r.User)
            .Where(r => r.PlaceId == placeId)
            .OrderByDescending(r => r.Rating)
            .ThenByDescending(r => r.CreatedAt)
            .Take(limit)
            .Select(r => new TopReviewDto
            {
                Id = r.Id,
                DisplayName = r.User.DisplayName,
                AvatarUrl = r.User.AvatarUrl,
                Rating = r.Rating,
                Comment = r.Comment,
                CreatedAt = r.CreatedAt
            })
            .ToListAsync();
    }

    public async Task<int> GetCountByUserIdAsync(Guid userId) =>
        await _context.Reviews.CountAsync(r => r.UserId == userId);
}

public class VisitedPlaceRepository : IVisitedPlaceRepository
{
    private readonly AppDbContext _context;
    private readonly string _cdnBaseUrl;

    public VisitedPlaceRepository(AppDbContext context, IOptions<ObjectStorageSettings> settings)
    {
        _context = context;
        _cdnBaseUrl = settings.Value.PublicCdnBaseUrl;
    }

    public async Task<VisitedPlace?> GetAsync(Guid userId, Guid placeId) =>
        await _context.VisitedPlaces.FirstOrDefaultAsync(vp => vp.UserId == userId && vp.PlaceId == placeId);

    public async Task AddAsync(VisitedPlace visitedPlace)
    {
        _context.VisitedPlaces.Add(visitedPlace);
        await _context.SaveChangesAsync();
    }

    public async Task DeleteAsync(VisitedPlace visitedPlace)
    {
        _context.VisitedPlaces.Remove(visitedPlace);
        await _context.SaveChangesAsync();
    }

    public async Task<List<PlaceSummaryDto>> GetUserVisitedPlacesAsync(Guid userId, string? cursor, int limit, string sortBy = "recent")
    {
        var query = _context.VisitedPlaces
            .Include(vp => vp.Place)
            .Where(vp => vp.UserId == userId);

        if (!string.IsNullOrEmpty(cursor) && DateTime.TryParse(cursor, out var parsedCursor))
        {
            query = query.Where(vp => vp.VisitedAt < parsedCursor);
        }

        IQueryable<VisitedPlace> orderedQuery = sortBy switch
        {
            "vibe" => query.OrderBy(vp => vp.Place.Tags.FirstOrDefault() ?? string.Empty),
            "category" => query.OrderBy(vp => vp.Place.Category),
            _ => query.OrderByDescending(vp => vp.VisitedAt) // "recent"
        };

        var visited = await orderedQuery.Take(limit).ToListAsync();
        var placeIds = visited.Select(v => v.PlaceId).ToList();

        var hasReviewMap = await _context.Reviews
            .Where(r => r.UserId == userId && placeIds.Contains(r.PlaceId))
            .Select(r => r.PlaceId)
            .ToListAsync();

        var isSavedMap = await _context.CollectionPlaces
            .Where(cp => placeIds.Contains(cp.PlaceId) &&
                         _context.Collections.Any(c => c.Id == cp.CollectionId && c.UserId == userId))
            .Select(cp => cp.PlaceId)
            .ToListAsync();

        return visited.Select(vp => new PlaceSummaryDto
        {
            PlaceId = vp.Place.Id,
            Name = vp.Place.Name,
            Category = vp.Place.Category,
            ThumbnailUrl = MediaUrl.Resolve(_cdnBaseUrl, vp.Place.ThumbnailUrl),
            Area = vp.Place.Area,
            Tags = vp.Place.Tags,
            AvgRating = vp.Place.AvgRating,
            VisitedAt = vp.VisitedAt,
            HasReview = hasReviewMap.Contains(vp.PlaceId),
            IsSaved = isSavedMap.Contains(vp.PlaceId)
        }).ToList();
    }

    public async Task<int> GetCountAsync(Guid userId) =>
        await _context.VisitedPlaces.CountAsync(vp => vp.UserId == userId);
}

public class CollectionRepository : ICollectionRepository
{
    private readonly AppDbContext _context;
    private readonly string _cdnBaseUrl;

    public CollectionRepository(AppDbContext context, IOptions<ObjectStorageSettings> settings)
    {
        _context = context;
        _cdnBaseUrl = settings.Value.PublicCdnBaseUrl;
    }

    public async Task<Collection?> GetByIdAsync(Guid id) => await _context.Collections.FindAsync(id);

    public async Task AddAsync(Collection collection)
    {
        _context.Collections.Add(collection);
        await _context.SaveChangesAsync();
    }

    public async Task DeleteAsync(Collection collection)
    {
        _context.Collections.Remove(collection);
        await _context.SaveChangesAsync();
    }

    public async Task<List<CollectionListDto>> GetUserCollectionsAsync(Guid userId)
    {
        return await _context.Collections
            .Where(c => c.UserId == userId)
            .Select(c => new CollectionListDto
            {
                Id = c.Id,
                Name = c.Name,
                PlaceCount = c.CollectionPlaces.Count
            })
            .ToListAsync();
    }

    public async Task<CollectionDetailsDto?> GetCollectionDetailsAsync(Guid collectionId)
    {
        var collection = await _context.Collections
            .Include(c => c.CollectionPlaces)
                .ThenInclude(cp => cp.Place)
            .FirstOrDefaultAsync(c => c.Id == collectionId);

        if (collection == null) return null;

        return new CollectionDetailsDto
        {
            Id = collection.Id,
            Name = collection.Name,
            PlaceCount = collection.CollectionPlaces.Count,
            Places = collection.CollectionPlaces
                .OrderByDescending(cp => cp.AddedAt)
                .Select(cp => new PlaceSummaryDto
                {
                    PlaceId = cp.Place.Id,
                    Name = cp.Place.Name,
                    Category = cp.Place.Category,
                    ThumbnailUrl = MediaUrl.Resolve(_cdnBaseUrl, cp.Place.ThumbnailUrl),
                    Area = cp.Place.Area,
                    Tags = cp.Place.Tags,
                    AvgRating = cp.Place.AvgRating
                }).ToList()
        };
    }

    public async Task<CollectionPlace?> GetCollectionPlaceAsync(Guid collectionId, Guid placeId) =>
        await _context.CollectionPlaces.FirstOrDefaultAsync(cp => cp.CollectionId == collectionId && cp.PlaceId == placeId);

    public async Task AddPlaceAsync(CollectionPlace cp)
    {
        _context.CollectionPlaces.Add(cp);
        await _context.SaveChangesAsync();
    }

    public async Task RemovePlaceAsync(CollectionPlace cp)
    {
        _context.CollectionPlaces.Remove(cp);
        await _context.SaveChangesAsync();
    }
}
