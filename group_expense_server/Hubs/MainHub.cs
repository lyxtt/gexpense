using System.Collections.Concurrent;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.SignalR;
using Microsoft.EntityFrameworkCore;
using Newtonsoft.Json;
using QLCPN.Data;
using QLCPN.DTOs;
using QLCPN.Extensions;
using QLCPN.Models;
using QLCPN.Services;
namespace QLCPN.Hubs
{
  [Authorize]
  public class MainHub : Hub
  {
    private readonly IGroupService _groupService;
    private readonly IChatService _chatService;
    private readonly UserManager<User> _userManager;
    private readonly GroupExpenseManagementContext _context;
    public static readonly ConcurrentDictionary<string, OnlineUserDto> onlineUsers = new();
    public MainHub(IGroupService groupService, IChatService chatService, UserManager<User> userManager, GroupExpenseManagementContext context)
    {
      _groupService = groupService;
      _chatService = chatService;
      _userManager = userManager;
      _context = context;
    }

    public override async Task OnConnectedAsync()
    {
      Console.WriteLine(">>> OnConnectedAsync called");
      var httpContext = Context.GetHttpContext();
      var userName = Context.User!.Identity!.Name!;
      var userId = Context.UserIdentifier;
      // var userId = httpContext?.Request.Query["senderId"].ToString();
      var connectionId = Context.ConnectionId;

      // Lấy user từ database
      var currentUser = await _userManager.FindByNameAsync(userName);

      // Cập nhật danh sách online
      if (onlineUsers.ContainsKey(userName))
      {
        onlineUsers[userName].ConnectionId = connectionId;
      }
      else
      {
        var user = new OnlineUserDto
        {
          ConnectionId = connectionId,
          UserName = userName,
          Avatar = currentUser?.Avatar
        };
        onlineUsers.TryAdd(userName, user);
      }
      var groups = await _groupService.GetGroupsByUserIdAsync(userId);
      foreach (var group in groups.Data)
      {
        _groupService.AddUserToGroup(userId, group.Id.ToString());
        await Groups.AddToGroupAsync(Context.ConnectionId, group.Id.ToString());
      }
      var chatList = await GetChatRoomsByUserId(userId!);
      await Clients.Caller.SendAsync("UserChats", chatList);
      await base.OnConnectedAsync();
      // await Clients.All.SendAsync("OnlineUsers", onlineUsers);
    }
    public override async Task OnDisconnectedAsync(Exception exception)
    {

      var userName = Context.User!.Identity!.Name!;
      var userId = Context.UserIdentifier;
      if (!string.IsNullOrEmpty(userName))
      {
        onlineUsers.TryRemove(userName, out _);
      }
      Console.WriteLine("Disconnected");
      var groups = await _groupService.GetGroupsByUserIdAsync(userId);
      foreach (var group in groups.Data)
      {
        _groupService.RemoveUserFromGroup(userId, group.Id.ToString());
      }
      await base.OnDisconnectedAsync(exception);
    }
    /****************************GROUP SERVICES START**************************************************/
    // public async Task<List<GroupDto>> GetGroupsByUserIdAsync(string userId)
    // {
    //   // Console.WriteLine(userId);
    //   var groups = await _groupService.GetGroupsByUserIdAsync(userId);
    //   Console.WriteLine(JsonConvert.SerializeObject(groups, Formatting.Indented));
    //   return groups.ToList();
    // }
    // public async Task UpdateGroup(GroupDto groupDto, IFormFile? newAvatar)
    // {
    //   Console.WriteLine("update group....");
    //   Console.WriteLine(JsonConvert.SerializeObject(groupDto, Formatting.Indented));
    //   var isUpdatedGroup = await _groupService.UpdateGroupAsync(groupDto.Id, groupDto, newAvatar);
    //   if (isUpdatedGroup)
    //   {
    //     var memberUserIds = groupDto.Members.Select(m => m.UserId).ToList();
    //     await Clients.Users(memberUserIds).SendAsync("GroupUpdated", groupDto);
    //   }
    //   else
    //   {
    //     await Clients.Caller.SendAsync("GroupUpdated", "Update group fail!");
    //   }
    // }
    public async Task JoinGroup(string groupId)
    {
      var userId = Context.UserIdentifier;
      var connectionId = Context.ConnectionId;
      bool alreadyInGroup = _groupService.IsUserInGroup(userId, groupId);

      if (!alreadyInGroup)
      {
        _groupService.AddUserToGroup(userId, groupId); // Lưu vào DB
        await Groups.AddToGroupAsync(connectionId, groupId);
      }

    }

