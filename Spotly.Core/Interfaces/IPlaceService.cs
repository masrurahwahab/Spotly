using System;
using System.Threading.Tasks;
using Spotly.Core.DTOs.Places;

namespace Spotly.Core.Interfaces;

public interface IPlaceService
{
    Task<PlaceResponse> CreatePlaceAsync(CreatePlaceRequest request, Guid userId);
    Task<PlaceResponse> GetPlaceAsync(Guid id, Guid? requesterId = null);
    Task<PlaceResponse> UpdatePlaceAsync(Guid id, UpdatePlaceRequest request, Guid userId, string userRole);
}
