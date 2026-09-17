using System;
using System.Threading;
using System.Threading.Tasks;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;
using Spotly.Core.Interfaces;

namespace Spotly.Infrastructure.Services;

public class MediaCleanupService : BackgroundService
{
    private readonly IServiceProvider _serviceProvider;
    private readonly ILogger<MediaCleanupService> _logger;

    public MediaCleanupService(IServiceProvider serviceProvider, ILogger<MediaCleanupService> logger)
    {
        _serviceProvider = serviceProvider;
        _logger = logger;
    }

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        while (!stoppingToken.IsCancellationRequested)
        {
            _logger.LogInformation("Media Cleanup Service running at: {time}", DateTimeOffset.Now);

            try
            {
                using var scope = _serviceProvider.CreateScope();
                var mediaRepository = scope.ServiceProvider.GetRequiredService<IMediaRepository>();
                var objectStorageService = scope.ServiceProvider.GetRequiredService<IObjectStorageService>();

                
                var orphans = await mediaRepository.GetOrphanedAssetsAsync(TimeSpan.FromHours(24));

                foreach (var asset in orphans)
                {
                    _logger.LogInformation("Deleting orphaned media asset: {assetId} (Key: {fileKey})", asset.Id, asset.FileKey);
                    
                    try 
                    {
                        await objectStorageService.DeleteObjectAsync(asset.FileKey);
                        await mediaRepository.DeleteAsync(asset);
                    }
                    catch (Exception ex)
                    {
                        _logger.LogError(ex, "Error deleting orphaned asset {assetId}", asset.Id);
                    }
                }

                await mediaRepository.SaveChangesAsync();
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Error occurred executing media cleanup job.");
            }

            
            await Task.Delay(TimeSpan.FromHours(1), stoppingToken);
        }
    }
}
