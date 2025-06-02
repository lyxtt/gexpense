using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;
using System.Text.Json.Serialization;

namespace QLCPN.Models;

public partial class Medium
{
    [Key]
    [Column("id")]
    public int Id { get; set; }

    [Column("messageId")]
    public int? MessageId { get; set; }

    [StringLength(50)]
    [Column("type")]
    public string? Type { get; set; }

    [StringLength(255)]
    [Column("url")]
    public string? Url { get; set; }

    [Column("createdAt")]
    public DateTime? CreatedAt { get; set; }

    [Column("updatedAt")]
    public DateTime? UpdatedAt { get; set; }

    [Column("createdBy")]
    public string? CreatedBy { get; set; }

    [Column("updatedBy")]
    public string? UpdatedBy { get; set; }

    [JsonIgnore]
    public virtual Message? Message { get; set; }
}