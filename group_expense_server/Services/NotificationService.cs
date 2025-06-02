using System;
using Microsoft.EntityFrameworkCore;
using QLCPN.Data;
using QLCPN.DTOs;
using QLCPN.Models;
using QLCPN.Services.Interfaces;

namespace QLCPN.Services;

public class NotificationService : INotificationService
{
  private readonly GroupExpenseManagementContext _dbContext;
  private readonly FcmService _fcmService;

  public NotificationService(GroupExpenseManagementContext dbContext, FcmService fcmService)
  {
    _dbContext = dbContext;
    _fcmService = fcmService;
  }
  public async Task NotifyUserAsync(string userId, string title, string message, string type, string? data)
  {
    var user = await _dbContext.Users.FirstOrDefaultAsync(u => u.Id == userId);
    if (user == null || string.IsNullOrEmpty(user.DeviceToken)) return;

    await _fcmService.SendNotificationAsync(
      user.DeviceToken,
      title,
      message,
      new Dictionary<string, string>
        {
            { "type", type },
            { "data", data ?? "" }
        }
    );

    // Lưu notification vào database
    var notification = new Notification
    {
      UserId = userId,
      Title = title,
      Message = message,
      Type = type,
      Data = data,
      CreatedAt = DateTime.UtcNow,
      IsRead = false
    };

    _dbContext.Notifications.Add(notification);
    await _dbContext.SaveChangesAsync();
  }

  public async Task NotifyGroupAsync(int groupId, string title, string message, string type, string? data, string? excludeUserId)
  {
    var members = await _dbContext.GroupMembers
        .Include(m => m.User)
        .Where(m => m.GroupId == groupId && m.UserId != excludeUserId)
        .ToListAsync();

    var tokens = members
        .Select(m => m.User?.DeviceToken)
        .Where(t => !string.IsNullOrEmpty(t))
        .ToList()!;

    if (tokens.Any())
    {
      await _fcmService.SendMulticastNotificationAsync(new NotificationRequest
      {
        Tokens = tokens,
        Title = title,
        Body = message,
        Data = new Dictionary<string, string>
                {
                    { "type", type },
                    { "groupId", groupId.ToString() },
                    { "data", data ?? "" }
                }
      });
    }

    var notifications = members.Select(m => new Notification
    {
      UserId = m.UserId,
      Title = title,
      Message = message,
      Type = type,
      Data = data,
      CreatedAt = DateTime.UtcNow,
      IsRead = false
    }).ToList();

    _dbContext.Notifications.AddRange(notifications);
    await _dbContext.SaveChangesAsync();
  }
}