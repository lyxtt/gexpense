using System;

namespace QLCPN.DTOs;

public class MessagelikeDto
{
  public int? Id { get; set; }
  public string UserId { get; set; }
  public int Message { get; set; }
  public DateTime? LikedAt { get; set; } = DateTime.UtcNow;
}