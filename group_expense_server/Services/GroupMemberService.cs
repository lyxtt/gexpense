using System;
using System.Text.Json;
using AutoMapper;
using Microsoft.EntityFrameworkCore;
using QLCPN.Common;
using QLCPN.Data;
using QLCPN.DTOs;
using QLCPN.Models;
using QLCPN.Services.Interfaces;

namespace QLCPN.Services;

public class GroupMemberService : IGroupMemberService
{
  private readonly GroupExpenseManagementContext _dbContext;
  private readonly IMapper _mapper;
  private readonly INotificationService _notificationService;
  public GroupMemberService(GroupExpenseManagementContext dbContext, IMapper mapper, INotificationService notificationService)
  {
    _dbContext = dbContext;
    _mapper = mapper;
    _notificationService = notificationService;
  }
  public async Task<Response<List<UserDto>>> GetAllUsersAsync()
  {
    var users = await _dbContext.Users
        .AsNoTracking()
        .ToListAsync();

    return Response<List<UserDto>>.Success(_mapper.Map<List<UserDto>>(users), "Get all user successfully");
  }
  public async Task<Response<List<GroupMemberDto>>> GetMembersAsync(int groupId)
  {
    var members = await _dbContext.GroupMembers
        .AsNoTracking()
        .Include(m => m.User)
        .Where(m => m.GroupId == groupId)
        .ToListAsync();
    return Response<List<GroupMemberDto>>.Success(_mapper.Map<List<GroupMemberDto>>(members), "Get all user successfully");

  }

  public async Task<Response<string>> AddMemberAsync(int groupId, GroupMemberDto memberDto)
  {
    var exists = await _dbContext.GroupMembers
        .Include(m => m.Group)
        .FirstOrDefaultAsync(m => m.GroupId == groupId && m.UserId == memberDto.UserId);
    if (exists != null)
    {
      if (exists.Status == "out" || exists.Status == "rejected")
      {
        exists.Status = "invited";
        exists.UpdatedAt = DateTime.UtcNow;
        await _dbContext.SaveChangesAsync();
        await _notificationService.NotifyUserAsync(
          exists.UserId,
          "Group Invitation",
          $"You have been invited to group \"{exists.Group.Name}\".",
          "group_invite",
          groupId.ToString()
        );
        return Response<string>.Success("Member invited again.");
      }

      return Response<string>.Failure("User already in group.");
    }

    var member = _mapper.Map<GroupMember>(memberDto);
    member.GroupId = groupId;
    member.CreatedAt = DateTime.UtcNow;
    member.Role ??= "member";
    member.Status ??= "invited";

    _dbContext.GroupMembers.Add(member);

    await _dbContext.SaveChangesAsync();

    var group = await _dbContext.Groups.FirstOrDefaultAsync(g => g.Id == groupId);
    if (group != null)
    {
      await _notificationService.NotifyUserAsync(
        memberDto.UserId,
        "Group Invitation",
        $"You have been invited to group \"{group.Name}\".",
        "group_invite",
        groupId.ToString()
      );
    }
    return Response<string>.Success("Member added successfully");
  }

