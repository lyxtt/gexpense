using System;

namespace QLCPN.DTOs;

public class ExpenseSummaryByCategoryDto
{
  public int CategoryId { get; set; }
  public string? CategoryName { get; set; }
  public decimal TotalAmount { get; set; }
}
