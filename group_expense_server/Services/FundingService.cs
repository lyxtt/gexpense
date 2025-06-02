using System;
using System.Text.Json;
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

public class FundingService : IFundingService
{
  private readonly GroupExpenseManagementContext _dbContext;
  private readonly IMapper _mapper;
  private readonly FileUpload _fileUpload;
  private readonly INotificationService _notificationService;
  private readonly IGroupMemberService _groupMemberService;

  public FundingService(GroupExpenseManagementContext dbContext, IMapper mapper, FileUpload fileUpload, INotificationService notificationService, IGroupMemberService groupMemberService)
  {
    _dbContext = dbContext;
    _mapper = mapper;
    _fileUpload = fileUpload;
    _notificationService = notificationService;
    _groupMemberService = groupMemberService;
  }
  public async Task<Response<string>> AddContributionsAsync(int groupId, int fundingId, FundContributionDto dto, string userId, List<string> userIds, IFormFile? transactionImg)
  {
    var funding = await _dbContext.Fundings
      .Include(f => f.Group)
      .FirstOrDefaultAsync(f => f.GroupId == groupId && f.Id == fundingId);
    if (funding == null) return Response<string>.Failure("Funding not found.");

    var members = await _dbContext.GroupMembers
        .Include(m => m.User)
        .Where(gm => gm.GroupId == groupId && userIds.Contains(gm.UserId))
        .ToListAsync();

    var contributions = new List<FundContribution>();
    string? uploadedImage = null;

    if (transactionImg != null)
    {
      // Chỉ upload 1 lần, dùng cho mọi bản ghi
      uploadedImage = await _fileUpload.UploadAsync(transactionImg);
    }
    var totalContribution = dto.Amount * members.Count;
    foreach (var member in members)
    {
      var contribution = new FundContribution
      {
        FundingId = fundingId,
        MemberId = member.Id,
        Amount = dto.Amount,
        GroupId = groupId,
        UserId = member.UserId,
        Title = dto.Title,
        Description = dto.Description ?? "",
        ContributionDate = dto.ContributionDate ?? DateTime.UtcNow,
        CreatedAt = DateTime.UtcNow,
        TransactionImg = uploadedImage
      };
      contributions.Add(contribution);

    }

    funding.ActualFund += totalContribution;
    funding.Group.BudgetAmount += totalContribution;
    await _dbContext.FundContributions.AddRangeAsync(contributions);
    _dbContext.Fundings.Update(funding);
    _dbContext.Groups.Update(funding.Group);
    await _dbContext.SaveChangesAsync();
    Console.WriteLine("added contributions");
    var contributorNames = string.Join(", ", members.Select(m => m.User.UserName));

    await _notificationService.NotifyGroupAsync(
        groupId,
        title: "New Fund Contribution",
        message: $"{contributorNames} contributed {totalContribution:N0} to \"{funding.Title}\".",
        type: "funding_contribution",
        data: funding.Id.ToString(),
        excludeUserId: userId
    );
    return Response<string>.Success("Contributions added successfully.");
  }

  public async Task<Response<string>> AddContributionAsync(int groupId, int fundingId, string userId, FundContributionDto dto, IFormFile? transactionImg)
  {
    var funding = await _dbContext.Fundings.Include(f => f.Group).FirstOrDefaultAsync(f => f.GroupId == groupId && f.Id == fundingId);
    if (funding == null) return Response<string>.Failure("Funding not found.");

    var member = await _dbContext.GroupMembers.Include(gm => gm.User).FirstOrDefaultAsync(gm => gm.GroupId == groupId && gm.UserId == userId);
    if (member == null) return Response<string>.Failure("Member not found!");
    funding.ActualFund += dto.Amount;
    funding.Group.BudgetAmount += dto.Amount;
    var contribution = new FundContribution
    {
      FundingId = fundingId,
      MemberId = member.Id,
      Amount = dto.Amount,
      GroupId = groupId,
      UserId = userId,
      Title = dto.Title,
      Description = dto.Description,
      ContributionDate = dto.ContributionDate ?? DateTime.UtcNow,
      CreatedAt = DateTime.UtcNow,
    };
    if (transactionImg != null)
    {
      contribution.TransactionImg = await _fileUpload.UploadAsync(transactionImg);
      Console.WriteLine(contribution.TransactionImg);
    }
    _dbContext.FundContributions.Add(contribution);
    _dbContext.Fundings.Update(funding);
    _dbContext.Groups.Update(funding.Group);
    await _dbContext.SaveChangesAsync();
    await _notificationService.NotifyGroupAsync(
        groupId,
        title: "New Fund Contribution",
        message: $"{member.User.UserName} contributed {dto.Amount:N0} to \"{funding.Title}\".",
        type: "funding_contribution",
        data: funding.Id.ToString(),
        excludeUserId: userId
    );
    return Response<string>.Success("Contribution added successfully.");
  }

