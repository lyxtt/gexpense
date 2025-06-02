using System;
using Microsoft.EntityFrameworkCore;
using QLCPN.Data;
using QLCPN.Services.Interfaces;

namespace QLCPN.Services;

public class AlertService
{
  private readonly GroupExpenseManagementContext _context;
  private readonly INotificationService _notificationService;
  private readonly IEmailService _emailService;

  public AlertService(GroupExpenseManagementContext context, INotificationService notificationService, IEmailService emailService)
  {
    _context = context;
    _notificationService = notificationService;
    _emailService = emailService;
  }

  public async Task CheckAndSendRemindersAsync()
  {
    var today = DateTime.UtcNow.Date;
    var tomorrow = today.AddDays(1);

    var dueFundings = await _context.Fundings
     .Include(f => f.Group)
         .ThenInclude(g => g.GroupMembers)
             .ThenInclude(gm => gm.User)
     .Include(f => f.Contributions)
     .AsSplitQuery()
     .Where(f => f.Deadline >= today && f.Deadline <= tomorrow)
     .ToListAsync();


    foreach (var funding in dueFundings)
    {
      var groupName = funding.Group?.Name ?? "Group";
      var fundingTitle = funding.Title;

      foreach (var member in funding.Group!.GroupMembers)
      {
        if (member.Status == "invited" || member.Status == "rejected" || member.Status == "out")

          Console.WriteLine(funding.Id);
        bool hasContributed = funding.Contributions.Any(c => c.UserId == member.UserId);

        Console.WriteLine(hasContributed);
        if (!hasContributed)
        {
          var title = $"Funding Deadline Reminder";
          var message = $"Today is the deadline to contribute to the fund \"{fundingTitle}\" in the group \"{groupName}\". Please complete your contribution of {funding.AmountPerMember:C}.";
          var type = "funding_reminder";
          string? data = null;
          var emailMessage = $"Hi {member.User.UserName},\n\n" +
                        $"This is a friendly reminder that today is the deadline to contribute to the fund \"{fundingTitle}\" in your group \"{groupName}\".\n\n" +
                        $"Please complete your contribution of {funding.AmountPerMember:C} as soon as possible to help the group reach its goal.\n\n" +
                        $"If you have already made the payment, please disregard this message.\n\n" +
                        $"Thank you for your cooperation!\n\n" +
                        $"Best regards,\nYour App Name";

          await _notificationService.NotifyUserAsync(member.UserId, title, message, type, data);
          await _emailService.SendEmailAsync(member.User.Email, "Reminder: Fund Contribution Deadline Approaching", emailMessage);
        }
      }
    }
  }

  public async Task CheckExpenseThresholdAsync(int groupId)
  {
    var group = await _context.Groups
        .Where(g => g.Id == groupId)
        .FirstOrDefaultAsync();
    decimal alertThreshold = group.AlertThreshold ?? 0.8m;
    var totalFund = group.BudgetAmount ?? 0;
    var totalExpense = await _context.IncomeExpenses
          .Where(ie => ie.GroupId == groupId && ie.Type == "expense")
          .SumAsync(ie => ie.Amount);

    // Trường hợp không có quỹ mà vẫn có chi tiêu
    if (totalFund == 0 && totalExpense > totalFund)
    {
      var title = $"Expense Threshold Alert for Group \"{group.Name}\"";
      var message = $"Your group has spent {totalExpense:C} without setting up a budget. Please review your group's fund plan.";

      var type = "expense_threshold_alert";
      string? data = null;

      await _notificationService.NotifyGroupAsync(group.Id, title, message, type, data, null);
      return;
    }
    // Trường hợp chi tiêu vượt ngưỡng cảnh báo
    decimal ratio = totalExpense / totalFund;
    if (ratio > alertThreshold)
    {
      var title = $"Expense Threshold Alert for Group \"{group.Name}\"";
      var message = $"Your group's expenses have reached {ratio:P1} of the of the funding goal ({totalExpense:C} / {totalFund:C}),  " +
                    $"which exceeds the alert threshold of {alertThreshold:P0}.";

      var type = "expense_threshold_alert";
      string? data = null;

      await _notificationService.NotifyGroupAsync(group.Id, title, message, type, data, null);
      return;
    }

  }

}
