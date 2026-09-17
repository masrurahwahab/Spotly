using System;
using System.Collections.Generic;
using System.Text.Json;
using System.Threading.Tasks;
using Spotly.Core.DTOs;
using Spotly.Core.Exceptions;
using Spotly.Core.Interfaces;

namespace Spotly.Core.Services;

public class ProfileService : IProfileService
{
    private readonly IUserRepository _userRepo;
    private readonly IVisitedPlaceRepository _visitedRepo;
    private readonly IReviewRepository _reviewRepo;
    private readonly IFollowRepository _followRepo;

    public ProfileService(
        IUserRepository userRepo,
        IVisitedPlaceRepository visitedRepo,
        IReviewRepository reviewRepo,
        IFollowRepository followRepo)
    {
        _userRepo = userRepo;
        _visitedRepo = visitedRepo;
        _reviewRepo = reviewRepo;
        _followRepo = followRepo;
    }

    public async Task<ProfileDto> GetProfileAsync(Guid requesterId, Guid targetUserId)
    {
        var user = await _userRepo.GetByIdAsync(targetUserId);
        if (user == null) throw new NotFoundException("User not found");

        var visitedCount = await _visitedRepo.GetCountAsync(targetUserId);
        var reviewCount = await _reviewRepo.GetCountByUserIdAsync(targetUserId);
        var followerCount = await _followRepo.GetFollowerCountAsync(targetUserId);
        var followingCount = await _followRepo.GetFollowingCountAsync(targetUserId);
        
        bool? isFollowed = null;
        if (requesterId != Guid.Empty && requesterId != targetUserId)
        {
            var follow = await _followRepo.GetAsync(requesterId, targetUserId);
            isFollowed = follow != null;
        }

        
        var personalityTags = new List<PersonalityTagDto>();
        if (!string.IsNullOrEmpty(user.PersonalityTagsJson))
        {
            try
            {
                personalityTags = JsonSerializer.Deserialize<List<PersonalityTagDto>>(user.PersonalityTagsJson,
                    new JsonSerializerOptions { PropertyNameCaseInsensitive = true }) ?? new();
            }
            catch { }
        }

        return new ProfileDto
        {
            UserId = user.Id,
            DisplayName = user.DisplayName,
            Email = requesterId == targetUserId ? user.Email : null,
            AvatarUrl = user.AvatarUrl,
            Bio = user.Bio,
            IsProfilePublic = user.IsProfilePublic,
            Role = user.Role,
            VisitedCount = visitedCount,
            ReviewCount = reviewCount,
            FollowerCount = followerCount,
            FollowingCount = followingCount,
            IsFollowedByRequester = isFollowed,
            PersonalityTags = personalityTags
        };
    }

    public async Task UpdateProfileAsync(Guid userId, UpdateProfileDto request)
    {
        var user = await _userRepo.GetByIdAsync(userId);
        if (user == null) throw new NotFoundException("User not found");

        if (request.DisplayName != null) user.DisplayName = request.DisplayName;
        if (request.Bio != null) user.Bio = request.Bio;
        if (request.IsProfilePublic.HasValue) user.IsProfilePublic = request.IsProfilePublic.Value;
        if (request.PersonalityTags != null)
        {
            user.PersonalityTagsJson = JsonSerializer.Serialize(request.PersonalityTags);
        }

        await _userRepo.SaveChangesAsync();
    }
}
