import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../ble/ble_manager.dart';
import '../ble/ble_protocol.dart';
import '../models/gcd_state.dart';

class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key});

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  int _channel = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<GcdState>().markChatRead();
      _scrollToBottom();
    });
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    _controller.clear();

    final payload = jsonEncode({
      'text': text,
      'ch': _channel,
      'dest': 0xFFFFFFFF, // broadcast; extend later for DMs
    });
    await context.read<BleManager>().sendCommand(cmdSendChat, payload);
  }

  @override
  Widget build(BuildContext context) {
    final s   = context.watch<GcdState>();
    final ble = context.read<BleManager>();

    // Scroll to bottom on new message
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());

    return Scaffold(
      backgroundColor: const Color(0xFF0D1117),
      appBar: AppBar(
        backgroundColor: const Color(0xFF161B22),
        title: const Text('Messages', style: TextStyle(color: Colors.white)),
        iconTheme: const IconThemeData(color: Colors.white54),
        actions: [
          // Channel selector
          DropdownButton<int>(
            value: _channel,
            dropdownColor: const Color(0xFF161B22),
            underline: const SizedBox(),
            style: const TextStyle(color: Colors.white70),
            items: List.generate(
              3,
              (i) => DropdownMenuItem(
                  value: i,
                  child: Text(i == 0 ? 'Ch 0' : 'Ch $i')),
            ),
            onChanged: (v) => setState(() => _channel = v ?? 0),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: Column(
        children: [
          // Message list
          Expanded(
            child: s.chat.isEmpty
                ? const Center(
                    child: Text('No messages',
                        style:
                            TextStyle(color: Colors.white38, fontSize: 16)))
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    itemCount: s.chat.length,
                    itemBuilder: (context, i) =>
                        _MessageBubble(msg: s.chat[i]),
                  ),
          ),

          // Input bar
          Container(
            color: const Color(0xFF161B22),
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Type a message…',
                      hintStyle:
                          const TextStyle(color: Colors.white38),
                      filled: true,
                      fillColor: const Color(0xFF0D1117),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                    ),
                    onSubmitted: (_) => _send(),
                    textInputAction: TextInputAction.send,
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: ble.isConnected ? _send : null,
                  icon: const Icon(Icons.send),
                  color: const Color(0xFF00C8FF),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }
}

class _MessageBubble extends StatelessWidget {
  final ChatMessage msg;
  const _MessageBubble({required this.msg});

  @override
  Widget build(BuildContext context) {
    final isOut = msg.outgoing;
    return Align(
      alignment: isOut ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 3),
        padding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.72),
        decoration: BoxDecoration(
          color: isOut
              ? const Color(0xFF00C8FF).withValues(alpha: 0.2)
              : const Color(0xFF21262D),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isOut ? 16 : 4),
            bottomRight: Radius.circular(isOut ? 4 : 16),
          ),
          border: isOut
              ? Border.all(
                  color: const Color(0xFF00C8FF).withValues(alpha: 0.4))
              : null,
        ),
        child: Column(
          crossAxisAlignment:
              isOut ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            if (!isOut)
              Text(
                '!${msg.from.toRadixString(16).toUpperCase().padLeft(8, '0')}',
                style: const TextStyle(
                    color: Colors.white38, fontSize: 10),
              ),
            Text(msg.text,
                style: const TextStyle(
                    color: Colors.white, fontSize: 14)),
          ],
        ),
      ),
    );
  }
}
