using System;

namespace QLCPN.DTOs;

public class NotificationRequest
{
  public List<string> Tokens { get; set; }
  public string Title { get; set; } = "";
  public string Body { get; set; }
  public Dictionary<string, string> Data { get; set; }
}
