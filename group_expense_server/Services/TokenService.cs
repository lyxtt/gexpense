using System;
using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using System.Text;
using Microsoft.IdentityModel.Tokens;
using QLCPN.Services.Interfaces;

namespace QLCPN.Services;

public class TokenService : ITokenService
{
  private readonly IConfiguration _configuration;
  public TokenService(IConfiguration configuration)
  {
    _configuration = configuration;
  }
  public string GenerateToken(string userId, string userName)
  {
    var tokenHandler = new JwtSecurityTokenHandler();
    var key = Encoding.ASCII.GetBytes(_configuration["JWTSetting:SecurityKey"]!);
    var claim = new List<Claim>
    {
      new Claim(ClaimTypes.NameIdentifier, userId),
      new Claim(ClaimTypes.Name, userName)
    };
    var tokenDescripter = new SecurityTokenDescriptor
    {
      Subject = new ClaimsIdentity(claim),
      Expires = DateTime.UtcNow.AddDays(1),
      SigningCredentials = new SigningCredentials(new SymmetricSecurityKey(key), SecurityAlgorithms.HmacSha256)
    };

    var token = tokenHandler.CreateToken(tokenDescripter);
    return tokenHandler.WriteToken(token);
  }

}
