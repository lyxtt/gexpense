using System.Text.Json;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using QLCPN.Common;
using QLCPN.DTOs;
using QLCPN.Extensions;
using QLCPN.Services.Interfaces;

namespace QLCPN.Controllers
{
    [Route("api/groups/{groupId}/expenses")]
    [ApiController]
    [Authorize]
    public class ExpensesController : ControllerBase
    {
        private readonly IExpenseService _service;

        public ExpensesController(IExpenseService service)
        {
            _service = service;
        }

        [HttpGet]
        public async Task<IActionResult> GetExpenses(int groupId)
        {
            var result = await _service.GetGroupExpensesAsync(groupId);
            return HandleResult(result);
        }

        [HttpGet("{expenseId}")]
        public async Task<IActionResult> GetExpenseDetail(int groupId, int expenseId)
        {
            var result = await _service.GetExpenseDetailAsync(groupId, expenseId);
            return HandleResult(result);
        }

        [HttpPost]
        public async Task<IActionResult> CreateExpense(int groupId, [FromForm] ExpenseDto dto, [FromForm] IFormFile? billImg)
        {
            Console.WriteLine("Add expense");
            var userId = User.GetUserId().ToString();
            var result = await _service.CreateExpenseAsync(groupId, userId, dto, billImg);
            return HandleResult(result);
        }

        [HttpPut("{expenseId}")]
        public async Task<IActionResult> UpdateExpense(int groupId, int expenseId, [FromForm] ExpenseDto dto, [FromForm] IFormFile? newBillImg)
        {
            var userId = User.GetUserId().ToString();
            var result = await _service.UpdateExpenseAsync(groupId, expenseId, userId, dto, newBillImg);
            return HandleResult(result);
        }

        [HttpDelete("{expenseId}")]
        public async Task<IActionResult> DeleteExpense(int groupId, int expenseId)
        {
            Console.WriteLine("deleting....");
            var userId = User.GetUserId().ToString();
            var result = await _service.DeleteExpenseAsync(groupId, expenseId, userId);
            return HandleResult(result);
        }
        [HttpGet("/statistics/categories")]
        public async Task<IActionResult> GetSummaryByCategory(int groupId, [FromQuery] DateTime? from, [FromQuery] DateTime? to)
        {
            var result = await _service.GetSummaryByCategoryAsync(groupId, from, to);
            return HandleResult(result);
        }
        private IActionResult HandleResult<T>(Response<T> response, IActionResult? successOverride = null)
        {
            if (!response.IsSuccess)
                return BadRequest(response);

            return successOverride ?? Ok(response);
        }
    }
}
