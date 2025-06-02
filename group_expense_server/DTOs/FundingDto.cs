using System;

namespace QLCPN.DTOs;

public class FundingDto
{
  public int Id { get; set; }
  public string Title { get; set; } = null!;
  public int GroupId { get; set; }
  public decimal TotalGoal { get; set; }
  public decimal? ActualFund { get; set; } = 0;
  public decimal? AmountPerMember { get; set; }
  public DateTime? Deadline { get; set; }
  public string? Description { get; set; }
  public string? Status { get; set; }
  public DateTime? CreatedAt { get; set; }
  public DateTime? UpdatedAt { get; set; }
}
