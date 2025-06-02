using System.ComponentModel.DataAnnotations.Schema;
using System.Text.Json;
using Microsoft.AspNetCore.Mvc;

namespace QLCPN.DTOs;

public class GroupDto
{
  public int Id { get; set; }

  public string Name { get; set; } = string.Empty;

  public string? Avatar { get; set; }

  public string? Link { get; set; }

  public decimal? BudgetAmount { get; set; }

  public decimal? AlertThreshold { get; set; }

  public string? Status { get; set; }

  public GroupMemberDto? CurrentMember { get; set; }
}
