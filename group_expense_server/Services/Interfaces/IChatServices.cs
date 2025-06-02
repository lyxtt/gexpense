using QLCPN.Common;
using QLCPN.DTOs;
using QLCPN.Models;

namespace QLCPN.Services
{
  public interface IChatService
  {
    Task<Response<MessageDto>> SendMessageAsync(MessageDto messageDto, IFormFile? file = null);
    Task<Response<bool>> LikeMessageAsync(int messageId, string userId);
    Task ReplyToMessageAsync(string messageType, string senderId, int replyToMessageId, string? content, IFormFile? file);
    Task<(List<MessageDto> Messages, bool HasMore)> LoadMessagesAsync(string userId, string recipientId, string messageType, int pageNumber, int pageSize);
    Task<Response<string>> DeleteMessageAsync(int messageId);
    Task CleanupOldMessagesAsync();
    Task<List<ConversationDto>> GetUserConversationsAsync(string userId);
  }

}