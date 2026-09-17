using System;
using System.Collections.Generic;
using System.Threading.Tasks;
using Spotly.Core.DTOs;

namespace Spotly.Core.Interfaces;

public interface ISocialService
{
    Task FollowUserAsync(Guid followerId, Guid followeeId);
    Task UnfollowUserAsync(Guid followerId, Guid followeeId);
    Task<List<FollowUserDto>> GetFollowersAsync(Guid requesterId, Guid targetUserId, string? cursor, int limit);
    Task<List<FollowUserDto>> GetFollowingAsync(Guid requesterId, Guid targetUserId, string? cursor, int limit);
}

public interface IMomentService
{
    Task<MomentResponseDto> CreateMomentAsync(Guid userId, MomentRequestDto request);
    Task<List<MomentListDto>> GetFeedAsync(Guid requesterId, string? cursor, int limit);
    Task<List<MomentListDto>> GetPlaceMomentsAsync(Guid placeId, string? cursor, int limit);
    Task<List<MomentListDto>> GetUserMomentsAsync(Guid userId, string? cursor, int limit);
    Task DeleteMomentAsync(Guid userId, Guid momentId);
    Task<MomentListDto?> GetMomentBroadcastPayloadAsync(Guid momentId, Guid requesterId);
}
