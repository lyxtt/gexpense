using System;

namespace QLCPN.DTOs;

public class OnlineChatDto
{
  public string? Id { get; set; }
  public string? ChatName { get; set; }
  public string? Avatar { get; set; }
  public bool? IsOnline { get; set; }
  public int UnreadCount { get; set; }
  public string Type { get; set; } = "private";
}
