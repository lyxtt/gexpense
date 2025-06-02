using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.SignalR;
using QLCPN.DTOs;
using QLCPN.Hubs;
using QLCPN.Services;
using QLCPN.Common;
using Microsoft.AspNetCore.Authorization;
using QLCPN.Extensions;
using System.Text.Json;
namespace QLCPN.Controllers
{
    [Route("api/groups")]
    [ApiController]
    [Authorize]
    public class GroupsController : ControllerBase
    {
        private readonly IGroupService _groupService;
        private readonly IHubContext<MainHub> _hubContext;
        public GroupsController(IGroupService service, IHubContext<MainHub> hubContext)
        {
            _groupService = service;
            _hubContext = hubContext;
        }

        [HttpGet]
        public async Task<IActionResult> GetGroups()
        {
            var userId = User.GetUserId().ToString();
            var result = await _groupService.GetGroupsByUserIdAsync(userId);
            return HandleResult(result);
        }
        [HttpGet("{groupId}")]
        public async Task<IActionResult> GetGroupById(int groupId)
        {
            var result = await _groupService.GetGroupByIdAsync(groupId);
            return HandleResult(result);
        }

        [HttpPost]
        public async Task<IActionResult> CreateGroup([FromForm] GroupDto groupDto, [FromForm] string membersJson, [FromForm] IFormFile? avatar)
        {
            var userId = User.GetUserId().ToString();
            Console.WriteLine(membersJson);
            List<GroupMemberDto>? members = JsonSerializer.Deserialize<List<GroupMemberDto>>(membersJson, new JsonSerializerOptions
            {
                PropertyNameCaseInsensitive = true
            });
            var result = await _groupService.CreateGroupAsync(groupDto, members, avatar, userId);
            return HandleResult(result);
        }
        [HttpPut("{groupId}")]
        public async Task<IActionResult> UpdateGroup(int groupId, [FromForm] string groupDto, [FromForm] IFormFile? newAvatar)
        {
            var userId = User.GetUserId().ToString();
            GroupDto? groupUpdated = JsonSerializer.Deserialize<GroupDto>(groupDto, new JsonSerializerOptions
            {
                PropertyNameCaseInsensitive = true
            });
            if (groupId != groupUpdated.Id)
            {
                return BadRequest("Not found group");
            }

            var result = await _groupService.UpdateGroupAsync(groupUpdated, newAvatar, userId);

            Console.WriteLine(result.IsSuccess);
            return HandleResult(result);
        }
        [HttpDelete("{groupId}")]
        public async Task<IActionResult> DeleteGroup(int groupId)
        {
            var userId = User.GetUserId().ToString();
            var result = await _groupService.DeleteGroupAsync(groupId, userId);
            return HandleResult(result);
        }
        [HttpGet("{groupId}/categories")]
        public async Task<IActionResult> GetAllCategoryExpense(int groupId)
        {
            var result = await _groupService.GetAllCategoryExpenseAsync(groupId);
            return HandleResult(result);
        }

        [HttpPost("{groupId}/categories")]
        public async Task<IActionResult> CreateCategory(int groupId, [FromBody] CategoryDto dto)
        {
            var userId = User.GetUserId().ToString();
            var result = await _groupService.CreateCategoryExpenseAsync(groupId, dto, userId);
            return HandleResult(result);
        }

        [HttpPut("{groupId}/categories/{id}")]
        public async Task<IActionResult> UpdateCategory(int groupId, int id, [FromBody] CategoryDto dto)
        {
            var userId = User.GetUserId().ToString();
            var result = await _groupService.UpdateCategoryExpenseAsync(id, dto, userId);
            return HandleResult(result);
        }

        [HttpDelete("{groupId}/categories/{id}")]
        public async Task<IActionResult> DeleteCategory(int groupId, int id)
        {
            var result = await _groupService.DeleteCategoryExpenseAsync(id);
            return HandleResult(result);
        }
        [HttpPost("{groupId}/refund")]
        public async Task<IActionResult> RepayFundToMembers(int groupId, decimal amountRepay)
        {
            var result = await _groupService.RepayFundToMembers(groupId, amountRepay);
            if (!result.IsSuccess)
                return BadRequest(result.Message);

            return Ok(result.Message);
        }
        [HttpPut("{groupId}/repay-expenses")]
        public async Task<IActionResult> RepayFundToExpense(int groupId, [FromBody] List<int> expenseIds)
        {
            Console.WriteLine(JsonSerializer.Serialize(expenseIds));
            var result = await _groupService.RepayFundToExpenseAsync(groupId, expenseIds);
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
