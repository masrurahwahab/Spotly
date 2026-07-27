using System;
using System.Threading.Tasks;
using Microsoft.EntityFrameworkCore;
using Spotly.Core.Entities;
using Spotly.Core.Interfaces;
using Spotly.Infrastructure.Data;

namespace Spotly.Infrastructure.Repositories;

public class UserRepository : IUserRepository
{
    private readonly AppDbContext _context;

    public UserRepository(AppDbContext context)
    {
        _context = context;
    }

    public Task<User?> GetByIdAsync(Guid id)
    {
        return _context.Users.FirstOrDefaultAsync(u => u.Id == id);
    }

    public Task<User?> GetByEmailAsync(string email)
    {
        return _context.Users.FirstOrDefaultAsync(u => u.Email == email);
    }

    public Task<User?> GetByGoogleIdAsync(string googleId)
    {
        return _context.Users.FirstOrDefaultAsync(u => u.GoogleId == googleId);
    }

    public Task<User?> GetByAppleIdAsync(string appleId)
    {
        return _context.Users.FirstOrDefaultAsync(u => u.AppleId == appleId);
    }

    public async Task AddAsync(User user)
    {
        await _context.Users.AddAsync(user);
    }

    public async Task SaveChangesAsync()
    {
        await _context.SaveChangesAsync();
    }
}
