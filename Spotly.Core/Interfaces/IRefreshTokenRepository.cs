using System;
using System.Collections.Generic;
using System.Threading.Tasks;
using Spotly.Core.Entities;

namespace Spotly.Core.Interfaces;

public interface IRefreshTokenRepository
{
    Task<RefreshToken?> GetByTokenHashAsync(string tokenHash);
    Task AddAsync(RefreshToken token);
    Task UpdateAsync(RefreshToken token);
    Task RevokeAllForUserAsync(Guid userId);
    Task SaveChangesAsync();
}
