using System;

namespace QLCPN.Services.Interfaces;

public interface ITokenService
{
  public string GenerateToken(string userId, string userName);
}
