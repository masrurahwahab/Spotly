using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Configuration;
using Spotly.Core.DTOs;
using Spotly.Core.Entities;
using Spotly.Core.Helpers;
using Spotly.Core.Interfaces;
using Spotly.Infrastructure.Data;

namespace Spotly.Infrastructure.Repositories;

public class FollowRepository : IFollowRepository
{
    private readonly AppDbContext _context;

    public FollowRepository(AppDbContext context)
    {
        _context = context;
    }

    public async Task<Follow?> GetAsync(Guid followerId, Guid followeeId) =>
        await _context.Follows.FirstOrDefaultAsync(f => f.FollowerId == followerId && f.FolloweeId == followeeId);

    public async Task AddAsync(Follow follow)
    {
        _context.Follows.Add(follow);
        await _context.SaveChangesAsync();
    }

    public async Task DeleteAsync(Follow follow)
    {
        _context.Follows.Remove(follow);
        await _context.SaveChangesAsync();
    }

    public async Task<List<FollowUserDto>> GetFollowersAsync(Guid userId, Guid requesterId, string? cursor, int limit)
    {
        var query = _context.Follows
            .Include(f => f.Follower)
            .Where(f => f.FolloweeId == userId);

        if (!string.IsNullOrEmpty(cursor) && DateTime.TryParse(cursor, out var parsedCursor))
        {
            query = query.Where(f => f.CreatedAt < parsedCursor);
        }

        var results = await query
            .OrderByDescending(f => f.CreatedAt)
            .Take(limit)
            .Select(f => new
            {
                f.Follower.Id,
                f.Follower.DisplayName,
                f.Follower.AvatarUrl
            })
            .ToListAsync();

        var dtos = new List<FollowUserDto>();
        foreach (var r in results)
        {
            bool isFollowed = await _context.Follows.AnyAsync(f => f.FollowerId == requesterId && f.FolloweeId == r.Id);
            dtos.Add(new FollowUserDto
            {
                UserId = r.Id,
                DisplayName = r.DisplayName,
                AvatarUrl = r.AvatarUrl,
                IsFollowedByRequester = isFollowed
            });
        }
        return dtos;
    }

    public async Task<List<FollowUserDto>> GetFollowingAsync(Guid userId, Guid requesterId, string? cursor, int limit)
    {
        var query = _context.Follows
            .Include(f => f.Followee)
            .Where(f => f.FollowerId == userId);

        if (!string.IsNullOrEmpty(cursor) && DateTime.TryParse(cursor, out var parsedCursor))
        {
            query = query.Where(f => f.CreatedAt < parsedCursor);
        }

        var results = await query
            .OrderByDescending(f => f.CreatedAt)
            .Take(limit)
            .Select(f => new
            {
                f.Followee.Id,
                f.Followee.DisplayName,
                f.Followee.AvatarUrl
            })
            .ToListAsync();

        var dtos = new List<FollowUserDto>();
        foreach (var r in results)
        {
            bool isFollowed = await _context.Follows.AnyAsync(f => f.FollowerId == requesterId && f.FolloweeId == r.Id);
            dtos.Add(new FollowUserDto
            {
                UserId = r.Id,
                DisplayName = r.DisplayName,
                AvatarUrl = r.AvatarUrl,
                IsFollowedByRequester = isFollowed
            });
        }
        return dtos;
    }

    public async Task<int> GetFollowerCountAsync(Guid userId) =>
        await _context.Follows.CountAsync(f => f.FolloweeId == userId);

    public async Task<int> GetFollowingCountAsync(Guid userId) =>
        await _context.Follows.CountAsync(f => f.FollowerId == userId);

    public async Task<List<Guid>> GetFollowerIdsAsync(Guid userId) =>
        await _context.Follows.Where(f => f.FolloweeId == userId).Select(f => f.FollowerId).ToListAsync();
}

public class MomentRepository : IMomentRepository
{
    private readonly AppDbContext _context;
    private readonly IConfiguration _configuration;

    public MomentRepository(AppDbContext context, IConfiguration configuration)
    {
        _context = context;
        _configuration = configuration;
    }

    public async Task<Moment?> GetByIdAsync(Guid id) => await _context.Moments.FindAsync(id);

    public async Task AddAsync(Moment moment)
    {
        _context.Moments.Add(moment);
        await _context.SaveChangesAsync();
    }

    public async Task DeleteAsync(Moment moment)
    {
        _context.Moments.Remove(moment);
        await _context.SaveChangesAsync();
    }

