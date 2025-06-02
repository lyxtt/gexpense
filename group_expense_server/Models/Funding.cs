using System;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;
using System.Text.Json.Serialization;

namespace QLCPN.Models;

public class Funding
{
  [Key]
  [Column("id")]
  public int Id { get; set; }

  [Column("groupId")]
  public int GroupId { get; set; }

  [StringLength(100)]
  [Column("title")]
  public required string Title { get; set; }

  [Column("totalGoal")]
  public decimal TotalGoal { get; set; }

  [Column("amountPerMember")]
  public decimal? AmountPerMember { get; set; }

  [Column("actualFund")]
  public decimal ActualFund { get; set; } = 0;

  [Column("description")]
  public string? Description { get; set; }

  [Column("deadline")]
  public DateTime? Deadline { get; set; }

  [Column("createdAt")]
  public DateTime? CreatedAt { get; set; }

  [Column("updatedAt")]
  public DateTime? UpdatedAt { get; set; }

  [Column("status")]
  public string? Status { get; set; } = "ongoing";

  [JsonIgnore]
  public virtual Group? Group { get; set; }

  [JsonIgnore]
  public virtual ICollection<FundContribution> Contributions { get; set; } = new List<FundContribution>();
}