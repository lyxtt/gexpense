using System;

namespace QLCPN.DTOs;

public class ExpenseDto
{
  public int? Id { get; set; }
  public string? Avatar { get; set; }
  public int MemberId { get; set; }
  public int GroupId { get; set; }
  public string UserId { get; set; }
  public string? Type { get; set; } // "expense" hoặc "income"
  public int? CategoryId { get; set; }
  public string? CategoryName { get; set; }
  public required string Title { get; set; }
  public decimal Amount { get; set; }
  public string? Description { get; set; }
  public DateTime? SpentAt { get; set; }
  public string? BillImg { get; set; }
  public string? Status { get; set; }
}