  public async Task<Response<string>> RemoveMemberAsync(int groupId, string userIdToRemove, string currentUserId)
  {
    var member = await _dbContext.GroupMembers
        .Include(m => m.Group)
        .FirstOrDefaultAsync(m => m.GroupId == groupId && m.UserId == userIdToRemove);

    if (member == null)
      return Response<string>.Failure("Member not found.");

    if (userIdToRemove == currentUserId && member.Role?.ToLower() == "host")
    {
      var hostCount = await _dbContext.GroupMembers
          .CountAsync(m => m.GroupId == groupId && m.Role.ToLower() == "host");

      if (hostCount <= 1)
        return Response<string>.Failure("You are the only host. Assign another host before leaving.");
    }
    if (member.Status == "invited" || member.Status == "rejected")
    {
      _dbContext.GroupMembers.Remove(member);
      await _dbContext.SaveChangesAsync();
    }
    else
    {
      member.Status = "out";
      await _dbContext.SaveChangesAsync();
    }
    await _notificationService.NotifyUserAsync(
      userIdToRemove,
      "Removed from Group",
      $"You have been out from the group \"{member.Group.Name}\".",
      "group_removed",
      groupId.ToString()
    );
    return Response<string>.Success("Member removed successfully.");
  }
  public async Task<Response<string>> JoinGroupByCodeAsync(string code, string userId)
  {
    var group = await _dbContext.Groups
        .Include(g => g.GroupMembers)
        .FirstOrDefaultAsync(g => g.Link == code && g.Status == "active");

    if (group == null)
      return Response<string>.Failure("Group not found or inactive");
    var groupMember = group.GroupMembers.FirstOrDefault(m => m.UserId == userId);
    if (groupMember.Status == "joined")
      return Response<string>.Failure("You are already a member of this group");
    if (groupMember != null)
    {
      groupMember.Status = "joined";
      return Response<string>.Success("Joined group successfully");
    }

    var newMember = new GroupMember
    {
      GroupId = group.Id,
      UserId = userId,
      Role = "member",
      Status = "joined",
      JoinedAt = DateTime.UtcNow,
      CreatedAt = DateTime.UtcNow
    };

    _dbContext.GroupMembers.Add(newMember);
    await _dbContext.SaveChangesAsync();

    await _notificationService.NotifyGroupAsync(
        group.Id,
        "New member joined",
        $"User has joined group {group.Name}",
        "user_joined_group",
        null,
        excludeUserId: userId
    );

    return Response<string>.Success("Joined group successfully");
  }
  public async Task<Response<string>> RespondToGroupInvite(int groupId, string userId, string response)
  {
    var member = await _dbContext.GroupMembers
        .Include(m => m.User)
        .Include(m => m.Group)
        .FirstOrDefaultAsync(m => m.GroupId == groupId && m.UserId == userId);

    if (member == null)
      return Response<string>.Failure("The invitation was no longer found.");

    if (member.Status != "invited")
      return Response<string>.Failure("You are not invited or already joined.");
    member.Status = response;
    member.JoinedAt = DateTime.UtcNow;

    await _dbContext.SaveChangesAsync();
    await _notificationService.NotifyGroupAsync(
      groupId,
      "New Member Repsonse",
      $"{member.User?.UserName} has {response.ToLower()} the group \"{member.Group?.Name}\".",
      "group_joined",
      groupId.ToString(),
      userId
    );
    return Response<string>.Success("Successfully joined the group.");
  }
  public async Task<Response<string>> UpdateMemberRoleAsync(int groupId, string userId, string newRole)
  {
    var member = await _dbContext.GroupMembers
        .Include(m => m.Group)
        .FirstOrDefaultAsync(m => m.GroupId == groupId && m.UserId == userId);

    if (member == null)
      return Response<string>.Failure("Member not found.");
    var oldRole = member.Role;
    member.Role = newRole;
    await _dbContext.SaveChangesAsync();
    await _notificationService.NotifyUserAsync(
      userId,
      "Role Updated",
      $"Your role in group \"{member.Group.Name}\" has been changed from {oldRole} to {newRole}.",
      "role_updated",
      groupId.ToString()
    );
    return Response<string>.Success("Role updated.");
  }

