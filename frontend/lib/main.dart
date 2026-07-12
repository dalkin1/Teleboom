import 'package:flutter/material.dart';
import 'websocket_service.dart';

void main() {
  runApp(const MessengerApp());
}

class MessengerApp extends StatelessWidget {
  const MessengerApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(primarySwatch: Colors.indigo),
      home: const ChatScreen(),
    );
  }
}

class ChatScreen extends StatefulWidget {
  const ChatScreen({Key? key}) : super(key: key);

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _textController = TextEditingController();
  final WebSocketService _wsService = WebSocketService();
  final List<Map<String, dynamic>> _chatMessages = [];
  
  // Симуляция: Текущий пользователь ID=1, пишет пользователю ID=2 в чат ID=100
  final int currentUserId = 1;
  final int targetUserId = 2;
  final int currentChatId = 100;

  @override
  void initState() {
    super.initState();
    // На VDS замените на wss://api.yourdomain.com
    // Для локального эмулятора Android: ws://10.0.2.2:8080
    // Для ПК (Windows/macOS): ws://localhost:8080
    _wsService.connect('ws://localhost:8080', currentUserId);

    // Подписываемся на получение сообщений от сервиса
    _wsService.messageStream.listen((data) {
      if (data['type'] == 'new_message') {
        setState(() {
          _chatMessages.add(data);
        });
      }
    });
  }

  void _sendMessage() {
    if (_textController.text.trim().isEmpty) return;

    _wsService.send({
      'type': 'message',
      'chatId': currentChatId,
      'toId': targetUserId,
      'content': _textController.text.trim(),
    });

    _textController.clear();
  }

  @override
  void dispose() {
    _wsService.close();
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Telegram Clone Pro'),
        actions: [
          Icon(Icons.circle, color: _wsService.isConnected ? Colors.green : Colors.red),
          const SizedBox(width: 15),
        ],
      ),
      body: Column(
        children: [
          // Область сообщений
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(10),
              itemCount: _chatMessages.length,
              itemBuilder: (context, index) {
                final msg = _chatMessages[index];
                final isMe = msg['senderId'] == currentUserId;

                return Align(
                  alignment: isMe ? Alignment.centerRight : Alignment.centerLeft;
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isMe ? Colors.indigo[100] : Colors.grey[200],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      msg['content'] ?? '',
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                );
              },
            ),
          ),
          // Поле ввода сообщений
          Container(
            padding: const EdgeInsets.all(8),
            color: Colors.white,
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _textController,
                    decoration: const InputDecoration(
                      hintText: 'Написать сообщение...',
                      border: InputBorder.none,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.send, color: Colors.indigo),
                  onPressed: _sendMessage,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}