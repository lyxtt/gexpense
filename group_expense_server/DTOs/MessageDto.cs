using QLCPN.Models;

namespace QLCPN.DTOs
{
  public class MessageDto
  {
    public int? Id { get; set; }
    public required string SenderId { get; set; }
    public string? Type { get; set; }
    public string? DirectReceiverId { get; set; }
    public int? GroupId { get; set; }
    public string? Content { get; set; }
    public int? ParentMessageId { get; set; }
    public DateTime? CreatedAt { get; set; }
  }

}
