using QLCPN.Common;
using QLCPN.DTOs;
using QLCPN.Models;

namespace QLCPN.Services
{
  public interface IGroupService
  {
    Task<Response<List<Group>>> GetAllGroupsAsync();
    Task<Response<GroupDto?>> GetGroupByIdAsync(int id);
    Task<Response<List<GroupDto>>> GetGroupsByUserIdAsync(string userId);
    Task<Response<GroupDto>> CreateGroupAsync(GroupDto group, List<GroupMemberDto> members, IFormFile? avatar, string userId);
    Task<Response<bool>> UpdateGroupAsync(GroupDto groupDto, IFormFile? newAvatar, string userId);
    Task<Response<bool>> DeleteGroupAsync(int id, string userId);
    Task<Response<GroupMember?>> AddMemberAsync(AddMemberDto dto);
    Task<Response<bool>> RemoveMemberAsync(int groupId, string userId, string requesterId);
    Task<Response<List<CategoryDto>>> GetAllCategoryExpenseAsync(int groupId);
    Task<Response<CategoryDto>> CreateCategoryExpenseAsync(int groupId, CategoryDto categoryDto, string userId);
    Task<Response<CategoryDto>> UpdateCategoryExpenseAsync(int id, CategoryDto categoryDto, string userId);
    Task<Response<string>> DeleteCategoryExpenseAsync(int id);
    Task<Response<string>> RepayFundToMembers(int groupId, decimal amountRepay);
    Task<Response<string>> RepayFundToExpenseAsync(int groupId, List<int> expenseIds);
    bool IsUserInGroup(string userId, string groupName);
    void AddUserToGroup(string userId, string groupName);
    void RemoveUserFromGroup(string userId, string groupName);
  }
}