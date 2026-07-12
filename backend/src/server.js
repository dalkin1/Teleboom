const WebSocket = require('ws');
const pool = require('./database');
require('dotenv').config();

const PORT = process.env.PORT || 8080;
const wss = new WebSocket.Server({ port: PORT });

// Хранилище активных WebSocket-клиентов: userId -> ws_instance
const activeClients = new Map();

console.log(`WebSocket сервер запущен на порту ${PORT}`);

wss.on('connection', (ws) => {
  let currentUserId = null;

  ws.on('message', async (message) => {
    try {
      const data = JSON.parse(message);

      // 1. Обработка авторизации / подключения пользователя
      if (data.type === 'auth') {
        currentUserId = data.userId;
        activeClients.set(currentUserId, ws);
        console.log(`Пользователь ${currentUserId} подключился к сети.`);
        return;
      }

      // 2. Обработка отправки нового текстового сообщения
      if (data.type === 'message') {
        const { chatId, toId, content } = data;

        if (!currentUserId) return;

        // Сохраняем сообщение в базу данных PostgreSQL
        const insertQuery = `
          INSERT INTO messages (chat_id, sender_id, type, content)
          VALUES ($1, $2, 'text', $3) RETURNING id, created_at;
        `;
        const dbResult = await pool.query(insertQuery, [chatId, currentUserId, content]);
        const savedMessage = dbResult.rows[0];

        // Формируем пакет данных для отправки получателю
        const outgoingPayload = JSON.stringify({
          type: 'new_message',
          messageId: savedMessage.id,
          chatId: chatId,
          senderId: currentUserId,
          content: content,
          createdAt: savedMessage.created_at
        });

        // Если получатель онлайн, мгновенно шлем ему сообщение
        if (activeClients.has(toId)) {
          activeClients.get(toId).send(outgoingPayload);
        }
        
        // Отправляем подтверждение самому себе (для синхронизации интерфейса)
        ws.send(outgoingPayload);
      }

    } catch (error) {
      console.error('Ошибка обработки сообщения:', error);
    }
  });

  ws.on('close', () => {
    if (currentUserId) {
      activeClients.delete(currentUserId);
      console.log(`Пользователь ${currentUserId} отключился.`);
    }
  });
});