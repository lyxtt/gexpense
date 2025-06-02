import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../helpers/image_picker_helper.dart';
import '../models/message_model.dart';
import '../providers/chat_provider.dart';
import '../services/secure_storage_service.dart';
import '../widgets/message_bubble.dart';
import '../widgets/message_input.dart';

class ChatScreen extends StatefulWidget {
  final String type; // 'group' hoặc 'direct'
  final String? directReceiverId;
  final int? groupId;

  const ChatScreen({
    required this.type,
    this.directReceiverId,
    this.groupId,
    super.key,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final ScrollController _scrollController = ScrollController();
  late String currentUserId;
  bool _isLoading = true;
  Message? _replyToMessage;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_scrollListener);
    Future.delayed(Duration.zero, _initChat);
  }

  Future<void> _initChat() async {
    final chatProvider = Provider.of<ChatProvider>(context, listen: false);

    final userId = await SecureStorageService.getKey("user_id");
    currentUserId = userId ?? '';

    chatProvider.resetMessages();
    chatProvider.onNewMessage = _scrollToBottom;
    if (widget.type == 'group' && widget.groupId != null) {
      await chatProvider.loadMessages(widget.groupId.toString(), 'group');
    } else if (widget.type == 'direct' && widget.directReceiverId != null) {
      await chatProvider.loadMessages(widget.directReceiverId!, 'direct');
      print("load private messages");
    }

    if (chatProvider.messages.isNotEmpty) {
      _scrollToBottom();
    }

    setState(() {
      _isLoading = false;
    });
  }
  void _sendMessage(
      String content, {
        required String type,
        int? parentMessageId,
        File? file,
      }) {
    final chatProvider = Provider.of<ChatProvider>(context, listen: false);

    final message = Message(
      senderId: currentUserId,
      type: type,
      directReceiverId: widget.type == 'direct' ? widget.directReceiverId : null,
      groupId: widget.type == 'group' ? widget.groupId : null,
      content: content,
      parentMessageId: parentMessageId,
      likes: [],
      attachments: [],
    );

    chatProvider.sendMessage(message, file: file);

    setState(() {
      _replyToMessage = null;
    });
  }

  Future<void> _sendMedia({required String mediaType}) async {
    final pickedFile = await showImageSourcePicker(context: context);
    if (pickedFile != null) {
      _sendMessage('', type: widget.type, file: pickedFile);
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.directReceiverId == null ? 'Group Chat' : 'Private Chat';

    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(
          foregroundColor: Colors.white,
          title: Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w600,
            ),
          ),
          backgroundColor: const Color(0xFFFF8C42),
        ),
        body: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text("Loading conversation..."),
              SizedBox(height: 10),
              CircularProgressIndicator(),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        foregroundColor: Colors.white,
        title: Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: const Color(0xFFFF8C42),
      ),
      body: Column(
        children: [
          Consumer<ChatProvider>(
            builder: (context, chatProvider, _) {
              return chatProvider.isLoadingMore
                  ? const LinearProgressIndicator()
                  : const SizedBox.shrink();
            },
          ),
          Expanded(
            child: Consumer<ChatProvider>(
              builder: (context, chatProvider, _) {
                final messages = chatProvider.messages;
                if (messages.isEmpty) {
                  return const Center(child: Text("No messages."));
                }

                return ListView.builder(
                  reverse: true,
                  controller: _scrollController,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  itemCount: messages.length + (chatProvider.isLoadingMore ? 1 : 0),
                  itemBuilder: (ctx, i) {
                    if (i == messages.length) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    return MessageBubble(
                      message: messages[i],
                      currentUserId: currentUserId,
                      parentMessage: chatProvider.messagesMap[messages[i].parentMessageId],
                      onLike: () async {
                        await chatProvider.likeMessage(messages[i].id!);
                      },
                      onReply: () {
                        setState(() {
                          _replyToMessage = messages[i];
                        });
                      },
                    );
                  },
                );
              },
            ),
          ),
          MessageInput(
            onSend: (content, {type = 'group', parentMessageId}) =>
                _sendMessage(content, type: widget.type, parentMessageId: parentMessageId),
            onImageSelect: () => _sendMedia(mediaType: 'image'),
            onFileSelect: () => _sendMedia(mediaType: 'file'),
            replyToMessage: _replyToMessage,
            onCancelReply: () {
              setState(() {
                _replyToMessage = null;
              });
            },
          ),
        ],
      ),
    );
  }

  void _scrollToBottom() {
    Future.delayed(Duration.zero, () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _scrollListener() {
    if (_scrollController.position.pixels == _scrollController.position.maxScrollExtent) {
      final chatProvider = Provider.of<ChatProvider>(context, listen: false);
      if (!chatProvider.isLoadingMore && chatProvider.hasMoreMessages) {
        if (widget.type == 'group' && widget.groupId != null) {
          chatProvider.loadMessages(widget.groupId.toString(), 'group', pageNumber: (chatProvider.messages.length ~/ 20) + 1);
        } else if (widget.type == 'direct' && widget.directReceiverId != null) {
          chatProvider.loadMessages(widget.directReceiverId!, 'direct', pageNumber: (chatProvider.messages.length ~/ 20) + 1);
        }
      }
    }
  }

}
