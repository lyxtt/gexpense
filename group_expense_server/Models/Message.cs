using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;
using System.Text.Json.Serialization;

namespace QLCPN.Models;

public partial class Message
{
    [Key]
    [Column("id")]
    public int Id { get; set; }

    [Column("senderId")]
    public string? SenderId { get; set; }

    [StringLength(50)]
    [Column("type")]
    public string? Type { get; set; }

    [Column("groupId")]
    public int? GroupId { get; set; }

    [Column("directReceiverId")]
    public string? DirectReceiverId { get; set; }

    [Column("content")]
    public string? Content { get; set; }

    [Column("isPinned")]
    public bool? IsPinned { get; set; }

    [Column("deliveredAt")]
    public DateTime? DeliveredAt { get; set; }

    [Column("parentMessageId")]
    public int? ParentMessageId { get; set; }

    [Column("createdAt")]
    public DateTime? CreatedAt { get; set; }

    [Column("updatedAt")]
    public DateTime? UpdatedAt { get; set; }

    [JsonIgnore]
    public virtual ICollection<Message> InverseParentMessage { get; set; } = new List<Message>();

    [JsonIgnore]
    public virtual ICollection<Medium> Media { get; set; } = new List<Medium>();

    [JsonIgnore]
    public virtual ICollection<MessageLike> MessageLikes { get; set; } = new List<MessageLike>();

    [JsonIgnore]
    public virtual Message? ParentMessage { get; set; }

    [JsonIgnore]
    public virtual User? Sender { get; set; }

    [JsonIgnore]
    public virtual User? DirectReceiver { get; set; }

    [JsonIgnore]
    public virtual Group? ReceiverGroup { get; set; }

    [JsonIgnore]
    public virtual ICollection<MessageRead> MessageRead { get; set; } = new List<MessageRead>();
}