const express = require("express");
const http = require("http");
const cors = require("cors");
const { Server } = require("socket.io");

const app = express();
const server = http.createServer(app);

// Development-only CORS policy. Restrict origins before production deployment.
app.use(cors());
app.use(express.json({ limit: "32kb" }));

const io = new Server(server, {
  cors: { origin: "*", methods: ["GET", "POST"] }
});

app.get("/", (_req, res) => {
  res.json({ app: "Bilal Hany", status: "running", mode: "prototype" });
});

io.on("connection", (socket) => {
  console.log("Client connected:", socket.id);

  socket.on("chat:send", (payload) => {
    if (!payload || typeof payload.text !== "string") return;
    const text = payload.text.trim();
    if (!text || text.length > 2000) return;

    io.emit("chat:message", {
      id: `${Date.now()}-${socket.id}`,
      text,
      senderId: socket.id,
      createdAt: new Date().toISOString()
    });
  });

  socket.on("disconnect", () => console.log("Client disconnected:", socket.id));
});

const port = Number(process.env.PORT || 3000);
server.listen(port, "0.0.0.0", () => console.log(`Bilal Hany server listening on ${port}`));
