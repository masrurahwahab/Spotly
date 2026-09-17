using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Spotly.Core.DTOs;
using Spotly.Core.Interfaces;

namespace Spotly.Api.Controllers;

[ApiController]
[Route("api/collections")]
[Authorize]
public class CollectionsController : ControllerBase
{
    private readonly ICollectionService _collectionService;

    public CollectionsController(ICollectionService collectionService)
    {
        _collectionService = collectionService;
    }

    [HttpGet]
    public async Task<IActionResult> GetCollections()
    {
        var userId = GetUserId();
        var collections = await _collectionService.GetUserCollectionsAsync(userId);
        return Ok(new { collections });
    }

    [HttpPost]
    public async Task<IActionResult> CreateCollection(CollectionRequestDto request)
    {
        var userId = GetUserId();
        var id = await _collectionService.CreateCollectionAsync(userId, request);
        return CreatedAtAction(nameof(GetCollection), new { id }, new { id });
    }

    [HttpGet("{id:guid}")]
    public async Task<IActionResult> GetCollection(Guid id)
    {
        var userId = GetUserId();
        var collection = await _collectionService.GetCollectionDetailsAsync(userId, id);
        if (collection == null) return NotFound();
        return Ok(collection);
    }

    [HttpPost("{id:guid}/places")]
    public async Task<IActionResult> AddPlaceToCollection(Guid id, [FromBody] Guid placeId)
    {
        var userId = GetUserId();
        await _collectionService.AddPlaceToCollectionAsync(userId, id, placeId);
        return Ok();
    }

    [HttpDelete("{id:guid}/places/{placeId:guid}")]
    public async Task<IActionResult> RemovePlaceFromCollection(Guid id, Guid placeId)
    {
        var userId = GetUserId();
        await _collectionService.RemovePlaceFromCollectionAsync(userId, id, placeId);
        return NoContent();
    }

    [HttpDelete("{id:guid}")]
    public async Task<IActionResult> DeleteCollection(Guid id)
    {
        var userId = GetUserId();
        await _collectionService.DeleteCollectionAsync(userId, id);
        return NoContent();
    }

    private Guid GetUserId()
    {
        var userIdString = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
        return Guid.TryParse(userIdString, out var userId) ? userId : Guid.Empty;
    }
}