  public async Task<Response<FundingDto>> CreateFundingAsync(int groupId, FundingDto dto)
  {

    var funding = _mapper.Map<Funding>(dto);
    Console.WriteLine(JsonSerializer.Serialize(funding, new JsonSerializerOptions { WriteIndented = true }));
    funding.CreatedAt = DateTime.UtcNow;
    funding.Status = "ongoing";
    await _dbContext.Fundings.AddAsync(funding);
    await _dbContext.SaveChangesAsync();
    await _notificationService.NotifyGroupAsync(
      groupId,
      title: "New Fund Created",
      message: $"A new fund \"{funding.Title}\" has been created.",
      type: "funding_create",
      data: funding.Id.ToString(),
      null
  );


    return Response<FundingDto>.Success(_mapper.Map<FundingDto>(funding), "Funding created successfully");
  }
  public async Task<Response<FundingDto>> UpdateFundingAsync(int groupId, int fundingId, FundingDto dto)
  {
    var funding = await _dbContext.Fundings.FirstOrDefaultAsync(f => f.Id == fundingId && f.GroupId == groupId);
    if (funding == null)
      return Response<FundingDto>.Failure("Funding not found.");

    funding.Title = dto.Title;
    funding.Description = dto.Description;
    funding.UpdatedAt = DateTime.UtcNow;
    funding.Status = dto.Status;
    await _dbContext.SaveChangesAsync();
    await _notificationService.NotifyGroupAsync(
      groupId,
      title: "Fund Updated",
      message: $"The fund \"{funding.Title}\" has been updated.",
      type: "funding_update",
      data: funding.Id.ToString(),
      null
  );
    Console.WriteLine(funding.Status);
    return Response<FundingDto>.Success(_mapper.Map<FundingDto>(funding));
  }

  public async Task<Response<string>> DeleteFundContributionAsync(int groupId, int fundingId, string userId)
  {
    var contribution = await _dbContext.FundContributions
        .Include(c => c.Funding)
        .ThenInclude(f => f.Group)
        .FirstOrDefaultAsync(f => f.Id == fundingId && f.GroupId == groupId && f.UserId == userId);

    if (contribution == null)
      return Response<string>.Failure("Contribution not found.");

    using var transaction = await _dbContext.Database.BeginTransactionAsync();
    try
    {
      if (!string.IsNullOrEmpty(contribution.TransactionImg))
      {
        await _fileUpload.DeleteAsync(contribution.TransactionImg);
      }

      var funding = contribution.Funding;
      var group = funding.Group;

      funding.ActualFund -= contribution.Amount;
      if (group != null)
      {
        group.BudgetAmount -= contribution.Amount;
        _dbContext.Groups.Update(group);
      }
      _dbContext.Fundings.Update(funding);

      _dbContext.FundContributions.Remove(contribution);

      await _dbContext.SaveChangesAsync();
      await transaction.CommitAsync();
      await _notificationService.NotifyGroupAsync(
          groupId,
          title: "Fund Contribution Deleted",
          message: $"A contribution to \"{contribution.Funding.Title}\" has been deleted.",
          type: "funding_contribution_delete",
          data: funding.Id.ToString(),
          excludeUserId: userId
      );
      return Response<string>.Success("Contribution deleted successfully.");
    }
    catch (Exception ex)
    {
      await transaction.RollbackAsync();
      Console.Error.WriteLine($"Error deleting contribution: {ex.Message}");
      return Response<string>.Failure("An error occurred while deleting contribution.");
    }
  }

  public async Task<Response<List<FundContributionDto>>> GetContributionsAsync(int groupId, int fundingId)
  {
    var fundingExists = await _dbContext.Fundings.AnyAsync(f => f.Id == fundingId && f.GroupId == groupId);
    if (!fundingExists)
      return Response<List<FundContributionDto>>.Failure("Funding not found.");

    var contributions = await _dbContext.FundContributions
        .AsNoTracking()
        .Include(c => c.Member)
        .Where(c => c.FundingId == fundingId)
        .ToListAsync();

    return Response<List<FundContributionDto>>.Success(_mapper.Map<List<FundContributionDto>>(contributions));
  }

  public async Task<Response<List<ContributionSummaryDto>>> GetContributionSummaryAsync(int groupId, int fundingId)
  {
    var funding = await _dbContext.Fundings.FirstOrDefaultAsync(f => f.Id == fundingId && f.GroupId == groupId);
    if (funding == null)
      return Response<List<ContributionSummaryDto>>.Failure("Funding not found.");

    var summaries = await _dbContext.FundContributions
        .Where(fc => fc.FundingId == fundingId && fc.GroupId == groupId)
        .GroupBy(fc => new { fc.UserId, fc.Member.User.UserName })
        .Select(g => new ContributionSummaryDto
        {
          UserId = g.Key.UserId,
          UserName = g.Key.UserName,
          TotalAmount = g.Sum(fc => fc.Amount)
        })
        .ToListAsync();

    return Response<List<ContributionSummaryDto>>.Success(summaries);
  }


  public async Task<Response<List<FundingDto>>> GetFundingsAsync(int groupId)
  {
    var fundings = await _dbContext.Fundings
            .AsNoTracking()
            .Where(f => f.GroupId == groupId)
            .ToListAsync();

    return Response<List<FundingDto>>.Success(_mapper.Map<List<FundingDto>>(fundings));
  }
  public async Task<Response<List<GroupMemberDto>>> GetUnpaidMembersAsync(int groupId, int fundingId)
  {

    // Console.WriteLine("get unpaid member");
    var contributedUserIds = _dbContext.FundContributions
                     .Where(fc => fc.FundingId == fundingId)
                     .Select(fc => fc.MemberId);

    // Console.WriteLine(JsonSerializer.Serialize(contributedUserIds, new JsonSerializerOptions { WriteIndented = true }));
    var unpaidMembers = await _dbContext.GroupMembers
    .Where(gm => gm.GroupId == groupId && !contributedUserIds.Contains(gm.Id))
    .Include(gm => gm.User)
    .ToListAsync();
    // Console.WriteLine(JsonSerializer.Serialize(unpaidMembers, new JsonSerializerOptions { WriteIndented = true }));
    return Response<List<GroupMemberDto>>.Success(_mapper.Map<List<GroupMemberDto>>(unpaidMembers));
  }
}
