const express = require('express');
const http = require('http');
const { Server } = require('socket.io');

const app = express();
const server = http.createServer(app);
const io = new Server(server, {
  cors: {
    origin: '*',
    methods: ['GET', 'POST'],
  },
});

const PORT = process.env.PORT || 3005;
const announcements = [];

io.on('connection', (socket) => {
  console.log('Client connected:', socket.id);

  // Kirim riwayat pengumuman awal ke client yang baru terhubung
  socket.emit('announcement:history', announcements);

  // Terima event ketika ada pengumuman baru dari client
  socket.on('announcement:send', (data) => {
    console.log('New announcement from', data.senderName, ':', data.message);
    const announcement = {
      senderName: data.senderName,
      message: data.message,
      timestamp: data.timestamp || new Date().toISOString(),
    };
    announcements.push(announcement);

    // Broadcast ke semua client lain (kecuali pengirim) sesuai Modul 15
    socket.broadcast.emit('announcement:received', announcement);
  });

  // Event ketika client terputus
  socket.on('disconnect', () => {
    console.log('Client disconnected:', socket.id);
  });
});

// Endpoint sederhana untuk cek server
app.get('/', (req, res) => {
  res.send('CodeNecromancer Realtime Announcement Server is running.');
});

// Jalankan server
server.listen(PORT, () => {
  console.log('Server listening on port', PORT);
});
