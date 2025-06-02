import 'package:group_expense_management/helpers/supabase_helper.dart';
import 'package:group_expense_management/models/user_model.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class Media {
  final int? id;
  final int? messageId;
  final String type;
  final String url;

  Media({
    this.id,
    this.messageId,
    required this.type,
    required this.url,
  });

  factory Media.fromJson(Map<String, dynamic> json) {
    return Media(
      id: json['id'],
      messageId: json['messageId'],
      type: json['type'],
      url: json['url'],
    );
  }
  Map<String, dynamic> toJson() => {
    'id': id,
    'messageId': messageId,
    'type': type,
    'url': url
  };
}

class MessageLike {
  final int id;
  final String userId;
  final int messageId;

  MessageLike({
    required this.id,
    required this.userId,
    required this.messageId,
  });

  factory MessageLike.fromJson(Map<String, dynamic> json) {
    return MessageLike(
      id: json['id'],
      userId: json['userId'],
      messageId: json['messageId'],
    );
  }

}

class Message {
  final int? id;
  final String senderId;
  final String? type;
  final String? directReceiverId;
  final int? groupId;
  final String? content;
  final int? parentMessageId;
  final DateTime? createdAt;
  UserModel? userSender;
   List<MessageLike>? likes;
   List<Media>? attachments;

  Message({
    this.id,
    required this.senderId,
    this.type,
    this.directReceiverId,
    this.groupId,
    this.content,
    this.parentMessageId,
    this.createdAt,
    this.userSender,
    this.likes,
    this.attachments,
  });

  factory Message.fromJson(Map<String, dynamic> json) {
    return Message(
      id: json['id'],
      senderId: json['senderId'],
      type: json['type'],
      directReceiverId: json['directReceiverId'],
      groupId: json['groupId'],
      content: json['content'],
      parentMessageId: json['parentMessageId'],
      createdAt: json['createdAt'] != null ? DateTime.tryParse(json['createdAt']) : null,
      userSender: json['AspNetUsers'] != null ? UserModel.fromJson(json["AspNetUsers"]): null,
      likes: json['MessageLikes'] != null ? (json['MessageLikes'] as List).map((e) => MessageLike.fromJson(e)).toList() : [],
      attachments: json['Media'] != null ? (json['Media'] as List).map((e) => Media.fromJson(e)).toList() : [],
    );
  }
  Map<String, dynamic> toJson() => {
    'id': id,
    'senderId': senderId,
    'type': type,
    'directReceiverId': directReceiverId,
    'groupId': groupId,
    'content': content,
    'parentMessageId': parentMessageId,
    'attachments': attachments?.map((e) => e.toJson()).toList(),
  };
  @override
  String toString() {
    return 'Message(id: $id, content: $content, senderId: $senderId, directReceiverId: $directReceiverId, groupId: $groupId, type: $type, likes: ${likes?.length}, media: ${attachments?.length})';
  }
}
class MessageSnapshot {
  static final supabase = Supabase.instance.client;
  static Future<Map<int, Message>> getAll({
    required String messageType,
    required String currentUserId,
    required String recipientId,
    required int page,
    required int pageSize,
  }) async {
    final from = supabase.from('Messages');
    var selectQuery = from
        .select('''
        *,
        Media(*),
        MessageLikes(*),
        AspNetUsers!FK_Messages_AspNetUsers_senderId(*)
      ''')
        ;

    if (messageType == 'group') {
      selectQuery = selectQuery
        .eq('type', 'group')
        .eq('groupId', int.parse(recipientId));
    } else {
      selectQuery = selectQuery
        .eq('type', 'direct')
        .or('senderId.eq.$currentUserId,directReceiverId.eq.$currentUserId')
        .or('senderId.eq.$recipientId,directReceiverId.eq.$recipientId');
    }
    var query = selectQuery
        .order('createdAt', ascending: false)
            .range((page - 1) * pageSize, page * pageSize - 1);
    final response = await query;
    print(response);
    final messages =  (response as List)
        .map((json) => Message.fromJson(json as Map<String, dynamic>))
        .toList();

    return {
      for (final message in messages)
        if (message.id != null) message.id!: message,
    };
  }
  static listenToMessages(Map<int, Message> maps, {Function()? notifyListeners}) async{
    await listenDataChange<Message>(
      maps,
      channel: "public:Messages",
      table: "Messages",
      fromJson: (json) => Message.fromJson(json),
      getID: (t) => t.id!,
      updateRelativeInformation: (Message changedMember) async{
        print("message was called ${changedMember.id!}");
        final media = await supabase
            .from('Media')
            .select("*")
            .eq('messageId', changedMember.id!);
        final likes = await supabase
            .from('MessageLikes')
            .select("*")
            .eq('messageId', changedMember.id!);
        final user = await supabase
            .from('AspNetUsers')
            .select("*")
            .eq('id', changedMember.senderId!).single();

        if (media != null && media is List) {
          changedMember.attachments = media
              .map((e) => Media.fromJson(e as Map<String, dynamic>))
              .toList();

        }
        if (likes != null && likes is List) {
          changedMember.likes = likes
              .map((e) => MessageLike.fromJson(e as Map<String, dynamic>))
              .toList();
        }
        if (user != null) {
          changedMember.userSender = UserModel.fromJson(user);
        }
      },
      onNotify: notifyListeners,
    );
  }
}
class MessageLikeSnapshot {
  static final supabase = Supabase.instance.client;

  static listenChanges(Map<int, Message> maps, {Function()? notifyListeners}) async{
    listenDataInListChange<MessageLike, Message>(
      maps,
      channel: "public:MessageLikes",
      table: "MessageLikes",
      fromJson: (json) => MessageLike.fromJson(json),
      getListFromParent: (message) => message.likes ?? [],
      getParentId: (t) => Future.value(t.messageId),
      getID: (t) => t.id!,
      onNotify: notifyListeners,
    );
  }
}
class MediaSnapshot {
  static final supabase = Supabase.instance.client;
  static listenChanges(Map<int, Message> maps, {Function()? notifyListeners}) {
     listenDataInListChange<Media, Message>(
      maps,
      channel: "public:Media",
      table: "Media",
      fromJson: (json) => Media.fromJson(json),
      getListFromParent: (message) => message.attachments ?? [],
      getParentId: (t) => Future.value(t.messageId),
      getID: (t) => t.id!,
      onNotify: notifyListeners,
    );
  }
}

