using System;
using System.Linq;
using System.Threading.Tasks;
using Microsoft.EntityFrameworkCore;
using NetTopologySuite.Geometries;
using Spotly.Core.Entities;
using Spotly.Core.Interfaces;
using Spotly.Infrastructure.Data;

namespace Spotly.Infrastructure.Repositories;

public class PlaceRepository : IPlaceRepository
{
    private readonly AppDbContext _context;

    public PlaceRepository(AppDbContext context)
    {
        _context = context;
    }

    public Task<Place?> GetByIdAsync(Guid id)
    {
        return _context.Places.FirstOrDefaultAsync(p => p.Id == id);
    }

    public Task<Place?> FindDuplicateAsync(string name, Point location, double distanceMeters, double similarityThreshold)
    {
        // Require PostGIS extension and pg_trgm for this query
        // ST_DWithin does geographic distance for geography columns
        // similarity is from pg_trgm
        return _context.Places
            .Where(p => p.Location.IsWithinDistance(location, distanceMeters))
            .Where(p => EF.Functions.TrigramsSimilarity(p.Name, name) > similarityThreshold)
            .FirstOrDefaultAsync();
    }

    public async Task AddAsync(Place place)
    {
        await _context.Places.AddAsync(place);
    }

    public Task UpdateAsync(Place place)
    {
        _context.Places.Update(place);
        return Task.CompletedTask;
    }

    public async Task SaveChangesAsync()
    {
        await _context.SaveChangesAsync();
    }
}
