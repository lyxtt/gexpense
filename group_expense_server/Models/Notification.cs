using System;

namespace QLCPN.Models;

using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

public class Notification
{
  [Key]
  [Column("id")]
  public int Id { get; set; }
  [Required]
  [Column("title")]
  public string Title { get; set; }

  [Column("userId")]
  public string UserId { get; set; }

  [Column("message")]
  public string Message { get; set; }

  [Column("type")]
  public string? Type { get; set; } // "group", "system", "warning"

  [Column("data")]
  public string? Data { get; set; }

  [Column("isRead")]
  public bool IsRead { get; set; } = false;

  [Column("createdAt")]
  public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

  [Column("readAt")]
  public DateTime? ReadAt { get; set; }

  public virtual User? User { get; set; }
}