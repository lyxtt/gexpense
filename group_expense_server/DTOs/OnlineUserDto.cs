using System;

namespace QLCPN.DTOs;

public class OnlineUserDto
{
  public int Id { get; set; }
  public string? ConnectionId { get; set; }
  public string? UserName { get; set; }
  public string? Avatar { get; set; }
  public bool IsOnline { get; set; }
  public OnlineChatDto? chatRooms { get; set; }
}
