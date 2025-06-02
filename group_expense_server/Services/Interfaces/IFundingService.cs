using System;
using QLCPN.Common;
using QLCPN.DTOs;

namespace QLCPN.Services.Interfaces;

public interface IFundingService
{
  Task<Response<List<FundingDto>>> GetFundingsAsync(int groupId);
  Task<Response<FundingDto>> CreateFundingAsync(int groupId, FundingDto dto);
  Task<Response<string>> AddContributionAsync(int groupId, int fundingId, string userId, FundContributionDto dto, IFormFile? transactionImg);
  Task<Response<string>> AddContributionsAsync(int groupId, int fundingId, FundContributionDto dto, string userId, List<string> userIds, IFormFile? transactionImg);
  Task<Response<List<FundContributionDto>>> GetContributionsAsync(int groupId, int fundingId);
  Task<Response<string>> DeleteFundContributionAsync(int groupId, int fundingId, string userId);
  Task<Response<List<ContributionSummaryDto>>> GetContributionSummaryAsync(int groupId, int fundingId);
  Task<Response<FundingDto>> UpdateFundingAsync(int groupId, int fundingId, FundingDto dto);
  Task<Response<List<GroupMemberDto>>> GetUnpaidMembersAsync(int groupId, int fundingId);
}
