using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Microsoft.EntityFrameworkCore;
using Npgsql;
using Spotly.Core.DTOs;
using Spotly.Core.Helpers;

namespace Spotly.Infrastructure.Repositories;

public partial class PlaceRepository
{
    public async Task<List<MapPinDto>> GetMapPinsAsync(double swLat, double swLng, double neLat, double neLng, string? category, Guid? visitedByUserId = null, Guid? requesterId = null)
    {
        var sql = @"            SELECT 
                p.""Id"" AS ""PlaceId"", 
                p.""Name"", 
                ST_Y(p.""Location"":geometry) AS ""Lat"", 
                ST_X(p.""Location"":geometry) AS ""Lng"", 
                p.""Category"", 
                p.""AvgRating"", 
                p.""CreatedBy"", 
                (SELECT m.""FileKey"" FROM ""MediaAssets"" m 
                  WHERE m.""PlaceId"" = p.""Id""
                  ORDER BY m.""CreatedAt"" DESC 
                  LIMIT 1) AS ""ThumbnailKey"" 
            FROM ""Places"" p
        ";

        if (visitedByUserId.HasValue)
        {
            sql += "JOIN \"VisitedPlaces\" v ON p.\"Id\" = v.\"PlaceId\" AND v.\"UserId\" = @userId ";
        }
        
        sql += @"WHERE ST_Within(p.""Location"":geometry, ST_MakeEnvelope(@swLng, @swLat, @neLng, @neLat, 4326)) ";
        
        var parameters = new List<NpgsqlParameter>
        {
            new("swLng", swLng),
            new("swLat", swLat),
            new("neLng", neLng),
            new("neLat", neLat)
        };

        if (visitedByUserId.HasValue)
        {
            parameters.Add(new("userId", visitedByUserId.Value));
        }

        if (!string.IsNullOrEmpty(category))
        {
            sql += "AND p.\"Category\" = @cat";
            parameters.Add(new("cat", category));
        }

        sql += " LIMIT 500";

        var raw = await _context.Database.SqlQueryRaw<MapPinRawDto>(sql, parameters.ToArray()).ToListAsync();

        return raw.Select(r => new MapPinDto
        {
            PlaceId = r.PlaceId,
            Name = r.Name,
            Lat = r.Lat,
            Lng = r.Lng,
            Category = r.Category,
            AvgRating = r.AvgRating,
            ThumbnailUrl = MediaUrl.Resolve(_cdnBaseUrl, r.ThumbnailKey),
            IsCreatedByMe = requesterId.HasValue && r.CreatedBy == requesterId.Value
        }).ToList();
    }

    private class MapPinRawDto
    {
        public Guid PlaceId { get; set; }
        public string Name { get; set; } = string.Empty;
        public double Lat { get; set; }
        public double Lng { get; set; }
        public string Category { get; set; } = string.Empty;
        public decimal AvgRating { get; set; }
        public Guid CreatedBy { get; set; }
        public string? ThumbnailKey { get; set; }
    }

