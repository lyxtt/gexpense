using System.Collections.Concurrent;
using System.Text.Json;
using AutoMapper;
using Microsoft.AspNetCore.SignalR;
using Microsoft.EntityFrameworkCore;
using Microsoft.IdentityModel.Tokens;
using NuGet.Packaging;
using QLCPN.Common;
using QLCPN.Data;
using QLCPN.DTOs;
using QLCPN.Hubs;
using QLCPN.Models;
using QLCPN.Services.Implementations;
using QLCPN.Services.Interfaces;

namespace QLCPN.Services
{
  public class GroupService : IGroupService
  {
    private readonly GroupExpenseManagementContext _dbContext;
    private readonly IMapper _mapper;
    private readonly FileUpload _fileUpload;
    private static ConcurrentDictionary<string, HashSet<string>> _userGroups = new();
    private readonly INotificationService _notificationService;
    private readonly IGroupMemberService _groupMemberService;
    private readonly FcmService _fcmService;
    public GroupService(GroupExpenseManagementContext context, IMapper mapper, FileUpload fileUpload, INotificationService notification, IGroupMemberService groupMemberService, FcmService fcmService)
    {
      _dbContext = context;
      _mapper = mapper;
      _fileUpload = fileUpload;
      _notificationService = notification;
      _groupMemberService = groupMemberService;
      _fcmService = fcmService;
    }

    public async Task<Response<List<Group>>> GetAllGroupsAsync()
    {
      var groups = await _dbContext.Groups.AsNoTracking().ToListAsync();
      return Response<List<Group>>.Success(groups);
    }

    public async Task<Response<GroupDto?>> GetGroupByIdAsync(int id)
    {
      var group = await _dbContext.Groups
          .AsNoTracking()
          .Include(g => g.GroupMembers)
          .OrderByDescending(g => g.Id)
          .FirstOrDefaultAsync(g => g.Id == id);

      if (group == null) return Response<GroupDto?>.Failure("Group not found.");

      var groupDto = _mapper.Map<GroupDto>(group);
      return Response<GroupDto?>.Success(groupDto);
    }

    public async Task<Response<List<GroupDto>>> GetGroupsByUserIdAsync(string userId)
    {
      var groups = await _dbContext.GroupMembers
          .AsNoTracking()
          .Where(gm => gm.UserId == userId)
          .Include(gm => gm.Group)
              .ThenInclude(g => g.GroupMembers)
              .ThenInclude(gm => gm.User)
          .Select(gm => gm.Group)
          .OrderByDescending(g => g.Id)
          .ToListAsync();

      var groupDto = _mapper.Map<List<GroupDto>>(groups, opts =>
      {
        opts.Items["UserId"] = userId;
      });
      return Response<List<GroupDto>>.Success(groupDto);
    }

    public async Task<Response<GroupDto>> CreateGroupAsync(GroupDto groupDto, List<GroupMemberDto> members, IFormFile? avatar, string userId)
    {
      var group = _mapper.Map<Group>(groupDto);
      group.Status = "active";
      group.Link = await GenerateUniqueGroupCodeAsync();
      group.GroupMembers = new List<GroupMember>();

      if (avatar != null)
      {
        group.Avatar = await _fileUpload.UploadAsync(avatar);
      }
      group.GroupMembers.Add(new GroupMember
      {
        UserId = userId,
        Role = "host",
        JoinedAt = DateTime.UtcNow,
        CreatedAt = DateTime.UtcNow,
        Status = "joined"
      });

      var otherMembers = members.Select(m => new GroupMember
      {
        UserId = m.UserId,
        Role = "member",
        JoinedAt = DateTime.UtcNow,
        CreatedAt = DateTime.UtcNow,
        Status = "invited"
      });
      group.GroupMembers.AddRange(otherMembers);
      group.CreatedAt = DateTime.UtcNow;
      group.CreatedBy = userId;
      _dbContext.Groups.Add(group);
      await _dbContext.SaveChangesAsync();

      if (members.Any())
      {
        await _notificationService.NotifyGroupAsync(
            group.Id,
            "Group expense management",
            $"You were invited to group {group.Name}",
            "receive_new_group",
            null,
            excludeUserId: userId
        );
      }
      return Response<GroupDto>.Success(groupDto, "Group created successfully.");
    }

