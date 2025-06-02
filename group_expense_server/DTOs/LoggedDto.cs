using System;

namespace QLCPN.DTOs;

public class LoggedDto
{
  public required string Email { get; set; }
  public required string UserName { get; set; }
  public required string Token { get; set; }
  public required string Id { get; set; }
}
