using System;
using System.Collections.Generic;
using System.Threading.Tasks;
using Spotly.Core.Entities;
using Spotly.Core.DTOs;

namespace Spotly.Core.Interfaces;

public interface IFollowRepository
{
    Task<Follow?> GetAsync(Guid followerId, Guid followeeId);
    Task AddAsync(Follow follow);
    Task DeleteAsync(Follow follow);
    Task<List<FollowUserDto>> GetFollowersAsync(Guid userId, Guid requesterId, string? cursor, int limit);
    Task<List<FollowUserDto>> GetFollowingAsync(Guid userId, Guid requesterId, string? cursor, int limit);
    Task<int> GetFollowerCountAsync(Guid userId);
    Task<int> GetFollowingCountAsync(Guid userId);
    Task<List<Guid>> GetFollowerIdsAsync(Guid userId);
}

public interface IMomentRepository
{
    Task<Moment?> GetByIdAsync(Guid id);
    Task AddAsync(Moment moment);
    Task DeleteAsync(Moment moment);
    Task<List<MomentListDto>> GetFeedAsync(Guid requesterId, string? cursor, int limit);
    Task<List<MomentListDto>> GetPlaceMomentsAsync(Guid placeId, string? cursor, int limit);
    Task<List<MomentListDto>> GetUserMomentsAsync(Guid userId, string? cursor, int limit);
    Task<MomentListDto?> GetMomentPayloadAsync(Guid momentId, Guid requesterId);
}
