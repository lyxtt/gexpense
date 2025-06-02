using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;
using System.Text.Json.Serialization;

namespace QLCPN.Models;

public partial class IncomeExpense
{
    [Key]
    [Column("id")]
    public int Id { get; set; }

    [Column("memberId")]
    public int? MemberId { get; set; }

    [Column("groupId")]
    public int GroupId { get; set; }

    [Column("userId")]
    public string UserId { get; set; }

    [Required]
    [Column("type")]
    public required string Type { get; set; }

    [Column("categoryId")]
    public int? CategoryId { get; set; }

    [Required]
    [Column("title")]
    public required string Title { get; set; }

    [Column("amount")]
    public decimal Amount { get; set; }

    [Column("description")]
    public string? Description { get; set; }

    [Column("spentAt")]
    public DateTime? SpentAt { get; set; }

    [StringLength(255)]
    [Column("billImg")]
    public string? BillImg { get; set; }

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
    public virtual Category? Category { get; set; }

    [JsonIgnore]
    public virtual GroupMember? Member { get; set; }
}