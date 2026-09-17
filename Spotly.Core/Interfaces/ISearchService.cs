using System.Collections.Generic;
using System.Threading.Tasks;
using Spotly.Core.DTOs;

namespace Spotly.Core.Interfaces;

public interface ISearchService
{
    Task<SearchResponseDto> SearchAsync(string? q, double? lat, double? lng, double? radiusKm, string? category, string? tagsCsv, string? cursor, int limit);
}
