using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Microsoft.EntityFrameworkCore;
using Spotly.Core.Entities;
using Spotly.Core.Interfaces;
using Spotly.Infrastructure.Data;

namespace Spotly.Infrastructure.Repositories;

public class MediaRepository : IMediaRepository
{
    private readonly AppDbContext _context;

    public MediaRepository(AppDbContext context)
    {
        _context = context;
    }

    public async Task AddAsync(MediaAsset mediaAsset)
    {
        await _context.MediaAssets.AddAsync(mediaAsset);
    }

    public Task<MediaAsset?> GetByIdAsync(Guid id)
    {
        return _context.MediaAssets.FirstOrDefaultAsync(m => m.Id == id);
    }

    public Task DeleteAsync(MediaAsset mediaAsset)
    {
        _context.MediaAssets.Remove(mediaAsset);
        return Task.CompletedTask;
    }

    public async Task<IEnumerable<MediaAsset>> GetOrphanedAssetsAsync(TimeSpan olderThan)
    {
        var threshold = DateTime.UtcNow - olderThan;
        return await _context.MediaAssets
            .Where(m => m.PlaceId == null && m.CreatedAt < threshold)
            .ToListAsync();
    }

    public async Task SaveChangesAsync()
    {
        await _context.SaveChangesAsync();
    }
}
