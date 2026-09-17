using System;
using System.Security.Claims;
using System.Threading.Tasks;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Spotly.Core.DTOs;
using Spotly.Core.DTOs.Auth;
using Spotly.Core.Interfaces;

namespace Spotly.Api.Controllers;

[ApiController]
[Route("api/users")]
[Authorize]
public class UsersController : ControllerBase
{
    private readonly IProfileService _profileService;
    private readonly IVisitedPlaceService _visitedService;
    private readonly IReviewService _reviewService;
    private readonly ISocialService _socialService;
    private readonly IAuthService _authService;

    public UsersController(
        IProfileService profileService,
        IVisitedPlaceService visitedService,
        IReviewService reviewService,
        ISocialService socialService,
        IAuthService authService)
    {
        _profileService = profileService;
        _visitedService = visitedService;
        _reviewService = reviewService;
        _socialService = socialService;
        _authService = authService;
    }

    
    [HttpGet("me/profile")]
    public async Task<IActionResult> GetMyProfile()
    {
        var userId = GetUserId();
        var profile = await _profileService.GetProfileAsync(userId, userId);
        return Ok(profile);
    }

    
    [HttpGet("{id:guid}/profile")]
    [AllowAnonymous]
    public async Task<IActionResult> GetProfile(Guid id)
    {
        var requesterId = TryGetUserId();
        var profile = await _profileService.GetProfileAsync(requesterId ?? Guid.Empty, id);
        return Ok(profile);
    }

    
    [HttpPut("me/profile")]
    public async Task<IActionResult> UpdateProfile(UpdateProfileDto request)
    {
        var userId = GetUserId();
        await _profileService.UpdateProfileAsync(userId, request);
        return NoContent();
    }

    
    [HttpGet("me/visited")]
    public async Task<IActionResult> GetMyVisited([FromQuery] string? cursor, [FromQuery] int limit = 20, [FromQuery] string sortBy = "recent")
    {
        var userId = GetUserId();
        var visited = await _visitedService.GetVisitedPlacesAsync(userId, userId, cursor, limit, sortBy);
        return Ok(visited);
    }

    
    [HttpGet("{id:guid}/visited")]
    [AllowAnonymous]
    public async Task<IActionResult> GetUserVisited(Guid id, [FromQuery] string? cursor, [FromQuery] int limit = 20, [FromQuery] string sortBy = "recent")
    {
        var requesterId = TryGetUserId() ?? Guid.Empty;
        var visited = await _visitedService.GetVisitedPlacesAsync(requesterId, id, cursor, limit, sortBy);
        return Ok(visited);
    }

    
    [HttpGet("me/reviews")]
    public async Task<IActionResult> GetMyReviews([FromQuery] string? cursor, [FromQuery] int limit = 20)
    {
        var userId = GetUserId();
        var reviews = await _reviewService.GetUserReviewsAsync(userId, cursor, limit);
        return Ok(reviews);
    }

    
    [HttpPost("{followeeId:guid}/follow")]
    public async Task<IActionResult> Follow(Guid followeeId)
    {
        var userId = GetUserId();
        await _socialService.FollowUserAsync(userId, followeeId);
        return Ok();
    }

    
    [HttpDelete("{followeeId:guid}/follow")]
    public async Task<IActionResult> Unfollow(Guid followeeId)
    {
        var userId = GetUserId();
        await _socialService.UnfollowUserAsync(userId, followeeId);
        return Ok();
    }

    
    [HttpGet("{id:guid}/followers")]
    [AllowAnonymous]
    public async Task<IActionResult> GetFollowers(Guid id, [FromQuery] string? cursor, [FromQuery] int limit = 20)
    {
        var requesterId = TryGetUserId() ?? Guid.Empty;
        var followers = await _socialService.GetFollowersAsync(requesterId, id, cursor, limit);
        return Ok(followers);
    }

    
    [HttpGet("{id:guid}/following")]
    [AllowAnonymous]
    public async Task<IActionResult> GetFollowing(Guid id, [FromQuery] string? cursor, [FromQuery] int limit = 20)
    {
        var requesterId = TryGetUserId() ?? Guid.Empty;
        var following = await _socialService.GetFollowingAsync(requesterId, id, cursor, limit);
        return Ok(following);
    }

    
    [HttpPut("me/password")]
    public async Task<IActionResult> ChangePassword(ChangePasswordRequest request)
    {
        var userId = GetUserId();
        await _authService.ChangePasswordAsync(userId, request.CurrentPassword, request.NewPassword);
        return NoContent();
    }

    private Guid GetUserId()
    {
        var userIdString = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
        return Guid.TryParse(userIdString, out var userId) ? userId : Guid.Empty;
    }

    private Guid? TryGetUserId()
    {
        var userIdString = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
        if (Guid.TryParse(userIdString, out var userId)) return userId;
        return null;
    }
}
