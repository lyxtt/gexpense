using System;
using QLCPN.Models;

namespace QLCPN.DTOs;

public class GroupMemberDto
{
  public int Id { get; set; }
  public int GroupId { get; set; }
  public string UserId { get; set; }
  public string? Role { get; set; }
  public DateTime? JoinedAt { get; set; }
  public string? Status { get; set; }
  public string? UserName { get; set; }
}

