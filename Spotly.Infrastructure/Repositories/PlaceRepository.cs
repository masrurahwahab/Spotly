using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;
using NetTopologySuite.Geometries;
using Spotly.Core.DTOs;
using Spotly.Core.DTOs.Places;
using Spotly.Core.Entities;
using Spotly.Core.Helpers;
using Spotly.Core.Interfaces;
using Spotly.Core.Settings;
using Spotly.Infrastructure.Data;

namespace Spotly.Infrastructure.Repositories;

public partial class PlaceRepository : IPlaceRepository
{
    private readonly AppDbContext _context;
    private readonly string _cdnBaseUrl;

    public PlaceRepository(AppDbContext context, IOptions<ObjectStorageSettings> settings)
    {
        _context = context;
        _cdnBaseUrl = settings.Value.PublicCdnBaseUrl;
    }

    public Task<Place?> GetByIdAsync(Guid id)
    {
        return _context.Places.FirstOrDefaultAsync(p => p.Id == id);
    }

    public async Task<Place?> GetByIdDetailedAsync(Guid id, Guid? requesterId = null)
    {
        return await _context.Places
            .Include(p => p.Highlights.OrderBy(h => h.Order))
            .Include(p => p.Photos.OrderByDescending(m => m.CreatedAt).Take(10))
            .Include(p => p.Creator)
            .FirstOrDefaultAsync(p => p.Id == id);
    }

    public Task<Place?> FindDuplicateAsync(string name, Point location, double distanceMeters, double similarityThreshold)
    {
<<<<<<< HEAD
=======
        
>>>>>>> f75efdc4971c21d83d1e11fb915c235051d3bd78
        return _context.Places
            .Where(p => p.Location.IsWithinDistance(location, distanceMeters))
            .Where(p => EF.Functions.TrigramsSimilarity(p.Name, name) > similarityThreshold)
            .FirstOrDefaultAsync();
    }

    public async Task AddAsync(Place place)
    {
        await _context.Places.AddAsync(place);
    }

    public Task UpdateAsync(Place place)
    {
        _context.Places.Update(place);
        return Task.CompletedTask;
    }

    public async Task SaveChangesAsync()
    {
        await _context.SaveChangesAsync();
    }

    public async Task RecalculateRatingAsync(Guid placeId)
    {
        var place = await _context.Places.FirstOrDefaultAsync(p => p.Id == placeId);
        if (place == null) return;

        var stats = await _context.Reviews
            .Where(r => r.PlaceId == placeId)
            .GroupBy(r => r.PlaceId)
            .Select(g => new { Avg = g.Average(r => (decimal)r.Rating), Count = g.Count() })
            .FirstOrDefaultAsync();

        place.AvgRating = stats?.Avg ?? 0;
        place.ReviewCount = stats?.Count ?? 0;
        await _context.SaveChangesAsync();
    }

    public async Task<List<TrendingSpotDto>> GetTrendingPlacesAsync(Guid? requesterId, int limit)
    {
        var places = await _context.Places
            .Include(p => p.Photos)
            .OrderByDescending(p => p.ReviewCount)
            .ThenByDescending(p => p.AvgRating)
            .Take(limit)
            .ToListAsync();

        List<Guid> savedIds = new();
        if (requesterId.HasValue)
        {
            savedIds = await _context.CollectionPlaces
                .Where(cp => _context.Collections.Any(c => c.Id == cp.CollectionId && c.UserId == requesterId.Value))
                .Select(cp => cp.PlaceId)
                .ToListAsync();
        }

        return places.Select(p => new TrendingSpotDto
        {
            PlaceId = p.Id,
            Name = p.Name,
            Category = p.Category,
            Area = p.Area,
            ThumbnailUrl = MediaUrl.Resolve(_cdnBaseUrl, p.ThumbnailUrl ?? p.Photos.OrderByDescending(m => m.CreatedAt).FirstOrDefault()?.FileKey),
            AvgRating = p.AvgRating,
            Tags = p.Tags,
            IsSavedByMe = savedIds.Contains(p.Id)
        }).ToList();
    }

    public async Task<List<VibeDto>> GetPopularVibesAsync(int limit)
    {
        var places = await _context.Places
            .Include(p => p.Photos)
            .Where(p => p.Tags.Any())
            .OrderByDescending(p => p.ReviewCount)
            .Take(300)
            .ToListAsync();

        var tagCounts = new Dictionary<string, (int Count, string? Image)>();
        foreach (var place in places)
        {
            foreach (var tag in place.Tags)
            {
                var key = tag?.Trim() ?? string.Empty;
                if (key.Length == 0) continue;

                var image = MediaUrl.Resolve(_cdnBaseUrl, place.ThumbnailUrl ?? place.Photos.OrderByDescending(m => m.CreatedAt).FirstOrDefault()?.FileKey);

                if (tagCounts.TryGetValue(key, out var existing))
                {
                    tagCounts[key] = (existing.Count + 1, existing.Image ?? image);
                }
                else
                {
                    tagCounts[key] = (1, image);
                }
            }
        }

        return tagCounts
            .OrderByDescending(kv => kv.Value.Count)
            .Take(limit)
            .Select(kv => new VibeDto
            {
                Label = kv.Key,
                BadgeLabel = kv.Key.ToUpperInvariant(),
                Subtitle = kv.Value.Count == 1 ? "1 spot" : $"{kv.Value.Count} spots",
                ImageUrl = kv.Value.Image,
                Query = kv.Key
            })
            .ToList();
    }
}
