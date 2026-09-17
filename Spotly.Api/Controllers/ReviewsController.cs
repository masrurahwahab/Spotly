using System;
using System.Security.Claims;
using System.Threading.Tasks;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.SignalR;
using Spotly.Api.Hubs;
using Spotly.Core.DTOs;
using Spotly.Core.Interfaces;

namespace Spotly.Api.Controllers;

[ApiController]
[Route("api/places/{placeId:guid}/reviews")]
[Authorize]
public class ReviewsController : ControllerBase
{
    private readonly IReviewService _reviewService;
    private readonly IHubContext<RealtimeHub> _hubContext;

    public ReviewsController(IReviewService reviewService, IHubContext<RealtimeHub> hubContext)
    {
        _reviewService = reviewService;
        _hubContext = hubContext;
    }

    [HttpPost]
    public async Task<IActionResult> CreateReview(Guid placeId, ReviewRequestDto request)
    {
        var userId = GetUserId();
        var response = await _reviewService.AddReviewAsync(userId, placeId, request);

        
        await _hubContext.Clients.Group($"space_{placeId}").SendAsync("reviewCreated", response);
        await _hubContext.Clients.All.SendAsync("reviewCreated", response);

        return Created(string.Empty, response);
    }

    [HttpGet]
    [AllowAnonymous]
    public async Task<IActionResult> GetReviews(Guid placeId, [FromQuery] string? cursor, [FromQuery] int limit = 20)
    {
        var reviews = await _reviewService.GetPlaceReviewsAsync(placeId, cursor, limit);
        return Ok(reviews);
    }

    [HttpDelete("{reviewId:guid}")]
    public async Task<IActionResult> DeleteReview(Guid placeId, Guid reviewId)
    {
        var userId = GetUserId();
        await _reviewService.DeleteReviewAsync(userId, reviewId);
        return NoContent();
    }

    private Guid GetUserId()
    {
        var userIdString = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
        return Guid.TryParse(userIdString, out var userId) ? userId : Guid.Empty;
    }
}
