using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;
using System.Text.Json.Serialization;

namespace QLCPN.Models;

public partial class GroupMember
{
    [Key]
    [Column("id")]
    public int Id { get; set; }

    [Required]
    [Column("userId")]
    public required string UserId { get; set; }

    [Required]
    [Column("groupId")]
    public int GroupId { get; set; }

    [Required]
    [Column("role")]
    public string? Role { get; set; }

    [Column("joinedAt")]
    public DateTime? JoinedAt { get; set; }

    [StringLength(50)]
    [Column("status")]
    public string? Status { get; set; }

    [Column("createdAt")]
    public DateTime? CreatedAt { get; set; }

    [Column("updatedAt")]
    public DateTime? UpdatedAt { get; set; }

    [Column("createdBy")]
    public string? CreatedBy { get; set; }

    [Column("updatedBy")]
    public string? UpdatedBy { get; set; }

    [JsonIgnore]
    public virtual Group? Group { get; set; }

    [JsonIgnore]
    public virtual User? User { get; set; }

    [JsonIgnore]
    public virtual ICollection<FundContribution> FundContributions { get; set; } = new List<FundContribution>();

    [JsonIgnore]
    public virtual ICollection<IncomeExpense> IncomeExpenseMembers { get; set; } = new List<IncomeExpense>();
}