using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using QLCPN.Common;
using QLCPN.DTOs;
using QLCPN.Extensions;
using QLCPN.Services.Interfaces;

namespace QLCPN.Controllers
{
    [Route("api/groups/{groupId}/members")]
    [ApiController]
    [Authorize]
    public class GroupMembersController : ControllerBase
    {
        private readonly IGroupMemberService _groupMemberService;

        public GroupMembersController(IGroupMemberService groupMemberService)
        {
            _groupMemberService = groupMemberService;
        }
        [HttpGet]
        public async Task<IActionResult> GetMembers(int groupId)
        {
            var result = await _groupMemberService.GetMembersAsync(groupId);
            return Ok(result);
        }

        [HttpPost]
        public async Task<IActionResult> AddMember(int groupId, [FromBody] GroupMemberDto memberDto)
        {
            var currentUserId = User.GetUserId().ToString();

            var isHost = await _groupMemberService.IsUserHostAsync(groupId, currentUserId);
            if (!isHost)
                return Forbid("Only group host can add members.");

            var result = await _groupMemberService.AddMemberAsync(groupId, memberDto);
            Console.WriteLine("added member", memberDto.Id);
            return HandleResult(result);
        }

        [HttpDelete("{userId}")]
        public async Task<IActionResult> RemoveMember(int groupId, string userId)
        {
            var currentUserId = User.GetUserId().ToString();

            var isHost = await _groupMemberService.IsUserHostAsync(groupId, currentUserId);
            if (!isHost)
                return Forbid("Only group host can remove members.");

            var result = await _groupMemberService.RemoveMemberAsync(groupId, userId, currentUserId);
            return HandleResult(result);
        }


        [HttpPut("{userId}/leave")]
        public async Task<IActionResult> LeaveGroup(int groupId, string userId)
        {
            var currentUserId = User.GetUserId().ToString();
            var result = await _groupMemberService.LeaveGroupAsync(groupId, userId);
            return HandleResult(result);
        }
        [HttpPut("{userId}/transfer-host")]
        public async Task<IActionResult> TransferHost(int groupId, string userId)
        {
            var currentUserId = User.GetUserId().ToString();

            var isHost = await _groupMemberService.IsUserHostAsync(groupId, currentUserId);
            Console.WriteLine(userId);
            Console.WriteLine(currentUserId);
            if (!isHost)
                return Forbid("Only group host can update member roles.");

            var result = await _groupMemberService.TransferHostAsync(groupId, currentUserId, userId);
            return HandleResult(result);
        }
        [HttpPut("{userId}/respond")]
        public async Task<IActionResult> RespondToGroupInvite(int groupId, string userId, [FromBody] string response)
        {
            var currentUserId = User.GetUserId().ToString();
            var result = await _groupMemberService.RespondToGroupInvite(groupId, userId, response);
            Console.WriteLine(response);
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
