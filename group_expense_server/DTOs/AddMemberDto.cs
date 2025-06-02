public class AddMemberDto
{
  public string UserId { get; set; }
  public int GroupId { get; set; }
  public string Role { get; set; } = "member";
}