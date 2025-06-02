using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;
using System.Text.Json.Serialization;

namespace QLCPN.Models;

public partial class FundContribution
{
    [Key]
    [Column("id")]
    public int Id { get; set; }

    [Column("fundingId")]
    public int FundingId { get; set; }

    [Column("memberId")]
    public int MemberId { get; set; }

    [Column("groupId")]
    public int GroupId { get; set; }

    [Column("userId")]
    public string UserId { get; set; }

    [StringLength(100)]
    [Column("title")]
    public string? Title { get; set; }

    [Column("transactionImg")]
    public string? TransactionImg { get; set; }

    [Column("amount")]
    public decimal Amount { get; set; }

    [Column("description")]
    public string? Description { get; set; }

    [Column("contributionDate")]
    public DateTime? ContributionDate { get; set; }

    [Column("createdAt")]
    public DateTime? CreatedAt { get; set; }

    [Column("updatedAt")]
    public DateTime? UpdatedAt { get; set; }

    [JsonIgnore]
    public virtual GroupMember? Member { get; set; }
    [JsonIgnore]
    public virtual Group? Group { get; set; }
    [JsonIgnore]
    public virtual User? User { get; set; }

    [JsonIgnore]
    public virtual Funding? Funding { get; set; }
}