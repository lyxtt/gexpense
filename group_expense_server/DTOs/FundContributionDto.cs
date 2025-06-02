using System;

namespace QLCPN.DTOs;

public class FundContributionDto
{
  public int Id { get; set; }
  public int FundingId { get; set; }
  public int MemberId { get; set; }
  public string Title { get; set; }
  public decimal Amount { get; set; }
  public string? Description { get; set; }
  public DateTime? ContributionDate { get; set; }
  public DateTime? CreatedAt { get; set; }
  public DateTime? UpdatedAt { get; set; }

}
