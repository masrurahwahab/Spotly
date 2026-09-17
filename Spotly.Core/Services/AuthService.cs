using System;
using System.Threading.Tasks;
using Google.Apis.Auth;
using Microsoft.Extensions.Configuration;
using Spotly.Core.DTOs.Auth;
using Spotly.Core.Entities;
using Spotly.Core.Exceptions;
using Spotly.Core.Interfaces;

namespace Spotly.Core.Services;

public class AuthService : IAuthService
{
    private readonly IUserRepository _userRepository;
    private readonly IRefreshTokenRepository _refreshTokenRepository;
    private readonly IPasswordHasher _passwordHasher;
    private readonly IJwtProvider _jwtProvider;
    private readonly IConfiguration _configuration;

    public AuthService(
        IUserRepository userRepository,
        IRefreshTokenRepository refreshTokenRepository,
        IPasswordHasher passwordHasher,
        IJwtProvider jwtProvider,
        IConfiguration configuration)
    {
        _userRepository = userRepository;
        _refreshTokenRepository = refreshTokenRepository;
        _passwordHasher = passwordHasher;
        _jwtProvider = jwtProvider;
        _configuration = configuration;
    }

    public async Task<AuthResponse> RegisterAsync(RegisterRequest request)
    {
        var existingUser = await _userRepository.GetByEmailAsync(request.Email);
        if (existingUser != null)
        {
            throw new ConflictException("Email already in use");
        }

        var user = new User
        {
            Email = request.Email,
            DisplayName = request.DisplayName,
            PasswordHash = _passwordHasher.HashPassword(request.Password)
        };

        await _userRepository.AddAsync(user);
        await _userRepository.SaveChangesAsync();

        return await GenerateAuthResponseAsync(user);
    }

    public async Task<AuthResponse> LoginAsync(LoginRequest request)
    {
        var user = await _userRepository.GetByEmailAsync(request.Email);
        if (user == null || !_passwordHasher.VerifyPassword(request.Password, user.PasswordHash))
        {
            throw new UnauthorizedException("Invalid email or password");
        }

        return await GenerateAuthResponseAsync(user);
    }

    public async Task<AuthResponse> GoogleLoginAsync(ExternalLoginRequest request)
    {
        GoogleJsonWebSignature.Payload payload;
        try
        {
            payload = await GoogleJsonWebSignature.ValidateAsync(request.IdToken, new GoogleJsonWebSignature.ValidationSettings
            {
                Audience = new[] { _configuration["Authentication:Google:ClientId"] }
            });
        }
        catch (Exception)
        {
            throw new UnauthorizedException("Invalid Google token");
        }

        var user = await _userRepository.GetByGoogleIdAsync(payload.Subject);
        if (user == null)
        {
            user = await _userRepository.GetByEmailAsync(payload.Email);
            if (user == null)
            {
                user = new User
                {
                    Email = payload.Email,
                    DisplayName = payload.Name ?? request.DisplayName ?? payload.Email,
                    GoogleId = payload.Subject,
                    PasswordHash = string.Empty
                };
                await _userRepository.AddAsync(user);
            }
            else
            {
                user.GoogleId = payload.Subject;
            }
            await _userRepository.SaveChangesAsync();
        }

        return await GenerateAuthResponseAsync(user);
    }

<<<<<<< HEAD
=======
    public Task<AuthResponse> AppleLoginAsync(ExternalLoginRequest request)
    {
       
        throw new NotImplementedException("Apple authentication verification is not yet implemented.");
    }

>>>>>>> f75efdc4971c21d83d1e11fb915c235051d3bd78
    public async Task<AuthResponse> RefreshAsync(RefreshRequest request)
    {
        var hashedToken = _jwtProvider.HashToken(request.RefreshToken);
        var storedToken = await _refreshTokenRepository.GetByTokenHashAsync(hashedToken);

        if (storedToken == null)
        {
            throw new UnauthorizedException("Invalid refresh token");
        }

        if (storedToken.RevokedAt != null || storedToken.IsExpired)
        {
            
            await _refreshTokenRepository.RevokeAllForUserAsync(storedToken.UserId);
            await _refreshTokenRepository.SaveChangesAsync();
            throw new UnauthorizedException("Invalid refresh token");
        }

<<<<<<< HEAD
        
=======
       
>>>>>>> f75efdc4971c21d83d1e11fb915c235051d3bd78
        storedToken.RevokedAt = DateTime.UtcNow;
        await _refreshTokenRepository.UpdateAsync(storedToken);

        var user = await _userRepository.GetByIdAsync(storedToken.UserId);
        if (user == null)
        {
            throw new UnauthorizedException("User not found");
        }
 
        return await GenerateAuthResponseAsync(user);
    }

    public async Task ChangePasswordAsync(Guid userId, string currentPassword, string newPassword)
    {
        var user = await _userRepository.GetByIdAsync(userId);
        if (user == null)
        {
            throw new UnauthorizedException("User not found");
        }

        if (string.IsNullOrWhiteSpace(newPassword))
        {
            throw new ConflictException("New password cannot be empty");
        }

        if (!string.IsNullOrEmpty(user.PasswordHash) && !_passwordHasher.VerifyPassword(currentPassword, user.PasswordHash))
        {
            throw new UnauthorizedException("Current password is incorrect");
        }

        user.PasswordHash = _passwordHasher.HashPassword(newPassword);
        await _userRepository.SaveChangesAsync();
    }

    private async Task<AuthResponse> GenerateAuthResponseAsync(User user)
    {
        var (accessToken, expiresIn) = _jwtProvider.GenerateAccessToken(user);
        var refreshTokenStr = _jwtProvider.GenerateRefreshToken();
        var hashedRefreshToken = _jwtProvider.HashToken(refreshTokenStr);

        var refreshToken = new RefreshToken
        {
            UserId = user.Id,
            TokenHash = hashedRefreshToken,
            ExpiresAt = DateTime.UtcNow.AddDays(7)
        };

        await _refreshTokenRepository.AddAsync(refreshToken);
        await _refreshTokenRepository.SaveChangesAsync();

        return new AuthResponse
        {
            UserId = user.Id,
            AccessToken = accessToken,
            RefreshToken = refreshTokenStr,
            ExpiresIn = expiresIn,
            Role = user.Role
        };
    }
}
