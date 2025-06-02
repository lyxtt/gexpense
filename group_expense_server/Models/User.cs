using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;
using System.Text.Json.Serialization;
using Microsoft.AspNetCore.Identity;

namespace QLCPN.Models;

public class User : IdentityUser
{
    [Column("avatar")]
    [StringLength(255)]
    public string? Avatar { get; set; }

    [Column("status")]
    [StringLength(50)]
    public string? Status { get; set; }

    [Column("deviceToken")]
    [StringLength(255)]
    public string? DeviceToken { get; set; }

    [Column("verifyCode")]
    public string? VerifyCode { get; set; }

    [Column("createdAt")]
    public DateTime? CreatedAt { get; set; }

    [Column("updatedAt")]
    public DateTime? UpdatedAt { get; set; } = DateTime.UtcNow;

    [JsonIgnore]
    public virtual ICollection<GroupMember> GroupMembers { get; set; } = new List<GroupMember>();

    [JsonIgnore]
    public virtual ICollection<IncomeExpense> IncomeExpenses { get; set; } = new List<IncomeExpense>();

    [JsonIgnore]
    public virtual ICollection<Message> Messages { get; set; } = new List<Message>();

    [JsonIgnore]
    public virtual ICollection<MessageLike> MessageLikes { get; set; } = new List<MessageLike>();

    [JsonIgnore]
    public virtual ICollection<Message> ReceivedMessages { get; set; } = new List<Message>();

    [JsonIgnore]
    public virtual ICollection<MessageRead> MessageReads { get; set; } = new List<MessageRead>();

    [JsonIgnore]
    public virtual ICollection<Notification> Notifications { get; set; } = new List<Notification>();
}