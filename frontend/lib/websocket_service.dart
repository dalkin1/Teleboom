import 'dart:convert';
import 'dart:io';
import 'dart:async';

class WebSocketService {
  WebSocket? _socket;
  final StreamController<Map<String, dynamic>> _messageStreamController = 
      StreamController<Map<String, dynamic>>.broadcast();

  Stream<Map<String, dynamic>> get messageStream => _messageStreamController.stream;
  bool isConnected = false;

  // Подключение к серверу
  Future<void> connect(String url, int userId) async {
    try {
      _socket = await WebSocket.connect(url);
      isConnected = true;
      print("Успешно подключено к WebSocket");

      // Отправляем сигнал авторизации
      send({'type': 'auth', 'userId': userId});

      // Слушаем сервер
      _socket!.listen(
        (rawData) {
          final Map<String, dynamic> data = jsonDecode(rawData);
          _messageStreamController.add(data);
        },
        onError: (err) {
          print("Ошибка сокета: $err");
          _disconnect();
        },
        onDone: () {
          print("Соединение закрыто сервером");
          _disconnect();
        },
      );
    } catch (e) {
      print("Не удалось подключиться: $e");
      _disconnect();
    }
  }

  // Отправка данных на сервер
  void send(Map<String, dynamic> data) {
    if (_socket != null && isConnected) {
      _socket!.add(jsonEncode(data));
    }
  }

  void _disconnect() {
    isConnected = false;
    _socket = null;
    _messageStreamController.add({'type': 'status_changed', 'online': false});
  }

  void close() {
    _socket?.close();
    _messageStreamController.close();
  }
}