using System;
using QLCPN.Common;
using QLCPN.DTOs;

namespace QLCPN.Services.Interfaces;

public interface IGroupMemberService
{
  Task<Response<List<UserDto>>> GetAllUsersAsync();
  Task<Response<List<GroupMemberDto>>> GetMembersAsync(int groupId);
  Task<Response<string>> AddMemberAsync(int groupId, GroupMemberDto memberDto);
  Task<Response<string>> RemoveMemberAsync(int groupId, string userIdToRemove, string currentUserId);
  Task<Response<string>> UpdateMemberRoleAsync(int groupId, string userId, string newRole);
  Task<Response<string>> JoinGroupByCodeAsync(string code, string userId);
  Task<Response<string>> RespondToGroupInvite(int groupId, string userId, string response);
  Task SyncGroupMembersAsync(int groupId, List<GroupMemberDto> newMembers);
  Task<Response<string>> LeaveGroupAsync(int groupId, string userId);
  Task<Response<string>> TransferHostAsync(int groupId, string currentUserId, string newHostUserId);
  Task<bool> IsUserMemberAsync(int groupId, string userId);
  Task<bool> IsUserHostAsync(int groupId, string userId);
}
