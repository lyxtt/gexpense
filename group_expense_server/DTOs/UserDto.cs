using QLCPN.Models;

namespace QLCPN.DTOs
{
    public class UserDto
    {
        public required string Id { get; set; }
        public required string Email { get; set; }
        public required string UserName { get; set; }
        public string? Avatar { get; set; }
        public string Status { get; set; }
        public string? DeviceToken { get; set; }
    }
}
