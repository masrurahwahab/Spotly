using System;
using System.Threading.Tasks;
using NetTopologySuite.Geometries;
using Spotly.Core.Entities;

namespace Spotly.Core.Interfaces;

public interface IPlaceRepository
{
    Task<Place?> GetByIdAsync(Guid id);
    Task<Place?> FindDuplicateAsync(string name, Point location, double distanceMeters, double similarityThreshold);
    Task AddAsync(Place place);
    Task UpdateAsync(Place place);
    Task SaveChangesAsync();
}
