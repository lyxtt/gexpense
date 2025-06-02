using System;
using System.Text.Json;
using System.Xml;
using AutoMapper;
using Microsoft.AspNetCore.SignalR;
using Microsoft.EntityFrameworkCore;
using QLCPN.Common;
using QLCPN.Data;
using QLCPN.DTOs;
using QLCPN.Hubs;
using QLCPN.Models;
using QLCPN.Services.Implementations;
using QLCPN.Services.Interfaces;

namespace QLCPN.Services;

public class ExpenseService : IExpenseService
{
  private readonly GroupExpenseManagementContext _dbContext;
  private readonly IMapper _mapper;
  private readonly INotificationService _notificationService;
  private readonly AlertService _alertService;
  private readonly FileUpload _fileUpload;

  public ExpenseService(GroupExpenseManagementContext db, IMapper mapper, INotificationService notificationService, AlertService alertService, FileUpload fileUpload)
  {
    _dbContext = db;
    _mapper = mapper;
    _notificationService = notificationService;
    _alertService = alertService;
    _fileUpload = fileUpload;
  }

  private async Task<GroupMember?> GetMemberAsync(int groupId, string userId)
  {
    return await _dbContext.GroupMembers
        .FirstOrDefaultAsync(m => m.GroupId == groupId && m.UserId == userId.ToString());
  }

  public async Task<Response<List<ExpenseDto>>> GetGroupExpensesAsync(int groupId)
  {
    var expenses = await _dbContext.IncomeExpenses
        .AsNoTracking()
        .Include(e => e.Category)
        .Include(e => e.Member)
        .ThenInclude(m => m.User)
        .Where(e => e.Member != null && e.Member.GroupId == groupId)
        .ToListAsync();

    return Response<List<ExpenseDto>>.Success(_mapper.Map<List<ExpenseDto>>(expenses));
  }

  public async Task<Response<ExpenseDto>> GetExpenseDetailAsync(int groupId, int expenseId)
  {
    var expense = await _dbContext.IncomeExpenses
        .Include(e => e.Member)
        .FirstOrDefaultAsync(e => e.Id == expenseId && e.Member != null && e.Member.GroupId == groupId && e.Type == "expense");

    if (expense == null)
      return Response<ExpenseDto>.Failure("Expense not found.");

    return Response<ExpenseDto>.Success(_mapper.Map<ExpenseDto>(expense));
  }

  public async Task<Response<string>> CreateExpenseAsync(int groupId, string userId, ExpenseDto dto, IFormFile? billImg)
  {
    var entity = _mapper.Map<IncomeExpense>(dto);
    entity.GroupId = groupId;
    entity.CreatedBy = userId.ToString();
    entity.CreatedAt = DateTime.UtcNow;
    if (billImg != null)
    {
      entity.BillImg = await _fileUpload.UploadAsync(billImg);
    }

    _dbContext.IncomeExpenses.Add(entity);
    //thêm category vào danh sách category của group nếu chưa có
    var isCategoryInGroup = await _dbContext.GroupCategories.AnyAsync(gc => gc.CategoryId == dto.CategoryId && gc.GroupId == groupId);
    if (!isCategoryInGroup)
    {
      _dbContext.GroupCategories.Add(new GroupCategory
      {
        GroupId = groupId,
        CategoryId = dto.CategoryId ?? 1
      });
    }
    await _dbContext.SaveChangesAsync();
    var createdEntity = await _dbContext.IncomeExpenses
                    .Include(e => e.Group)
                    .FirstOrDefaultAsync(e => e.Id == entity.Id);
    await _notificationService.NotifyGroupAsync(
      groupId,
      "Chi tiêu mới",
      $"{createdEntity?.Member?.User?.UserName ?? "Thành viên"} đã thêm chi tiêu \"{createdEntity?.Title}\" với số tiền {createdEntity?.Amount:N0}đ",
      "expense",
      createdEntity?.Id.ToString(),
      userId
    );
    await _alertService.CheckExpenseThresholdAsync(groupId);
    return Response<string>.Success("Expense created successfully.");
  }

