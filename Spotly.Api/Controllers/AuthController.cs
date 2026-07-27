using System.Threading.Tasks;
using Microsoft.AspNetCore.Mvc;
using Spotly.Core.DTOs.Auth;
using Spotly.Core.Interfaces;

namespace Spotly.Api.Controllers;

[ApiController]
[Route("api/auth")]
public class AuthController : ControllerBase
{
    private readonly IAuthService _authService;

    public AuthController(IAuthService authService)
    {
        _authService = authService;
    }

    [HttpPost("register")]
    public async Task<IActionResult> Register(RegisterRequest request)
    {
        var response = await _authService.RegisterAsync(request);
        return StatusCode(201, response);
    }

    [HttpPost("login")]
    public async Task<IActionResult> Login(LoginRequest request)
    {
        var response = await _authService.LoginAsync(request);
        return Ok(response);
    }

    [HttpPost("google")]
    public async Task<IActionResult> GoogleLogin(ExternalLoginRequest request)
    {
        var response = await _authService.GoogleLoginAsync(request);
        return Ok(response);
    }

    [HttpPost("apple")]
    public async Task<IActionResult> AppleLogin(ExternalLoginRequest request)
    {
        var response = await _authService.AppleLoginAsync(request);
        return Ok(response);
    }

    [HttpPost("refresh")]
    public async Task<IActionResult> Refresh(RefreshRequest request)
    {
        var response = await _authService.RefreshAsync(request);
        return Ok(response);
    }
}
