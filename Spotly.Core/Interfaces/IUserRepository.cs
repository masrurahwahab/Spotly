using System;
using System.Threading.Tasks;
using Spotly.Core.Entities;

namespace Spotly.Core.Interfaces;

public interface IUserRepository
{
    Task<User?> GetByIdAsync(Guid id);
    Task<User?> GetByEmailAsync(string email);
    Task<User?> GetByGoogleIdAsync(string googleId);
    Task<User?> GetByAppleIdAsync(string appleId);
    Task AddAsync(User user);
    Task SaveChangesAsync();
}