    public async Task<List<MomentListDto>> GetFeedAsync(Guid requesterId, string? cursor, int limit)
    {
        var followingIds = _context.Follows.Where(f => f.FollowerId == requesterId).Select(f => f.FolloweeId);
        
        var query = _context.Moments
            .Include(m => m.User)
            .Include(m => m.Place)
            .Include(m => m.MediaAsset)
            .Where(m => followingIds.Contains(m.UserId) || m.UserId == requesterId);

        if (!string.IsNullOrEmpty(cursor) && DateTime.TryParse(cursor, out var parsedCursor))
        {
            query = query.Where(m => m.CreatedAt < parsedCursor);
        }

        return await query
            .OrderByDescending(m => m.CreatedAt)
            .Take(limit)
            .Select(m => new MomentListDto
            {
                MomentId = m.Id,
                UserId = m.UserId,
                DisplayName = m.User.DisplayName,
                AvatarUrl = m.User.AvatarUrl,
                PlaceId = m.PlaceId,
                PlaceName = m.Place.Name,
                ImageUrl = m.MediaAsset != null ? MediaUrl.Resolve(_configuration["ObjectStorage:PublicCdnBaseUrl"], m.MediaAsset.FileKey) : null,
                Caption = m.Caption,
                CreatedAt = m.CreatedAt
            })
            .ToListAsync();
    }

    public async Task<List<MomentListDto>> GetPlaceMomentsAsync(Guid placeId, string? cursor, int limit)
    {
        var query = _context.Moments
            .Include(m => m.User)
            .Include(m => m.Place)
            .Include(m => m.MediaAsset)
            .Where(m => m.PlaceId == placeId);

        if (!string.IsNullOrEmpty(cursor) && DateTime.TryParse(cursor, out var parsedCursor))
        {
            query = query.Where(m => m.CreatedAt < parsedCursor);
        }

        return await query
            .OrderByDescending(m => m.CreatedAt)
            .Take(limit)
            .Select(m => new MomentListDto
            {
                MomentId = m.Id,
                UserId = m.UserId,
                DisplayName = m.User.DisplayName,
                AvatarUrl = m.User.AvatarUrl,
                PlaceId = m.PlaceId,
                PlaceName = m.Place.Name,
                ImageUrl = m.MediaAsset != null ? MediaUrl.Resolve(_configuration["ObjectStorage:PublicCdnBaseUrl"], m.MediaAsset.FileKey) : null,
                Caption = m.Caption,
                CreatedAt = m.CreatedAt
            })
            .ToListAsync();
    }

    public async Task<List<MomentListDto>> GetUserMomentsAsync(Guid userId, string? cursor, int limit)
    {
        var query = _context.Moments
            .Include(m => m.User)
            .Include(m => m.Place)
            .Include(m => m.MediaAsset)
            .Where(m => m.UserId == userId);

        if (!string.IsNullOrEmpty(cursor) && DateTime.TryParse(cursor, out var parsedCursor))
        {
            query = query.Where(m => m.CreatedAt < parsedCursor);
        }

        return await query
            .OrderByDescending(m => m.CreatedAt)
            .Take(limit)
            .Select(m => new MomentListDto
            {
                MomentId = m.Id,
                UserId = m.UserId,
                DisplayName = m.User.DisplayName,
                AvatarUrl = m.User.AvatarUrl,
                PlaceId = m.PlaceId,
                PlaceName = m.Place.Name,
                ImageUrl = m.MediaAsset != null ? MediaUrl.Resolve(_configuration["ObjectStorage:PublicCdnBaseUrl"], m.MediaAsset.FileKey) : null,
                Caption = m.Caption,
                CreatedAt = m.CreatedAt
            })
            .ToListAsync();
    }

    public async Task<MomentListDto?> GetMomentPayloadAsync(Guid momentId, Guid requesterId)
    {
        return await _context.Moments
            .Include(m => m.User)
            .Include(m => m.Place)
            .Include(m => m.MediaAsset)
            .Where(m => m.Id == momentId)
            .Select(m => new MomentListDto
            {
                MomentId = m.Id,
                UserId = m.UserId,
                DisplayName = m.User.DisplayName,
                AvatarUrl = m.User.AvatarUrl,
                PlaceId = m.PlaceId,
                PlaceName = m.Place.Name,
                ImageUrl = m.MediaAsset != null ? MediaUrl.Resolve(_configuration["ObjectStorage:PublicCdnBaseUrl"], m.MediaAsset.FileKey) : null,
                Caption = m.Caption,
                CreatedAt = m.CreatedAt
            })
            .FirstOrDefaultAsync();
    }
}