    public async Task<Response<bool>> UpdateGroupAsync(GroupDto? groupDto, IFormFile? newAvatar, string userId)
    {

      var isMember = await _groupMemberService.IsUserMemberAsync(groupDto.Id, userId);
      if (!isMember) return Response<bool>.Failure("User is not a member of the group.");
      var group = await _dbContext.Groups
                          .Include(g => g.GroupMembers)
                            .ThenInclude(gm => gm.User)
                          .FirstOrDefaultAsync(g => g.Id == groupDto.Id);
      if (group == null) return Response<bool>.Failure("Group not found.");
      _mapper.Map(groupDto, group);
      if (newAvatar != null)
      {
        group.Avatar = await _fileUpload.UploadAsync(newAvatar, group.Avatar);
      }

      try
      {

        group.CreatedAt = DateTime.UtcNow;
        group.CreatedBy = userId;
        await _dbContext.SaveChangesAsync();
        var groupResponse = _mapper.Map<GroupDto>(group, opts =>
        {
          opts.Items["UserId"] = userId;
        });
        Console.WriteLine(JsonSerializer.Serialize(groupResponse, new JsonSerializerOptions { WriteIndented = true }));
        return Response<bool>.Success(true, "Group updated successfully.");
      }
      catch (DbUpdateConcurrencyException)
      {
        if (!_dbContext.Groups.Any(g => g.Id == groupDto.Id))
          return Response<bool>.Failure("Group not found.");
        throw;
      }
    }

    public async Task<Response<bool>> DeleteGroupAsync(int id, string userId)
    {
      var isHost = await _groupMemberService.IsUserHostAsync(id, userId);
      if (!isHost) return Response<bool>.Failure("Only the host can delete the group.");

      var group = await _dbContext.Groups.FindAsync(id);
      if (group == null) return Response<bool>.Failure("Group not found.");
      if (group.Avatar != null)
      {
        await _fileUpload.DeleteAsync(group.Avatar);
      }
      _dbContext.Groups.Remove(group);
      await _dbContext.SaveChangesAsync();
      await _notificationService.NotifyGroupAsync(
          id,
          "Group expense management",
          $"Group '{group.Name}' has been deleted by the host.",
          "group_deleted",
          null,
          excludeUserId: userId
      );
      return Response<bool>.Success(true, "Group deleted successfully.");
    }

    public async Task<Response<GroupMember?>> AddMemberAsync(AddMemberDto dto)
    {
      var existing = await _dbContext.GroupMembers
          .FirstOrDefaultAsync(gm => gm.UserId == dto.UserId && gm.GroupId == dto.GroupId);

      if (existing != null)
        return Response<GroupMember?>.Failure("Member already exists.");

      var member = new GroupMember
      {
        UserId = dto.UserId,
        GroupId = dto.GroupId,
        Role = dto.Role,
        JoinedAt = DateTime.UtcNow,
        Status = "invited",
        CreatedAt = DateTime.UtcNow
      };

      _dbContext.GroupMembers.Add(member);
      await _notificationService.NotifyGroupAsync(
        dto.GroupId,
        "New member invited",
        $"User {dto.UserId} has been invited to the group.",
        "member_invited",
        null,
        excludeUserId: dto.UserId
    );
      await _dbContext.SaveChangesAsync();

      return Response<GroupMember?>.Success(member, "Member added successfully.");
    }

