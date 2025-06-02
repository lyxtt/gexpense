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
    [Route("api/groups/{groupId}/fundings")]
    [ApiController]
    [Authorize]
    public class FundingsController : ControllerBase
    {
        private readonly IFundingService _fundingService;

        public FundingsController(IFundingService fundingService)
        {
            _fundingService = fundingService;
        }

        [HttpGet]
        public async Task<IActionResult> GetFundings(int groupId)
            => HandleResult(await _fundingService.GetFundingsAsync(groupId));

        [HttpPost]
        public async Task<IActionResult> CreateFunding(int groupId, [FromBody] FundingDto dto)
            => HandleResult(await _fundingService.CreateFundingAsync(groupId, dto));

        [HttpPost("{fundingId}/contributions")]
        public async Task<IActionResult> AddContribution(int groupId, int fundingId, [FromForm] FundContributionDto dto, [FromForm] string userIds, [FromForm] IFormFile? transactionImg)
        {
            Console.WriteLine("add contributions");
            List<string> userIdsList = JsonSerializer.Deserialize<List<string>>(userIds, new JsonSerializerOptions
            {
                PropertyNameCaseInsensitive = true
            });
            var userId = User.GetUserId().ToString();
            return HandleResult(await _fundingService.AddContributionsAsync(groupId, fundingId, dto, userId, userIdsList, transactionImg));
        }

        [HttpGet("{fundingId}/contributions")]
        public async Task<IActionResult> GetContributions(int groupId, int fundingId)
            => HandleResult(await _fundingService.GetContributionsAsync(groupId, fundingId));
        [HttpPut("{fundingId}")]
        public async Task<IActionResult> UpdateFunding(int groupId, int fundingId, [FromBody] FundingDto dto)
            => HandleResult(await _fundingService.UpdateFundingAsync(groupId, fundingId, dto));

        [HttpDelete("{fundingId}")]
        public async Task<IActionResult> Delete(int groupId, int fundingId)
        {
            var userId = User.GetUserId().ToString();
            var result = await _fundingService.DeleteFundContributionAsync(groupId, fundingId, userId);
            return HandleResult(result);
        }
        [HttpGet("{fundingId}/unpaid-members")]
        public async Task<IActionResult> GetUnpaidMembersAsync(int groupId, int fundingId)
        {
            var userId = User.GetUserId().ToString();
            var result = await _fundingService.GetUnpaidMembersAsync(groupId, fundingId);
            return HandleResult(result);
        }
        [HttpGet("{fundingId}/contributions/summary")]
        public async Task<IActionResult> GetContributionSummary(int groupId, int fundingId)
            => HandleResult(await _fundingService.GetContributionSummaryAsync(groupId, fundingId));
        private IActionResult HandleResult<T>(Response<T> response, IActionResult? successOverride = null)
        {
            if (!response.IsSuccess)
                return BadRequest(response);

            return successOverride ?? Ok(response);
        }
    }
}
