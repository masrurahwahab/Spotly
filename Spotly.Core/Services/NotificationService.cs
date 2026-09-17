using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Spotly.Core.DTOs;
using Spotly.Core.Entities;
using Spotly.Core.Interfaces;

namespace Spotly.Core.Services;

public class NotificationService : INotificationService
{
    private readonly INotificationRepository _notificationRepo;

    public NotificationService(INotificationRepository notificationRepo)
    {
        _notificationRepo = notificationRepo;
    }

    public async Task<List<object>> GetNotificationsAsync(Guid userId, int limit)
    {
        var notifications = await _notificationRepo.GetUserNotificationsAsync(userId, limit);
        return notifications.Select(n => (object)new
        {
            n.Id,
            n.Title,
            n.Message,
            n.Type,
            n.IsRead,
            Time = FormatTime(n.CreatedAt)
        }).ToList();
    }

    public async Task CreateNotificationAsync(Notification notification)
    {
        await _notificationRepo.AddAsync(notification);
    }

    public async Task MarkAsReadAsync(Guid userId, Guid notificationId)
    {
        var notification = await _notificationRepo.GetByIdAsync(notificationId);
        if (notification == null || notification.UserId != userId) return;
        await _notificationRepo.MarkAsReadAsync(notificationId);
    }

    public async Task MarkAllAsReadAsync(Guid userId) =>
        await _notificationRepo.MarkAllAsReadAsync(userId);

    public async Task<int> GetUnreadCountAsync(Guid userId) =>
        await _notificationRepo.GetUnreadCountAsync(userId);

    private string FormatTime(DateTime createdAt)
    {
        var diff = DateTime.UtcNow - createdAt;
        if (diff.TotalMinutes < 60) return $"{(int)diff.TotalMinutes}m ago";
        if (diff.TotalHours < 24) return $"{(int)diff.TotalHours}h ago";
        return $"{(int)diff.TotalDays}d ago";
    }
}