    public async Task<Response<bool>> RemoveMemberAsync(int groupId, string userId, string requesterId)
    {
      var requester = await _dbContext.GroupMembers.FirstOrDefaultAsync(gm => gm.GroupId == groupId && gm.UserId == requesterId);
      if (requester == null || requester.Role != "host")
        return Response<bool>.Failure("Only the host can remove members.");

      var groupMember = await _dbContext.GroupMembers.FirstOrDefaultAsync(gm => gm.GroupId == groupId && gm.UserId == userId);
      if (groupMember == null)
        return Response<bool>.Failure("Member not found.");

      _dbContext.GroupMembers.Remove(groupMember);
      await _dbContext.SaveChangesAsync();
      await _notificationService.NotifyGroupAsync(
        groupId,
        "Group member removed",
        $"User {userId} has been removed from the group by the host.",
        "member_removed",
        null,
        excludeUserId: userId
    );
      return Response<bool>.Success(true, "Member removed successfully.");
    }

    public async Task<Response<List<CategoryDto>>> GetAllCategoryExpenseAsync(int groupId)
    {
      var categories = await _dbContext.GroupCategories.Include(c => c.Category)
          .Where(c => c.GroupId == groupId)
          .ToListAsync();

      var result = _mapper.Map<List<CategoryDto>>(categories);
      return Response<List<CategoryDto>>.Success(result, "Fetch all expense category");
    }

    public async Task<Response<CategoryDto>> CreateCategoryExpenseAsync(int groupId, CategoryDto dto, string userId)
    {
      var category = _mapper.Map<Category>(dto);
      category.CreatedAt = DateTime.UtcNow;
      category.CreatedBy = userId;
      category.IsDefault = false;
      _dbContext.Categories.Add(category);
      Console.WriteLine("them category");

      Console.WriteLine(JsonSerializer.Serialize(dto));
      await _dbContext.SaveChangesAsync();

      _dbContext.GroupCategories.Add(new GroupCategory
      {
        GroupId = groupId,
        CategoryId = category.Id
      });
      await _dbContext.SaveChangesAsync();
      return Response<CategoryDto>.Success(_mapper.Map<CategoryDto>(category), "Category created.");
    }

    public async Task<Response<CategoryDto>> UpdateCategoryExpenseAsync(int id, CategoryDto dto, string userId)
    {
      var category = await _dbContext.Categories.FindAsync(id);
      if (category == null)
        return Response<CategoryDto>.Failure("Category not found.");

      _mapper.Map(dto, category);
      category.UpdatedAt = DateTime.UtcNow;
      category.UpdatedBy = userId;

      await _dbContext.SaveChangesAsync();
      return Response<CategoryDto>.Success(_mapper.Map<CategoryDto>(category), "Category updated.");
    }

    public async Task<Response<string>> DeleteCategoryExpenseAsync(int id)
    {
      var category = await _dbContext.GroupCategories
        .Include(c => c.Category)
        .FirstOrDefaultAsync(c => c.Id == id);

      if (category == null)
        return Response<string>.Failure("Category not found.");
      _dbContext.GroupCategories.Remove(category);
      if (!category.Category.IsDefault)
      {
        bool otherGroupUsing = await _dbContext.GroupCategories
            .AnyAsync(gc => gc.CategoryId == category.CategoryId && gc.Id != category.Id);

        if (!otherGroupUsing)
        {
          _dbContext.Categories.Remove(category.Category);
        }
      }
      await _dbContext.SaveChangesAsync();
      await _notificationService.NotifyGroupAsync(
        category.GroupId,
        "Category deleted",
        $"Category '{category.Category.Name}' has been deleted.",
        "category_deleted",
        category.Category.Id.ToString(),
        excludeUserId: null
    );
      return Response<string>.Success("Category deleted.");
    }
    public async Task<Response<string>> RepayFundToMembers(int groupId, decimal amountRepay)
    {
      if (amountRepay <= 0)
        return Response<string>.Failure("Total amount must be greater than 0");

      var group = await _dbContext.Groups
          .Include(g => g.GroupMembers)
          .Include(g => g.Fundings)
              .ThenInclude(f => f.Contributions)
          .FirstOrDefaultAsync(f => f.Id == groupId);

      if (group == null)
        return Response<string>.Failure("Group not found");

      var joinedMembers = group.GroupMembers.Where(m => m.Status == "joined").ToList();
      if (!joinedMembers.Any())
        return Response<string>.Failure("No members to repay");

      var eligibleUserIds = joinedMembers
          .Select(m => m.UserId)
          .Where(userId => HasFullyContributed(userId, group.Fundings))
          .ToList();

      if (!eligibleUserIds.Any())
        return Response<string>.Success("No eligible members to repay (some still owe fund contributions)");

      var perMemberAmount = amountRepay / eligibleUserIds.Count;

      foreach (var userId in eligibleUserIds)
      {
        _dbContext.IncomeExpenses.Add(new IncomeExpense
        {
          UserId = userId,
          GroupId = groupId,
          Type = "income",
          Amount = perMemberAmount,
          Title = $"Repayment from group {group.Name}",
          CreatedAt = DateTime.UtcNow,
        });
      }

      await _dbContext.SaveChangesAsync();

      // Gửi thông báo sau khi đã ghi dữ liệu
      foreach (var userId in eligibleUserIds)
      {
        await _notificationService.NotifyUserAsync(
            userId,
            "Repayment Received",
            $"You have received repayment of {perMemberAmount:C} from group {group.Name}.",
            "repayment",
            null
        );
      }

      return Response<string>.Success("Repayment distributed successfully");
    }

