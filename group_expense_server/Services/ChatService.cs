using System;
using AutoMapper;
using Microsoft.EntityFrameworkCore;
using QLCPN.Common;
using QLCPN.Data;
using QLCPN.DTOs;
using QLCPN.Models;
using QLCPN.Services.Implementations;

namespace QLCPN.Services;

public class ChatService : IChatService
{
  private readonly GroupExpenseManagementContext _dbContext;
  private readonly IMapper _mapper;
  private readonly FileUpload _fileUpload;
  public ChatService(GroupExpenseManagementContext context, IMapper mapper, FileUpload fileUpload)
  {
    _dbContext = context;
    _mapper = mapper;
    _fileUpload = fileUpload;
  }

  public async Task CleanupOldMessagesAsync()
  {
    var cutoffDate = DateTime.UtcNow.Subtract(TimeSpan.FromDays(30));

    var oldMessages = _dbContext.Messages.Where(m => m.CreatedAt < cutoffDate);

    _dbContext.Messages.RemoveRange(oldMessages);

    await _dbContext.SaveChangesAsync();
  }


  public async Task<(List<MessageDto> Messages, bool HasMore)> LoadMessagesAsync(string currentUserId, string recipientId, string messageType, int pageNumber, int pageSize)
  {
    IQueryable<Message> query = _dbContext.Messages
        .Where(m => m.Type == messageType)
        .Where(m =>
            messageType == "group"
                ? m.GroupId == int.Parse(recipientId) &&
                  (m.SenderId == currentUserId ||
                   m.ReceiverGroup.GroupMembers.Any(gm => gm.UserId == currentUserId))
                : (m.SenderId == currentUserId && m.DirectReceiverId == recipientId) ||
                  (m.SenderId == recipientId && m.DirectReceiverId == currentUserId)
        )
        .OrderByDescending(m => m.CreatedAt)
        .Skip((pageNumber - 1) * pageSize)
        .Take(pageSize);

    var messages = await query
        .Include(m => m.Media)
        .Include(m => m.MessageLikes)
        .ToListAsync();

    await MarkMessagesAsReadAsync(messages, currentUserId);

    var messageDtos = _mapper.Map<List<MessageDto>>(messages);
    bool hasMore = messages.Count == pageSize;

    return (messageDtos, hasMore);
  }

  private async Task MarkMessagesAsReadAsync(List<Message> messages, string userId)
  {
    foreach (var message in messages)
    {
      var read = await _dbContext.MessageReads
          .FirstOrDefaultAsync(m => m.MessageId == message.Id && m.UserId == userId);
      if (read != null)
      {
        read.ReadAt = DateTime.UtcNow;
      }
    }
    await _dbContext.SaveChangesAsync();
  }
  public Task<List<ConversationDto>> GetUserConversationsAsync(string userId)
  {
    throw new NotImplementedException();
  }

  public async Task<Response<bool>> LikeMessageAsync(int messageId, string userId)
  {
    Console.WriteLine($"like messsage {messageId}");
    // Kiểm tra xem user đã like message này chưa
    var existingLike = await _dbContext.MessageLikes
        .FirstOrDefaultAsync(l => l.MessageId == messageId && l.UserId == userId);

    if (existingLike != null)
    {
      _dbContext.MessageLikes.Remove(existingLike);

      await _dbContext.SaveChangesAsync();
      return Response<bool>.Success(false, "Removed like");
    }
    else
    {
      var like = new MessageLike
      {
        MessageId = messageId,
        UserId = userId,
        LikedAt = DateTime.UtcNow
      };
      await _dbContext.MessageLikes.AddAsync(like);

      await _dbContext.SaveChangesAsync();
      return Response<bool>.Success(true, "Added like");
    }

  }


  public async Task ReplyToMessageAsync(string messageType, string senderId, int replyToMessageId, string? content, IFormFile? file)
  {
    var originalMessage = await _dbContext.Messages.FirstOrDefaultAsync(m => m.Id == replyToMessageId);
    if (originalMessage == null)
      throw new Exception("Message not found.");

    var replyMessage = new Message
    {
      Content = content,
      SenderId = senderId,
      ParentMessageId = replyToMessageId,
      CreatedAt = DateTime.UtcNow
    };

    if (messageType != "group")
    {
      replyMessage.DirectReceiverId = originalMessage.SenderId;
    }

    _dbContext.Messages.Add(replyMessage);
    await _dbContext.SaveChangesAsync();

    if (file != null)
    {
      await UploadMediaAsync(file, replyMessage.Id, senderId);
    }
  }
  public async Task UploadMediaAsync(IFormFile file, int messageId, string userId)
  {
    var messageMedia = new Medium
    {
      MessageId = messageId,
      Type = file.ContentType,
      CreatedAt = DateTime.UtcNow,
      CreatedBy = userId,
    };

    messageMedia.Url = await _fileUpload.UploadAsync(file);
    await _dbContext.Media.AddAsync(messageMedia);
    await _dbContext.SaveChangesAsync();
  }
  public async Task<Response<MessageDto>> SendMessageAsync(MessageDto messageDto, IFormFile? file = null)
  {
    var message = _mapper.Map<Message>(messageDto);

    message.CreatedAt = DateTime.UtcNow;

    message.DirectReceiverId = message.Type == "direct" ? messageDto.DirectReceiverId : null;
    message.GroupId = message.Type == "group" ? messageDto.GroupId : null;

    _dbContext.Messages.Add(message);

    await _dbContext.SaveChangesAsync();
    if (file != null)
    {
      await UploadMediaAsync(file, message.Id, message.SenderId);
    }

    _dbContext.MessageReads.Add(new MessageRead
    {
      MessageId = message.Id,
      UserId = message.SenderId
    });
    await _dbContext.SaveChangesAsync();

    var resultDto = _mapper.Map<MessageDto>(message);
    return Response<MessageDto>.Success(resultDto);
  }

  public Task<Response<string>> DeleteMessageAsync(int messageId)
  {
    throw new NotImplementedException();
  }
}
