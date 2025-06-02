using System;

namespace QLCPN.DTOs;

public class ContributionSummaryDto
{
  public string UserId { get; set; } = null!;
  public string UserName { get; set; } = null!;
  public decimal TotalAmount { get; set; }
}
