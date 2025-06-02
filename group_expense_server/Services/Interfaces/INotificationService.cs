using System;

namespace QLCPN.Services.Interfaces;

public interface INotificationService
{
  Task NotifyUserAsync(string userId, string title, string message, string type, string? data);
  Task NotifyGroupAsync(int groupId, string title, string message, string type, string? data, string? excludeUserId);
}
