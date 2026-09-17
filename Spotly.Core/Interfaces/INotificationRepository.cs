using System;
using System.Collections.Generic;
using System.Threading.Tasks;
using Spotly.Core.Entities;

namespace Spotly.Core.Interfaces;

public interface INotificationRepository
{
    Task AddAsync(Notification notification);
    Task<List<Notification>> GetUserNotificationsAsync(Guid userId, int limit);
    Task<Notification?> GetByIdAsync(Guid notificationId);
    Task MarkAsReadAsync(Guid notificationId);
    Task MarkAllAsReadAsync(Guid userId);
    Task<int> GetUnreadCountAsync(Guid userId);
}
