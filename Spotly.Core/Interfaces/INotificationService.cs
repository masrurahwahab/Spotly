using System;
using System.Collections.Generic;
using System.Threading.Tasks;
using Spotly.Core.Entities;

namespace Spotly.Core.Interfaces;

public interface INotificationService
{
    Task<List<object>> GetNotificationsAsync(Guid userId, int limit);
    Task CreateNotificationAsync(Notification notification);
    Task MarkAsReadAsync(Guid userId, Guid notificationId);
    Task MarkAllAsReadAsync(Guid userId);
    Task<int> GetUnreadCountAsync(Guid userId);
}
