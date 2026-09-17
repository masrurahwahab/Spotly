using System;
using System.Collections.Generic;
using System.Security.Claims;
using System.Threading.Tasks;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.SignalR;
using Spotly.Api.Hubs;
using Spotly.Core.DTOs;
using Spotly.Core.Entities;
using Spotly.Core.Interfaces;

namespace Spotly.Api.Controllers;

[ApiController]
[Route("api/moments")]
[Authorize]
public class MomentsController : ControllerBase
{
    private readonly IMomentService _momentService;
    private readonly IFollowRepository _followRepository;
    private readonly INotificationService _notificationService;
    private readonly IHubContext<RealtimeHub> _hubContext;

    public MomentsController(
        IMomentService momentService,
        IFollowRepository followRepository,
        INotificationService notificationService,
        IHubContext<RealtimeHub> hubContext)
    {
        _momentService = momentService;
        _followRepository = followRepository;
        _notificationService = notificationService;
        _hubContext = hubContext;
    }

    [HttpGet("feed")]
    public async Task<IActionResult> GetFeed([FromQuery] string? cursor, [FromQuery] int limit = 20)
    {
        var userId = GetUserId();
        var moments = await _momentService.GetFeedAsync(userId, cursor, limit);
        
        
        string? nextCursor = null;
        if (moments.Count == limit)
        {
            
            var last = moments.Last();
            nextCursor = last.CreatedAt.ToString("O"); 
        }
        
        return Ok(new { moments, nextCursor });
    }

    [HttpGet("me")]
    public async Task<IActionResult> GetMyMoments([FromQuery] string? cursor, [FromQuery] int limit = 20)
    {
        var userId = GetUserId();
        var moments = await _momentService.GetUserMomentsAsync(userId, cursor, limit);

        string? nextCursor = null;
        if (moments.Count == limit)
        {
            var last = moments.Last();
            nextCursor = last.CreatedAt.ToString("O");
        }

        return Ok(new { moments, nextCursor });
    }

    [HttpPost]
    public async Task<IActionResult> CreateMoment(MomentRequestDto request)
    {
        var userId = GetUserId();
        var response = await _momentService.CreateMomentAsync(userId, request);

        
        var payload = await _momentService.GetMomentBroadcastPayloadAsync(response.MomentId, userId);

        
        
        var followerIds = await _followRepository.GetFollowerIdsAsync(userId);
        var feedGroupNames = new List<string>();
        foreach (var followerId in followerIds)
        {
            feedGroupNames.Add($"feed_{followerId}");
            
            await _notificationService.CreateNotificationAsync(new Notification
            {
                UserId = followerId,
                Title = "New Moment",
                Message = $"{payload?.DisplayName ?? "A spotter"} posted a moment — \"{payload?.Caption ?? payload?.PlaceName}\"",
                Type = "moment",
                RelatedEntityId = response.MomentId
            });
        }

        if (payload != null && feedGroupNames.Count > 0)
        {
            await _hubContext.Clients.Groups(feedGroupNames).SendAsync("momentCreated", payload);
        }

        return Created(string.Empty, response);
    }

    [HttpDelete("{id:guid}")]
    public async Task<IActionResult> DeleteMoment(Guid id)
    {
        var userId = GetUserId();
        await _momentService.DeleteMomentAsync(userId, id);
        return NoContent();
    }

    private Guid GetUserId()
    {
        var userIdString = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
        return Guid.TryParse(userIdString, out var userId) ? userId : Guid.Empty;
    }
}