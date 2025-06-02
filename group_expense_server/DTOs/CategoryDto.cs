using System;

namespace QLCPN.DTOs;

public class CategoryDto
{
  public int? Id { get; set; }
  public int? GroupId { get; set; }
  public string Name { get; set; } = default!;
  public string? Icon { get; set; }
  public bool IsDefault { get; set; } = false;
}
