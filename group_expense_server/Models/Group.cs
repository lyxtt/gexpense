using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;
using System.Text.Json.Serialization;

namespace QLCPN.Models;

public partial class Group
{
    [Key]
    [Column("id")]
    public int Id { get; set; }

    [Required]
    [StringLength(100)]
    [Column("name")]
    public required string Name { get; set; }

    [StringLength(255)]
    [Column("avatar")]
    public string? Avatar { get; set; }

    [Column("description")]
    public string? Description { get; set; }

    [StringLength(255)]
    [Column("link")]
    public string? Link { get; set; }

    [Column("budgetAmount")]
    public decimal? BudgetAmount { get; set; }

    [Column("alertThreshold")]
    public decimal? AlertThreshold { get; set; }

    [StringLength(50)]
    [Column("status")]
    public required string Status { get; set; }

    [Column("createdAt")]
    public DateTime? CreatedAt { get; set; }

    [Column("updatedAt")]
    public DateTime? UpdatedAt { get; set; }

    [Column("createdBy")]
    public string? CreatedBy { get; set; }

    [Column("updatedBy")]
    public string? UpdatedBy { get; set; }

    [JsonIgnore]
    public virtual ICollection<Category> Categories { get; set; } = new List<Category>();

    [JsonIgnore]
    public virtual ICollection<GroupMember> GroupMembers { get; set; } = new List<GroupMember>();
    [JsonIgnore]
    public virtual ICollection<IncomeExpense> IncomeExpenses { get; set; } = new List<IncomeExpense>();
    [JsonIgnore]
    public virtual ICollection<Message> Messages { get; set; } = new List<Message>();

    [JsonIgnore]
    public virtual ICollection<Funding> Fundings { get; set; } = new List<Funding>();
}