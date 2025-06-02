namespace QLCPN.DTOs
{
  public class SendMessageRequest
  {
    public int SenderId { get; set; }
    public string? Type { get; set; }
    public int? ReceiverId { get; set; }
    public int? GroupId { get; set; }
    public string? Content { get; set; }
    public int? ParentMessageId { get; set; }
    public List<MediaDto>? Attachments { get; set; }
  }

}
