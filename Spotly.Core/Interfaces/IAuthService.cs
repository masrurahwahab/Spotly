using System.Threading.Tasks;
using Spotly.Core.DTOs.Auth;

namespace Spotly.Core.Interfaces;

public interface IAuthService
{
    Task<AuthResponse> RegisterAsync(RegisterRequest request);
    Task<AuthResponse> LoginAsync(LoginRequest request);
    Task<AuthResponse> GoogleLoginAsync(ExternalLoginRequest request);
    Task<AuthResponse> RefreshAsync(RefreshRequest request);
    Task ChangePasswordAsync(Guid userId, string currentPassword, string newPassword);
}