    public async Task LeaveGroup(string groupId)
    {
      _groupService.RemoveUserFromGroup(Context.UserIdentifier, groupId);
      await Groups.RemoveFromGroupAsync(Context.ConnectionId, groupId);
    }
    // public async Task CreateGroup(GroupDto group)
    // {
    //   await _groupService.CreateGroupAsync(group);
    //   await Clients.All.SendAsync("GroupCreated", group);
    // }
    /****************************GROUP SERVICES END**************************************************/


    /****************************CHAT SERVICES START**************************************************/
    public async Task SendMessage(MessageDto dto)
    {
      Console.WriteLine(JsonConvert.SerializeObject(dto, Formatting.Indented));
      try
      {
        var messageToClient = await _chatService.SendMessageAsync(dto);

        if (dto.Type == "group" && dto.GroupId.HasValue)
        {
          var group = await _context.Groups
              .Include(g => g.GroupMembers)
              .FirstOrDefaultAsync(g => g.Id == dto.GroupId);

          if (group != null)
          {
            var userIdsToNotify = group.GroupMembers
                .Select(gm => gm.UserId)
                .Where(id => id != dto.SenderId.ToString())
                .ToList();

            await Clients.Users(userIdsToNotify).SendAsync("ReceiveMessage", messageToClient);
          }
        }
        else if (dto.Type == "private" && dto.DirectReceiverId != null)
        {
          await Clients.User(dto.DirectReceiverId.ToString()).SendAsync("ReceiveMessage", messageToClient);
        }

        Console.WriteLine($"send notify {messageToClient}");
      }
      catch (Exception ex)
      {
        Console.WriteLine($"SendMessage error: {ex.Message}");
      }
    }

    private async Task<IEnumerable<OnlineChatDto>> GetChatRoomsByUserId(string currentUserId)
    {
      var onlineUsersSet = new HashSet<string>(onlineUsers.Keys);
      var privateChatsQuery = _context.Messages
        .AsNoTracking()
        .Where(m => m.Type == "private" &&
                    (m.SenderId == currentUserId || m.DirectReceiverId == currentUserId))
        .GroupBy(m => m.SenderId == currentUserId ? m.DirectReceiverId : m.SenderId)
        .Select(g => new
        {
          Id = g.Key!,
          Name = g.Where(x => x.SenderId == currentUserId).Select(x => x.DirectReceiver!.UserName)
                    .Concat(g.Where(x => x.DirectReceiverId == currentUserId).Select(x => x.Sender!.UserName))
                    .FirstOrDefault(),
          Avatar = g.Where(x => x.SenderId == currentUserId).Select(x => x.DirectReceiver!.Avatar)
                      .Concat(g.Where(x => x.DirectReceiverId == currentUserId).Select(x => x.Sender!.Avatar))
                      .FirstOrDefault(),
          Unread = g.SelectMany(x => x.MessageRead)
                      .Count(r => r.UserId == currentUserId && r.ReadAt == null)
        });

      var privateChats = await privateChatsQuery
          .Select(p => new OnlineChatDto
          {
            Id = p.Id,
            Type = "private",
            ChatName = p.Name,
            Avatar = p.Avatar,
            IsOnline = onlineUsersSet.Contains(p.Id),
            UnreadCount = p.Unread
          }).ToListAsync();

      // 🔹 Group chats
      var groupChatsQuery = _context.Messages
          .AsNoTracking()
          .Where(m => m.Type == "group" &&
                      m.ReceiverGroup!.GroupMembers.Any(gm => gm.UserId == currentUserId))
          .GroupBy(m => m.GroupId)
          .Select(g => new
          {
            Id = g.Key!.Value,
            Name = g.Select(x => x.ReceiverGroup!.Name).FirstOrDefault(),
            Avatar = g.Select(x => x.ReceiverGroup!.Avatar).FirstOrDefault(),
            Unread = g.SelectMany(x => x.MessageRead)
                        .Count(r => r.UserId == currentUserId && r.ReadAt == null)
          });

      var groupChats = await groupChatsQuery
          .Select(g => new OnlineChatDto
          {
            Id = g.Id.ToString(),
            Type = "group",
            ChatName = g.Name,
            Avatar = g.Avatar,
            IsOnline = null,
            UnreadCount = g.Unread
          }).ToListAsync();

      return privateChats.Concat(groupChats).ToList();
    }
    // public async Task MarkMessagesAsRead(List<int> messageIds)
    // {
    //   var userName = Context.User?.Identity?.Name;
    //   if (string.IsNullOrEmpty(userName)) return;

