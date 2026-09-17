using System;
using System.Collections.Generic;
using System.Threading.Tasks;
using Spotly.Core.DTOs;
using Spotly.Core.Entities;
using Spotly.Core.Exceptions;
using Spotly.Core.Interfaces;

namespace Spotly.Core.Services;

public class MomentService : IMomentService
{
    private readonly IMomentRepository _momentRepo;
    private readonly IPlaceRepository _placeRepo;
    private readonly IMediaRepository _mediaRepo;

    public MomentService(IMomentRepository momentRepo, IPlaceRepository placeRepo, IMediaRepository mediaRepo)
    {
        _momentRepo = momentRepo;
        _placeRepo = placeRepo;
        _mediaRepo = mediaRepo;
    }

    public async Task<MomentResponseDto> CreateMomentAsync(Guid userId, MomentRequestDto request)
    {
        var place = await _placeRepo.GetByIdAsync(request.PlaceId);
        if (place == null)
        {
            throw new NotFoundException("Place not found");
        }

        var media = await _mediaRepo.GetByIdAsync(request.MediaAssetId);
        if (media == null || media.OwnerId != userId)
        {
            throw new NotFoundException("Media asset not found or unauthorized");
        }

        var moment = new Moment
        {
            UserId = userId,
            PlaceId = request.PlaceId,
            MediaAssetId = request.MediaAssetId,
            Caption = request.Caption
        };

        await _momentRepo.AddAsync(moment);

        return new MomentResponseDto
        {
            MomentId = moment.Id
        };
    }

    public async Task<List<MomentListDto>> GetFeedAsync(Guid requesterId, string? cursor, int limit)
    {
        return await _momentRepo.GetFeedAsync(requesterId, cursor, limit);
    }

    public async Task<List<MomentListDto>> GetPlaceMomentsAsync(Guid placeId, string? cursor, int limit)
    {
        return await _momentRepo.GetPlaceMomentsAsync(placeId, cursor, limit);
    }

    public async Task<List<MomentListDto>> GetUserMomentsAsync(Guid userId, string? cursor, int limit)
    {
        return await _momentRepo.GetUserMomentsAsync(userId, cursor, limit);
    }

    public async Task DeleteMomentAsync(Guid userId, Guid momentId)
    {
        var moment = await _momentRepo.GetByIdAsync(momentId);
        if (moment == null)
        {
            throw new NotFoundException("Moment not found");
        }

        if (moment.UserId != userId)
        {
            throw new ForbiddenException("You cannot delete this moment");
        }

        await _momentRepo.DeleteAsync(moment);
    }

    public async Task<MomentListDto?> GetMomentBroadcastPayloadAsync(Guid momentId, Guid requesterId)
    {
        return await _momentRepo.GetMomentPayloadAsync(momentId, requesterId);
    }
}