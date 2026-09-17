using System;
using System.Globalization;
using System.Net.Http;
using System.Text.Json;
using System.Threading.Tasks;
using Microsoft.Extensions.Configuration;
using Spotly.Core.Interfaces;

namespace Spotly.Infrastructure.Services;

public class MapboxGeocodingService : IGeocodingService
{
    private readonly HttpClient _httpClient;
    private readonly string? _secretToken;

    public MapboxGeocodingService(HttpClient httpClient, IConfiguration configuration)
    {
        _httpClient = httpClient;
        _secretToken = configuration["Mapbox:SecretToken"];
    }

    public async Task<GeocodeResultDto?> GeocodeAddressAsync(string address)
    {
        if (string.IsNullOrEmpty(_secretToken))
        {
            throw new InvalidOperationException("Mapbox:SecretToken is not configured.");
        }

        var encodedAddress = Uri.EscapeDataString(address);
        var url = $"https://api.mapbox.com/geocoding/v5/mapbox.places/{encodedAddress}.json?access_token={_secretToken}&limit=1";

        try
        {
            var response = await _httpClient.GetAsync(url);
            if (!response.IsSuccessStatusCode)
            {
                return null;
            }

            var content = await response.Content.ReadAsStringAsync();
            using var json = JsonDocument.Parse(content);

            if (!json.RootElement.TryGetProperty("features", out var features) || features.GetArrayLength() == 0)
            {
                return null;
            }

            var firstFeature = features[0];

            if (!firstFeature.TryGetProperty("geometry", out var geometry) ||
                !geometry.TryGetProperty("coordinates", out var coords) ||
                coords.GetArrayLength() < 2)
            {
                return null;
            }

            double lng = coords[0].GetDouble();
            double lat = coords[1].GetDouble();

            string formattedAddress = string.Empty;
            if (firstFeature.TryGetProperty("place_name", out var placeName))
            {
                formattedAddress = placeName.GetString() ?? string.Empty;
            }

            return new GeocodeResultDto
            {
                Lat = lat,
                Lng = lng,
                FormattedAddress = formattedAddress
            };
        }
        catch (Exception)
        {
            return null;
        }
    }

    public async Task<GeocodeResultDto?> ReverseGeocodeAsync(double lat, double lng)
    {
        if (string.IsNullOrEmpty(_secretToken))
        {
            throw new InvalidOperationException("Mapbox:SecretToken is not configured.");
        }

        var url = $"https://api.mapbox.com/geocoding/v5/mapbox.places/{lng.ToString(CultureInfo.InvariantCulture)},{lat.ToString(CultureInfo.InvariantCulture)}.json?access_token={_secretToken}&limit=1";

        try
        {
            var response = await _httpClient.GetAsync(url);
            if (!response.IsSuccessStatusCode)
            {
                return null;
            }

            var content = await response.Content.ReadAsStringAsync();
            using var json = JsonDocument.Parse(content);

            if (!json.RootElement.TryGetProperty("features", out var features) || features.GetArrayLength() == 0)
            {
                return null;
            }

            var firstFeature = features[0];

            string formattedAddress = string.Empty;
            if (firstFeature.TryGetProperty("place_name", out var placeName))
            {
                formattedAddress = placeName.GetString() ?? string.Empty;
            }

            return new GeocodeResultDto
            {
                Lat = lat,
                Lng = lng,
                FormattedAddress = formattedAddress
            };
        }
        catch (Exception)
        {
            return null;
        }
    }
}