    //   var user = await _userManager.FindByNameAsync(userName);
    //   if (user == null) return;

    //   var existingReads = await _context.MessageReads
    //       .Where(mr => messageIds.Contains(mr.MessageId) && mr.UserId == user.Id)
    //       .Select(mr => mr.MessageId)
    //       .ToListAsync();

    //   var newReads = messageIds
    //       .Where(id => !existingReads.Contains(id))
    //       .Select(id => new MessageRead
    //       {
    //         MessageId = id,
    //         UserId = user.Id,
    //         ReadAt = DateTime.UtcNow
    //       });

    //   _context.MessageReads.AddRange(newReads);
    //   await _context.SaveChangesAsync();

    //   // Optionally notify sender that their message was read
    //   var messages = await _context.Messages
    //       .Where(m => messageIds.Contains(m.Id))
    //       .Select(m => new { m.Id, m.SenderId })
    //       .ToListAsync();

    //   var senderGroups = messages.GroupBy(m => m.SenderId);

    //   foreach (var group in senderGroups)
    //   {
    //     var senderId = group.Key;
    //     var readMessageIds = group.Select(m => m.Id).ToList();

    //     await Clients.User(senderId).SendAsync("MessagesRead", new
    //     {
    //       UserId = user.Id,
    //       MessageIds = readMessageIds
    //     });
    //   }
    // }
    public async Task LoadMessages(string recipientId, string messageType, int pageNumber = 1, int pageSize = 20)
    {
      var username = Context.User?.Identity?.Name;
      if (username == null) return;

      var currentUser = await _userManager.FindByNameAsync(username);
      if (currentUser == null) return;

      var (messages, hasMore) = await _chatService.LoadMessagesAsync(
          currentUser.Id, recipientId, messageType, pageNumber, pageSize
      );

      await Clients.Caller.SendAsync("LoadMessages", new
      {
        Messages = messages,
        HasMoreMessages = hasMore
      });
    }
    public async Task NotifyTyping(string recipientUserName)
    {
      var senderUserName = Context.User?.Identity?.Name;
      if (string.IsNullOrWhiteSpace(senderUserName)) return;

      var recipientConnection = onlineUsers.Values
          .FirstOrDefault(u => u.UserName == recipientUserName)?.ConnectionId;

      if (!string.IsNullOrWhiteSpace(recipientConnection))
      {
        await Clients.Client(recipientConnection).SendAsync("NotifyTypingToUser", senderUserName);
      }
    }

    /****************************CHAT SERVICES END**************************************************/
  }

}