namespace Spotly.Core.DTOs.Places;

public class CreatePlaceRequest
{
    public string Name { get; set; } = string.Empty;
    public string Category { get; set; } = string.Empty;
    public string? Description { get; set; }
    public string? Address { get; set; }
    public List<string> Tags { get; set; } = new();
    public double Lat { get; set; }
    public double Lng { get; set; }
}
