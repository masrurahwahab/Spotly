using System;
using System.Collections.Generic;
using System.Threading.Tasks;
using Spotly.Core.DTOs;
using Spotly.Core.Entities;
using Spotly.Core.Interfaces;

namespace Spotly.Core.Services;

public class SocialService : ISocialService
{
    private readonly IFollowRepository _followRepo;
    private readonly INotificationService _notificationService;

    public SocialService(IFollowRepository followRepo, INotificationService notificationService)
    {
        _followRepo = followRepo;
        _notificationService = notificationService;
    }

    public async Task FollowUserAsync(Guid followerId, Guid followeeId)
    {
if (followerId == followeeId) throw new InvalidOperationException("Cannot follow yourself");
        await _followRepo.AddAsync(new Follow { FollowerId = followerId, FolloweeId = followeeId });
        await _notificationService.CreateNotificationAsync(new Notification { 
            UserId = followeeId, 
            Title = "New Follower", 
            Message = "Someone started following you.", 
            Type = "Follow" 
        });
    }

    public async Task UnfollowUserAsync(Guid followerId, Guid followeeId)
    {
        var follow = await _followRepo.GetAsync(followerId, followeeId);
        if (follow != null) await _followRepo.DeleteAsync(follow);
    }

    public Task<List<FollowUserDto>> GetFollowersAsync(Guid requesterId, Guid targetUserId, string? cursor, int limit) =>
        _followRepo.GetFollowersAsync(targetUserId, requesterId, cursor, limit);

    public Task<List<FollowUserDto>> GetFollowingAsync(Guid requesterId, Guid targetUserId, string? cursor, int limit) =>
        _followRepo.GetFollowingAsync(targetUserId, requesterId, cursor, limit);
}
