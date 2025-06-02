using System;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;
using System.Text.Json.Serialization;

namespace QLCPN.Models;

public class MessageRead
{
  [Key]
  [Column("id")]
  public int Id { get; set; }

  [Column("messageId")]
  public int MessageId { get; set; }

  [Column("userId")]
  public string? UserId { get; set; }

  [Column("readAt")]
  public DateTime? ReadAt { get; set; }

  [JsonIgnore]
  public virtual Message Message { get; set; }

  [JsonIgnore]
  public virtual User? User { get; set; }
}
