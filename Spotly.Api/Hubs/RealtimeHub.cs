using System;
using System.Collections.Concurrent;
using System.Collections.Generic;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.SignalR;

namespace Spotly.Api.Hubs;

[Authorize]
public class RealtimeHub : Hub
{
    
    private static readonly ConcurrentDictionary<string, Guid> _connections = new();
  
    public static IReadOnlyCollection<Guid> OnlineUserIds => _connections.Values.ToList();

    public override Task OnConnectedAsync()
    {
        return base.OnConnectedAsync();
    }

    public override async Task OnDisconnectedAsync(Exception? exception)
    {
        if (_connections.TryRemove(Context.ConnectionId, out var userId))
        {
            await Clients.Group($"presence_{userId}").SendAsync("userOffline", userId.ToString());
        }
        await base.OnDisconnectedAsync(exception);
    }

    public async Task JoinPlaceGroup(string placeId)
    {
        await Groups.AddToGroupAsync(Context.ConnectionId, $"space_{placeId}");
    }

    public async Task LeavePlaceGroup(string placeId)
    {
        await Groups.RemoveFromGroupAsync(Context.ConnectionId, $"space_{placeId}");
    }

    public async Task JoinUserFeedGroup(string userId)
    {
        await Groups.AddToGroupAsync(Context.ConnectionId, $"feed_{userId}");
    }

    public async Task LeaveUserFeedGroup(string userId)
    {
        await Groups.RemoveFromGroupAsync(Context.ConnectionId, $"feed_{userId}");
    }

    

    
    public async Task PresenceJoin(string userId)
    {
        if (!Guid.TryParse(userId, out var parsed)) return;

        _connections[Context.ConnectionId] = parsed;
        await Groups.AddToGroupAsync(Context.ConnectionId, $"presence_{parsed}");
        await Clients.Group($"presence_{parsed}").SendAsync("userOnline", parsed.ToString());
    }

    public async Task PresenceSubscribe(string userId)
    {
        if (!Guid.TryParse(userId, out var parsed)) return;
        await Groups.AddToGroupAsync(Context.ConnectionId, $"presence_{parsed}");
    }

    public async Task PresenceUnsubscribe(string userId)
    {
        if (!Guid.TryParse(userId, out var parsed)) return;
        await Groups.RemoveFromGroupAsync(Context.ConnectionId, $"esence_{parsed}");
    }

    public async Task RefreshPresence(string userId)
    {
        if (!Guid.TryParse(userId, out var parsed)) return;
        _connections[Context.ConnectionId] = parsed;
        await Clients.Group($"presence_{parsed}").SendAsync("userOnline", parsed.ToString());
    }
}