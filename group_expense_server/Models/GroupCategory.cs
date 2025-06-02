using System;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;
using System.Text.Json.Serialization;

namespace QLCPN.Models;

public class GroupCategory
{
  [Key]
  [Column("id")]
  public int Id { get; set; }
  [Required]
  [Column("categoryId")]
  public int CategoryId { get; set; }
  [Required]
  [Column("groupId")]
  public int GroupId { get; set; }
  [JsonIgnore]
  public virtual Group? Group { get; set; }
  [JsonIgnore]
  public virtual Category? Category { get; set; }

  [JsonIgnore]
  public virtual ICollection<IncomeExpense> IncomeExpenses { get; set; } = new List<IncomeExpense>();
}
