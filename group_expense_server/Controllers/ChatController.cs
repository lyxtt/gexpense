using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using QLCPN.Extensions;
using QLCPN.DTOs;
using QLCPN.Services;

namespace QLCPN.Controllers
{
    [Route("api/chat")]
    [ApiController]
    [Authorize]
    public class ChatController : ControllerBase
    {
        private readonly IChatService _chatService;
        public ChatController(IChatService chatService)
        {
            _chatService = chatService;
        }
        [HttpPost("messages")]
        public async Task<IActionResult> SendMessage([FromForm] MessageDto dto, [FromForm] IFormFile? file)
        {
            var result = await _chatService.SendMessageAsync(dto, file);
            Console.WriteLine("message sent");
            return Ok(result);
        }

        [HttpPost("messages/reply")]
        public async Task<IActionResult> ReplyToMessage([FromForm] string messageType, [FromForm] string senderId, [FromForm] int replyToMessageId, [FromForm] string? content, [FromForm] IFormFile? file)
        {
            try
            {
                await _chatService.ReplyToMessageAsync(messageType, senderId, replyToMessageId, content, file);
                return Ok("Reply message");
            }
            catch (Exception ex)
            {
                // Log lỗi nếu cần
                return BadRequest(new { success = false, error = ex.Message });
            }
        }
        [HttpDelete("messages/{messageId}")]
        public async Task<IActionResult> DeleteMessage(int messageId)
        {
            await _chatService.DeleteMessageAsync(messageId);
            return NoContent();
        }
        [HttpPost("messages/{messageId}/likes")]
        public async Task<IActionResult> LikeMessage(int messageId)
        {
            var userId = User.GetUserId().ToString();
            var result = await _chatService.LikeMessageAsync(messageId, userId);
            return Ok(result);
        }
    }
}