  public async Task SyncGroupMembersAsync(int groupId, List<GroupMemberDto> newMembers)
  {
    Console.WriteLine(JsonSerializer.Serialize(newMembers, new JsonSerializerOptions
    {
      WriteIndented = true
    }));
    var existingMembers = await _dbContext.GroupMembers
        .Where(m => m.GroupId == groupId)
        .ToListAsync();

    // Xóa những member không còn trong danh sách mới
    var membersToRemove = existingMembers
        .Where(em => !newMembers.Any(nm => nm.UserId == em.UserId))
        .ToList();

    _dbContext.GroupMembers.RemoveRange(membersToRemove);
    Console.WriteLine(JsonSerializer.Serialize(newMembers, new JsonSerializerOptions
    {
      WriteIndented = true
    }));
    foreach (var newMember in newMembers)
    {
      var existing = existingMembers.FirstOrDefault(em => em.UserId == newMember.UserId);

      if (existing == null)
      {
        // Thêm mới
        var member = _mapper.Map<GroupMember>(newMember);
        member.GroupId = groupId;
        member.JoinedAt = newMember.JoinedAt == default ? DateTime.UtcNow : newMember.JoinedAt;
        Console.WriteLine("Add member");
        Console.WriteLine(JsonSerializer.Serialize(member, new JsonSerializerOptions
        {
          WriteIndented = true
        }));
        _dbContext.GroupMembers.Add(member);
      }
      else
      {
        // Cập nhật nếu khác
        if (existing.Role != newMember.Role || existing.Status != newMember.Status)
        {
          Console.WriteLine("Update role");
          existing.Role = newMember.Role;
          existing.Status = newMember.Status;
        }
      }
    }

    await _dbContext.SaveChangesAsync();
  }

  public async Task<Response<string>> LeaveGroupAsync(int groupId, string userId)
  {
    var member = await _dbContext.GroupMembers
      .Include(m => m.User)
      .Include(m => m.Group)
        .FirstOrDefaultAsync(m => m.GroupId == groupId && m.UserId == userId.ToString());

    if (member == null)
      return Response<string>.Failure("You are not a member of this group.");

    // Nếu là host, không được rời nhóm khi chưa chuyển quyền
    if (member.Role == "host")
    {
      var otherMembers = await _dbContext.GroupMembers
          .CountAsync(m => m.GroupId == groupId && m.UserId != userId.ToString());

      if (otherMembers > 0)
        return Response<string>.Failure("You must transfer host role before leaving the group.");
    }

    member.Status = "out";
    await _dbContext.SaveChangesAsync();
    await _notificationService.NotifyGroupAsync(
      groupId,
      "Member Left Group",
      $"{member.User.UserName} has left the group \"{member.Group.Name}\".",
      "member_left",
      groupId.ToString(),
      excludeUserId: member.UserId
    );
    return Response<string>.Success("You have left the group.");
  }

  public async Task<Response<string>> TransferHostAsync(int groupId, string currentUserId, string newHostUserId)
  {
    var currentHost = await _dbContext.GroupMembers
        .FirstOrDefaultAsync(m => m.GroupId == groupId && m.UserId == currentUserId.ToString());

    if (currentHost == null || currentHost.Role != "host")
      return Response<string>.Failure("You are not the host of this group.");

    var newHost = await _dbContext.GroupMembers
        .Include(m => m.User)
        .Include(m => m.Group)
        .FirstOrDefaultAsync(m => m.GroupId == groupId && m.UserId == newHostUserId);

    if (newHost == null)
      return Response<string>.Failure("The user is not a member of this group.");

    // Cập nhật quyền
    currentHost.Role = "member";
    newHost.Role = "host";

    await _dbContext.SaveChangesAsync();
    await _notificationService.NotifyGroupAsync(
      groupId,
      "Host Role Transferred",
      $"The host of group \"{newHost.Group?.Name}\" has been transferred to {newHost.User.UserName}.",
      "host_transferred",
      groupId.ToString(),
      null
    );
    return Response<string>.Success("Host role transferred successfully.");
  }
  public async Task<bool> IsUserMemberAsync(int groupId, string userId)
  {
    var isMember = await _dbContext.GroupMembers
        .AnyAsync(gm => gm.GroupId == groupId && gm.UserId == userId);

    return isMember;
  }
  public async Task<bool> IsUserHostAsync(int groupId, string userId)
  {
    var isHost = await _dbContext.GroupMembers
        .AnyAsync(gm => gm.GroupId == groupId && gm.UserId == userId && gm.Role == "host");

    return isHost;
  }

}
