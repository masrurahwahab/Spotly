using System;
using System.Collections.Generic;
using System.Threading.Tasks;
using Spotly.Core.DTOs;
using Spotly.Core.Interfaces;

namespace Spotly.Core.Services;

public class HomeService : IHomeService
{
    private readonly IPlaceRepository _placeRepo;
    private readonly IMomentRepository _momentRepo;

    public HomeService(IPlaceRepository placeRepo, IMomentRepository momentRepo)
    {
        _placeRepo = placeRepo;
        _momentRepo = momentRepo;
    }

    public async Task<HomeFeedDto> GetHomeFeedAsync(Guid? requesterId)
    {
        var vibes = await _placeRepo.GetPopularVibesAsync(6);
        var trending = await _placeRepo.GetTrendingPlacesAsync(requesterId, 10);

        var activity = new List<MomentListDto>();
        if (requesterId.HasValue)
        {
            activity = await _momentRepo.GetFeedAsync(requesterId.Value, null, 10);
        }

        return new HomeFeedDto
        {
            Vibes = vibes,
            Activity = activity,
            Trending = trending
        };
    }
}