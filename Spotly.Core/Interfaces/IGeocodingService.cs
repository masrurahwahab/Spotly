using System.Threading.Tasks;

namespace Spotly.Core.Interfaces;

public class GeocodeResultDto
{
    public double Lat { get; set; }
    public double Lng { get; set; }
    public string FormattedAddress { get; set; } = string.Empty;
}

public interface IGeocodingService
{
    Task<GeocodeResultDto?> GeocodeAddressAsync(string address);
    Task<GeocodeResultDto?> ReverseGeocodeAsync(double lat, double lng);
}
