
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;
using System.Text.Json.Serialization;

namespace QLCPN.Models;

public partial class Category
{
    [Key]
    [Column("id")]
    public int Id { get; set; }
    [Required]
    [StringLength(100)]
    [Column("name")]
    public required string Name { get; set; }

    [StringLength(100)]
    [Column("icon")]
    public string? Icon { get; set; }

    [Column("createdAt")]
    public DateTime? CreatedAt { get; set; }

    [Column("updatedAt")]
    public DateTime? UpdatedAt { get; set; }

    [Column("createdBy")]
    public string? CreatedBy { get; set; }

    [Column("updatedBy")]
    public string? UpdatedBy { get; set; }
    [Column("isDefault")]
    public bool IsDefault { get; set; } = false;
    [JsonIgnore]
    public virtual List<GroupCategory> GroupCategories { get; set; } = new List<GroupCategory>();
    [JsonIgnore]
    public virtual List<IncomeExpense> IncomeExpenses { get; set; } = new List<IncomeExpense>();

}