    private bool HasFullyContributed(string userId, ICollection<Funding> fundings)
    {
      return fundings.All(funding =>
      {
        var contributed = funding.Contributions
          .Where(c => c.UserId == userId)
          .Sum(c => c.Amount);

        return contributed >= funding.AmountPerMember;
      });
    }

    public async Task<Response<string>> RepayFundToExpenseAsync(int groupId, List<int> expenseIds)
    {
      var expenses = await _dbContext.IncomeExpenses
          .Where(e => expenseIds.Contains(e.Id) && e.GroupId == groupId && e.Type == "expense")
          .ToListAsync();
      var group = await _dbContext.Groups.FirstOrDefaultAsync(g => g.Id == groupId);
      if (group == null)
        return Response<string>.Failure("Group not found.");
      if (!expenses.Any())
      {
        return Response<string>.Failure("No matching expenses found.");
      }
      foreach (var expense in expenses)
      {
        expense.Status = "paid";
        expense.UpdatedAt = DateTime.UtcNow;
        await _notificationService.NotifyUserAsync(
          expense.UserId,
          "Expense Repaid",
          $"Your expense \"{expense.Title}\" in group \"{group.Name}\" has been marked as paid.",
          "repay_expense",
          expense.Id.ToString()
        );
      }
      _dbContext.IncomeExpenses.UpdateRange(expenses);
      await _dbContext.SaveChangesAsync();

      return Response<string>.Success("Repayment marked as paid for selected expenses.");
    }

    public bool IsUserInGroup(string userId, string groupName)
    {
      if (_userGroups.TryGetValue(userId, out var groups))
      {
        return groups.Contains(groupName);
      }
      return false;
    }

    public void AddUserToGroup(string userId, string groupName)
    {
      if (!_userGroups.ContainsKey(userId))
      {
        _userGroups[userId] = new HashSet<string>();
      }

      _userGroups[userId].Add(groupName);
    }

    public void RemoveUserFromGroup(string userId, string groupName)
    {
      if (_userGroups.ContainsKey(userId))
      {
        _userGroups[userId].Remove(groupName);

        if (_userGroups[userId].Count == 0)
        {
          _userGroups.TryRemove(userId, out _);
        }
      }
    }
    private async Task<string> GenerateUniqueGroupCodeAsync()
    {
      const string chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789";
      var random = new Random();

      while (true)
      {
        var code = new string(Enumerable.Repeat(chars, 6)
            .Select(s => s[random.Next(s.Length)]).ToArray());

        var exists = await _dbContext.Groups.AnyAsync(g => g.Link == code);
        if (!exists)
        {
          return code;
        }
      }
    }

  }

}