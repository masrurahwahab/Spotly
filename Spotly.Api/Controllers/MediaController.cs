using System.Threading.Tasks;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;
using Spotly.Core.DTOs.Media;
using Spotly.Core.Interfaces;
using System.Security.Claims;

namespace Spotly.Api.Controllers;

[ApiController]
[Route("api/media")]
public class MediaController : ControllerBase
{
    private readonly IMediaService _mediaService;

    public MediaController(IMediaService mediaService)
    {
        _mediaService = mediaService;
    }

    [HttpPost("presign")]
    [Authorize]
    [EnableRateLimiting("media_presign")]
    public async Task<IActionResult> Presign(PresignRequest request)
    {
        var userId = Guid.Parse(User.FindFirstValue(ClaimTypes.NameIdentifier)!);
        var response = await _mediaService.PresignUploadAsync(userId, request);
        return Created("", response);
    }

    [HttpPost("{mediaAssetId}/confirm")]
    [Authorize]
    public async Task<IActionResult> Confirm(Guid mediaAssetId, ConfirmRequest request)
    {
        var userId = Guid.Parse(User.FindFirstValue(ClaimTypes.NameIdentifier)!);
        var publicUrl = await _mediaService.ConfirmUploadAsync(userId, mediaAssetId, request.PlaceId);
        return Ok(new { publicUrl });
    }

    // Upload a media file directly through the API. This avoids cross-origin
    // mixed-content / CORS problems that happen when a web app PUTs a presigned
    // URL over a different scheme or host (e.g. https frontend -> http MinIO).
    [HttpPost("upload")]
    [Authorize]
    [RequestSizeLimit(12 * 1024 * 1024)]
    public async Task<IActionResult> Upload(IFormFile file)
    {
        if (file == null || file.Length == 0)
        {
            return BadRequest(new { error = "File is required" });
        }

        var userId = Guid.Parse(User.FindFirstValue(ClaimTypes.NameIdentifier)!);
        using var ms = new MemoryStream();
        await file.CopyToAsync(ms);

        var response = await _mediaService.UploadAsync(userId, file.ContentType, ms.ToArray());
        return Created("", response);
    }

    // Download a media object through the API (same-origin HTTPS proxy).
    // This makes images load on the web even when the object store is a local
    // HTTP-only service (MinIO) and avoids CORS/mixed-content blocks.
    [HttpGet("file/{**fileKey}")]
    [AllowAnonymous]
    [ResponseCache(Duration = 3600)]
    public async Task<IActionResult> GetFile(string fileKey)
    {
        var result = await _mediaService.GetFileAsync(fileKey);
        if (result == null)
        {
            return NotFound();
        }

        return File(result.Stream, result.ContentType);
    }
}

