using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;
using System.Text.Json.Serialization;

namespace QLCPN.Models;

public partial class MessageLike
{
    [Key]
    [Column("id")]
    public int Id { get; set; }

    [Column("messageId")]
    public required int MessageId { get; set; }

    [Column("userId")]
    public required string UserId { get; set; }

    [Column("likedAt")]
    public DateTime? LikedAt { get; set; }

    [JsonIgnore]
    public virtual Message? Message { get; set; }

    [JsonIgnore]
    public virtual User? User { get; set; }
}