using System;
using QLCPN.Common;
using QLCPN.DTOs;

namespace QLCPN.Services.Interfaces;

public interface IExpenseService
{
  Task<Response<List<ExpenseDto>>> GetGroupExpensesAsync(int groupId);
  Task<Response<ExpenseDto>> GetExpenseDetailAsync(int groupId, int expenseId);
  Task<Response<string>> CreateExpenseAsync(int groupId, string userId, ExpenseDto dto, IFormFile? billImg);
  Task<Response<string>> UpdateExpenseAsync(int groupId, int expenseId, string userId, ExpenseDto dto, IFormFile? newBillImg);
  Task<Response<string>> DeleteExpenseAsync(int groupId, int expenseId, string userId);
  Task<Response<List<ExpenseSummaryByCategoryDto>>> GetSummaryByCategoryAsync(int groupId, DateTime? from = null, DateTime? to = null);

}
