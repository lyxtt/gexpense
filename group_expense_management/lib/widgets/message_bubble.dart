import 'package:flutter/material.dart';
import 'package:group_expense_management/widgets/avatar_widget.dart';

import '../models/message_model.dart';

class MessageBubble extends StatelessWidget {
  final Message message;
  final String currentUserId;
  final VoidCallback? onLike;
  final VoidCallback? onReply;
  final Message? parentMessage;

  const MessageBubble({
    super.key,
    required this.message,
    required this.currentUserId,
    this.onLike,
    this.onReply,
    this.parentMessage,
  });

  @override
  Widget build(BuildContext context) {
    final isMe = message.senderId == currentUserId;
    final hasLiked = message.likes?.any((like) => like.userId == currentUserId) ?? false;
    final avatarUrl = message.userSender?.avatar;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          if (!isMe) AvatarWidget(
            imageUrl: avatarUrl,
          ),
          if (!isMe) const SizedBox(width: 8),
          Flexible(
            child: Container(
              padding: const EdgeInsets.all(12),
              constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.65),
              decoration: BoxDecoration(
                color: isMe ? const Color(0xFFFF8C42) : Colors.grey[300],
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (message.parentMessageId != null)
                    Container(
                      padding: const EdgeInsets.all(8),
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        parentMessage?.content ?? parentMessage?.attachments?.first.url ?? '[Reply]',
                        style: const TextStyle(fontStyle: FontStyle.italic, fontSize: 12),
                      ),
                    ),
                  if (message.content != null)
                    Text(
                      message.content!,
                      style: TextStyle(color: isMe ? Colors.white : Colors.black),
                    ),
                  if (message.attachments != null && message.attachments!.isNotEmpty)
                    ...message.attachments!.map((attachment) => Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.network(attachment.url ?? '', height: 150, fit: BoxFit.cover),
                      ),
                    )),
                  if (message.type == 'file')
                    TextButton.icon(
                      onPressed: () {},
                      icon: const Icon(Icons.attach_file, color: Colors.white),
                      label: const Text("Attachment", style: TextStyle(color: Colors.white)),
                    ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      GestureDetector(
                        onTap: onLike,
                        child: Row(
                          children: [
                            Icon(
                              hasLiked ? Icons.thumb_up_alt : Icons.thumb_up_alt_outlined,
                              size: 20,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${message.likes?.length ?? 0}',
                              style: const TextStyle(color: Colors.white),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      GestureDetector(
                        onTap: onReply,
                        child: const Icon(Icons.reply_outlined, size: 20, color: Colors.white),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (isMe) const SizedBox(width: 8),
          if (isMe)AvatarWidget(
            imageUrl: avatarUrl,
          ),
        ],
      ),
    );
  }
}