  public async Task<Response<string>> UpdateExpenseAsync(int groupId, int expenseId, string userId, ExpenseDto dto, IFormFile? newBillImg)
  {
    var expense = await _dbContext.IncomeExpenses
        .Include(e => e.Member)
        .Include(e => e.Group)
        .FirstOrDefaultAsync(e => e.Id == expenseId && e.Member != null && e.Member.GroupId == groupId && e.Type == "expense");

    if (expense == null)
      return Response<string>.Failure("Expense not found.");
    expense.UserId = dto.UserId;
    expense.Title = dto.Title;
    expense.Amount = dto.Amount;
    expense.Description = dto.Description;
    expense.CategoryId = dto.CategoryId;
    expense.SpentAt = dto.SpentAt;
    expense.UpdatedAt = DateTime.UtcNow;
    expense.UpdatedBy = userId;

    if (newBillImg != null)
    {
      expense.BillImg = await _fileUpload.UploadAsync(newBillImg, expense.BillImg);
      Console.WriteLine(expense.BillImg);
    }
    //thêm category vào danh sách category của group nếu chưa có
    var isCategoryInGroup = await _dbContext.GroupCategories.AnyAsync(gc => gc.CategoryId == dto.CategoryId && gc.GroupId == groupId);
    if (!isCategoryInGroup)
    {
      _dbContext.GroupCategories.Add(new GroupCategory
      {
        GroupId = groupId,
        CategoryId = dto.CategoryId ?? 1
      });
    }
    await _dbContext.SaveChangesAsync();
    await _notificationService.NotifyGroupAsync(
        groupId,
        "Chi tiêu đã cập nhật",
        $"{expense.Member?.User?.UserName ?? "Thành viên"} đã chỉnh sửa chi tiêu \"{expense.Title}\"",
        "expense",
        expense.Id.ToString(),
        userId
    );

    await _alertService.CheckExpenseThresholdAsync(groupId);
    return Response<string>.Success("Expense updated.");
  }

  public async Task<Response<string>> DeleteExpenseAsync(int groupId, int expenseId, string userId)
  {
    var expense = await _dbContext.IncomeExpenses
        .Include(e => e.Group)
        .FirstOrDefaultAsync(e => e.Id == expenseId && e.GroupId == groupId && e.Type == "expense");

    if (expense == null)
      return Response<string>.Failure("Expense not found.");
    if (expense.BillImg != null)
    {
      await _fileUpload.DeleteAsync(expense.BillImg);
    }
    _dbContext.IncomeExpenses.Remove(expense);
    await _dbContext.SaveChangesAsync();
    await _notificationService.NotifyGroupAsync(
      groupId,
      "Chi tiêu đã bị xóa",
      $"Một chi tiêu trong nhóm đã bị xóa",
      "expense",
      expense.Id.ToString(),
      userId
    );

    return Response<string>.Success("Expense deleted.");
  }
  public async Task<Response<List<ExpenseSummaryByCategoryDto>>> GetSummaryByCategoryAsync(int groupId, DateTime? from = null, DateTime? to = null)
  {
    var query = _dbContext.IncomeExpenses
        .Include(e => e.Category)
        .Include(e => e.Member)
        .Where(e => e.Type == "expense" && e.Member != null && e.Member.GroupId == groupId);

    if (from.HasValue)
      query = query.Where(e => e.SpentAt >= from.Value);
    if (to.HasValue)
      query = query.Where(e => e.SpentAt <= to.Value);

    var summary = await query
        .AsNoTracking()
        .GroupBy(e => new { e.CategoryId, e.Category!.Name })
        .Select(g => new ExpenseSummaryByCategoryDto
        {
          CategoryId = g.Key.CategoryId ?? 0,
          CategoryName = g.Key.Name,
          TotalAmount = g.Sum(x => x.Amount)
        })
        .ToListAsync();

    return Response<List<ExpenseSummaryByCategoryDto>>.Success(summary);
  }

}
