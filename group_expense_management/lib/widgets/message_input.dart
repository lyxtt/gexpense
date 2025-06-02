import 'package:flutter/material.dart';

import '../models/message_model.dart';

class MessageInput extends StatefulWidget {
  final Function(String content, {String type, int? parentMessageId}) onSend;
  final VoidCallback onImageSelect;
  final VoidCallback onFileSelect;
  final Message? replyToMessage;
  final VoidCallback? onCancelReply;

  const MessageInput({
    required this.onSend,
    required this.onImageSelect,
    required this.onFileSelect,
    this.replyToMessage,
    this.onCancelReply,
    super.key,
  });

  @override
  State<MessageInput> createState() => _MessageInputState();
}

class _MessageInputState extends State<MessageInput> {
  final TextEditingController _controller = TextEditingController();

  void _handleSend() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    widget.onSend(
      text,
      type: 'text',
      parentMessageId: widget.replyToMessage?.id,
    );
    _controller.clear();

    if (widget.onCancelReply != null) {
      widget.onCancelReply!();
    }
  }


  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        color: Colors.white,
        child: Row(
          children: [
            IconButton(
              icon: const Icon(Icons.image, color: Color(0xFFFF8C42)),
              onPressed: widget.onImageSelect,
            ),
            IconButton(
              icon: const Icon(Icons.attach_file, color: Color(0xFFFF8C42)),
              onPressed: widget.onFileSelect,
            ),
            Expanded(
              child: Column(
                  children: [
                    if (widget.replyToMessage != null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                        margin: const EdgeInsets.only(bottom: 4),
                        decoration: BoxDecoration(
                          color: Colors.grey[200],
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                widget.replyToMessage!.content ?? '[Attachment]',
                                style: const TextStyle(fontStyle: FontStyle.italic),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close),
                              onPressed: widget.onCancelReply,
                            )
                          ],
                        ),
                      ),
                    TextField(
                      controller: _controller,
                      decoration: const InputDecoration(
                        hintText: "Type your message...",
                        border: InputBorder.none,
                      ),
                    ),
                  ])
              ),
            IconButton(
              icon: const Icon(Icons.send, color: Color(0xFFFF8C42)),
              onPressed: _handleSend,
            )
          ],
        ),
      ),
    );
  }
}
