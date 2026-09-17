using System;
using System.Collections.Generic;
using System.Threading.Tasks;
using Spotly.Core.Entities;

namespace Spotly.Core.Interfaces;

public interface IMediaRepository
{
    Task AddAsync(MediaAsset mediaAsset);
    Task<MediaAsset?> GetByIdAsync(Guid id);
    Task DeleteAsync(MediaAsset mediaAsset);
    Task<IEnumerable<MediaAsset>> GetOrphanedAssetsAsync(TimeSpan olderThan);
    Task SaveChangesAsync();
}