    public async Task<SearchResponseDto> SearchPlacesAsync(string? query, double? lat, double? lng, double? radiusKm, string? category, List<string>? tags, string? cursor, int limit)
    {
        var parameters = new List<NpgsqlParameter>();
        
        string selectSql = @"            SELECT 
                p.""Id"" AS ""PlaceId"", 
                p.""Name"", 
                p.""Category"", 
                p.""AvgRating"", 
                p.""Tags"", 
                (SELECT m.""FileKey"" FROM ""MediaAssets"" m 
                  WHERE m.""PlaceId"" = p.""Id""
                  ORDER BY m.""CreatedAt"" DESC 
                  LIMIT 1) AS ""ThumbnailKey"", 
        ";

        string fromSql = @"FROM ""Places"" p ";
        string whereSql = "WHERE 1=1 ";

        
        if (lat.HasValue && lng.HasValue && radiusKm.HasValue)
        {
            double radiusMeters = radiusKm.Value * 1000;
            selectSql += $", (ST_Distance(p.\"Location\", ST_SetSRID(ST_MakePoint(@lng, @lat), 4326)) / 1000.0) AS \"DistanceKm\"";
            whereSql += $"AND ST_DWithin(p.\"Location\", ST_SetSRID(ST_MakePoint(@lng, @lat), 4326), @radiusMeters)";
            
            parameters.Add(new("lng", lng.Value));
            parameters.Add(new("lat", lat.Value));
            parameters.Add(new("radiusMeters", radiusMeters));
        }
        else
        {
            selectSql += ", NULL AS \"DistanceKm\"";
        }

        if (!string.IsNullOrEmpty(category))
        {
            whereSql += "AND p.\"Category\" = @category ";
            parameters.Add(new("category", category));
        }

        
        bool hasSearch = !string.IsNullOrEmpty(query);
        bool hasGeo = lat.HasValue && lng.HasValue && radiusKm.HasValue;
        bool hasTags = tags != null && tags.Any();

        if (hasSearch)
        {
            parameters.Add(new("query", query));
            
            whereSql += "AND (p.\"SearchVector\" @@ plainto_tsquery('english', @query) OR similarity(p.\"Name\", @query) > 0.1)";
        }

        if (hasTags)
        {
            parameters.Add(new NpgsqlParameter("tags", NpgsqlTypes.NpgsqlDbType.Array | NpgsqlTypes.NpgsqlDbType.Text) { Value = tags!.ToArray() });
        }

        
        string textScoreExpr = hasSearch ? "ts_rank(p.\"SearchVector\", plainto_tsquery('english', @query)) + similarity(p.\"Name\", @query)" : ".0";
        string tagScoreExpr = hasTags ? "(SELECT COALESCE(array_length(ARRAY(SELECT UNNEST(p.\"Tags\") INTERSECT SELECT UNNEST(@tags)), 1), 0)::float / COALESCE(array_length(@tags, 1), 1))" : ".0";
        string geoScoreExpr = hasGeo ? "1.0 - LEAST(ST_Distance(p.\"Location\", ST_SetSRID(ST_MakePoint(@lng, @lat), 4326)) / @radiusMeters, 1.0)" : ".0";

        double textWeight = hasSearch ? (hasGeo ? 0.5 : 0.7) : 0.0;
        double tagWeight = hasTags ? 0.3 : 0.0;
        double geoWeight = hasGeo ? (hasSearch ? 0.2 : 1.0) : 0.0;

        
        if (textWeight == 0 && tagWeight == 0 && geoWeight == 0)
        {
            selectSql += ", 0.0 AS \"MatchScore\"";
        }
        else
        {
            selectSql += $", ({textWeight} * {textScoreExpr} + {tagWeight} * {tagScoreExpr} + {geoWeight} * {geoScoreExpr}) AS \"MatchScore\"";
        }

        
        

        
        double? cursorScore = null;
        Guid? cursorId = null;
        if (!string.IsNullOrEmpty(cursor))
        {
            try
            {
                var decoded = System.Text.Encoding.UTF8.GetString(Convert.FromBase64String(cursor));
                var parts = decoded.Split('|');
                if (parts.Length == 2)
                {
                    cursorScore = double.Parse(parts[0], System.Globalization.CultureInfo.InvariantCulture);
                    cursorId = Guid.Parse(parts[1]);
                }
            }
            catch { }
        }

        string fullSql = $@"            SELECT * FROM (
                {selectSql} {fromSql} {whereSql}
            ) as Results
        ";

        if (cursorScore.HasValue && cursorId.HasValue)
        {
            fullSql += "WHERE (\"MatchScore\" < @cursorScore OR (\"MatchScore\" = @cursorScore AND \"PlaceId\" > @cursorId)) ";
            parameters.Add(new("cursorScore", cursorScore.Value));
            parameters.Add(new("cursorId", cursorId.Value));
        }

        if (textWeight > 0 || tagWeight > 0 || geoWeight > 0)
            fullSql += "ORDER BY \"MatchScore\" DESC, \"PlaceId\" ASC ";
        else
            fullSql += "ORDER BY \"PlaceId\" ASC "; 

        fullSql += $"LIMIT {limit}";

        
        string countSql = $@"SELECT COUNT(*) FROM ( {selectSql} {fromSql} {whereSql} ) as CountResults";
        var totalCount = await _context.Database.SqlQueryRaw<long>(countSql, parameters.ToArray()).SingleOrDefaultAsync();

        var results = await _context.Database.SqlQueryRaw<SearchResultDbDto>(fullSql, parameters.ToArray()).ToListAsync();

        var dtos = results.Select(r => new SearchResultDto
        {
            PlaceId = r.PlaceId,
            Name = r.Name,
            Category = r.Category,
            DistanceKm = r.DistanceKm,
            MatchScore = r.MatchScore,
            AvgRating = r.AvgRating,
            ThumbnailUrl = MediaUrl.Resolve(_cdnBaseUrl, r.ThumbnailKey),
            VibeTags = r.Tags
        }).ToList();

        string? nextCursor = null;
        if (dtos.Count == limit)
        {
            var last = dtos.Last();
            var cursorStr = $"{last.MatchScore.ToString(System.Globalization.CultureInfo.InvariantCulture)}|{last.PlaceId}";
            nextCursor = Convert.ToBase64String(System.Text.Encoding.UTF8.GetBytes(cursorStr));
        }

        return new SearchResponseDto
        {
            Results = dtos,
            NextCursor = nextCursor,
            TotalCount = (int)totalCount
        };
    }
}

public class SearchResultDbDto
{
    public Guid PlaceId { get; set; }
    public string Name { get; set; } = string.Empty;
    public string Category { get; set; } = string.Empty;
    public double? DistanceKm { get; set; }
    public double MatchScore { get; set; }
    public decimal AvgRating { get; set; }
    public string? ThumbnailKey { get; set; }
    public List<string> Tags { get; set; } = new();
}
