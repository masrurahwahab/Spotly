using System;
using Spotly.Core.Entities;

namespace Spotly.Core.Interfaces;

public interface IJwtProvider
{
    (string Token, int ExpiresIn) GenerateAccessToken(User user);
    string GenerateRefreshToken();
    string HashToken(string token);
}
