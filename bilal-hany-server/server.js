const express = require("express");
const http = require("http");
const cors = require("cors");
const helmet = require("helmet");
const rateLimit = require("express-rate-limit");
const bcrypt = require("bcryptjs");
const jwt = require("jsonwebtoken");
const { Pool } = require("pg");
const { Server } = require("socket.io");

const app = express();
const server = http.createServer(app);
const production = process.env.NODE_ENV === "production";
const port = Number(process.env.PORT || 3000);
const jwtSecret = process.env.JWT_SECRET;
const databaseUrl = process.env.DATABASE_URL;
if (!jwtSecret || jwtSecret.length < 32) throw new Error("JWT_SECRET must be set to a random secret of at least 32 characters.");
if (!databaseUrl) throw new Error("DATABASE_URL is required. Configure a managed PostgreSQL database.");

const pool = new Pool({
  connectionString: databaseUrl,
  ssl: production ? { rejectUnauthorized: false } : undefined,
  max: 10,
  idleTimeoutMillis: 30000,
  connectionTimeoutMillis: 10000
});

app.use(helmet());
app.use(cors({ origin: process.env.ALLOWED_ORIGIN ? process.env.ALLOWED_ORIGIN.split(",") : false }));
app.use(express.json({ limit: "16kb" }));
app.use("/api/", rateLimit({ windowMs: 15 * 60 * 1000, limit: 150, standardHeaders: true, legacyHeaders: false }));

const io = new Server(server, {
  cors: { origin: process.env.ALLOWED_ORIGIN ? process.env.ALLOWED_ORIGIN.split(",") : false, methods: ["GET", "POST"] },
  maxHttpBufferSize: 1e6
});

async function initDb() {
  await pool.query(`
    CREATE TABLE IF NOT EXISTS users (
      id BIGSERIAL PRIMARY KEY,
      username VARCHAR(24) NOT NULL UNIQUE,
      password_hash TEXT NOT NULL,
      created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
    );
    CREATE TABLE IF NOT EXISTS messages (
      id BIGSERIAL PRIMARY KEY,
      conversation_key VARCHAR(80) NOT NULL,
      sender_id BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
      body VARCHAR(2000) NOT NULL,
      created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
    );
    CREATE INDEX IF NOT EXISTS messages_conversation_created_idx
      ON messages (conversation_key, created_at DESC);
  `);
}

function signToken(user) {
  return jwt.sign({ sub: String(user.id), username: user.username }, jwtSecret, { expiresIn: "7d", issuer: "bilal-hany" });
}
function getToken(req) {
  const header = req.headers.authorization || "";
  return header.startsWith("Bearer ") ? header.slice(7) : "";
}
function auth(req, res, next) {
  try {
    const claims = jwt.verify(getToken(req), jwtSecret, { issuer: "bilal-hany" });
    req.user = { id: Number(claims.sub), username: claims.username };
    if (!Number.isSafeInteger(req.user.id) || req.user.id < 1) throw new Error("Invalid user");
    next();
  } catch {
    res.status(401).json({ error: "تسجيل الدخول مطلوب أو انتهت صلاحية الجلسة." });
  }
}
function cleanUsername(value) {
  return typeof value === "string" ? value.trim().toLowerCase() : "";
}

app.get("/", (_req, res) => res.json({ app: "Bilal Hany", status: "running", apiVersion: 1 }));
app.get("/health", async (_req, res) => {
  try { await pool.query("SELECT 1"); res.json({ status: "ok", database: "connected" }); }
  catch { res.status(503).json({ status: "degraded", database: "unavailable" }); }
});

app.post("/api/auth/register", async (req, res) => {
  try {
    const username = cleanUsername(req.body?.username);
    const password = req.body?.password;
    if (!/^[a-z0-9_]{3,24}$/.test(username)) return res.status(400).json({ error: "اسم المستخدم لازم يكون 3 إلى 24 حرفًا إنجليزيًا أو رقمًا أو _." });
    if (typeof password !== "string" || password.length < 8 || password.length > 128) return res.status(400).json({ error: "كلمة المرور لازم تكون من 8 إلى 128 حرفًا." });
    const hash = await bcrypt.hash(password, 12);
    const result = await pool.query("INSERT INTO users(username,password_hash) VALUES($1,$2) RETURNING id,username,created_at", [username, hash]);
    const user = result.rows[0];
    res.status(201).json({ token: signToken(user), user: { id: user.id, username: user.username } });
  } catch (error) {
    if (error.code === "23505") return res.status(409).json({ error: "اسم المستخدم مستخدم بالفعل." });
    console.error("register failed:", error.message);
    res.status(500).json({ error: "تعذر إنشاء الحساب." });
  }
});

app.post("/api/auth/login", async (req, res) => {
  try {
    const username = cleanUsername(req.body?.username);
    const password = req.body?.password;
    if (!username || typeof password !== "string") return res.status(400).json({ error: "أدخل اسم المستخدم وكلمة المرور." });
    const result = await pool.query("SELECT id,username,password_hash FROM users WHERE username=$1", [username]);
    const user = result.rows[0];
    if (!user || !(await bcrypt.compare(password, user.password_hash))) return res.status(401).json({ error: "اسم المستخدم أو كلمة المرور غير صحيحة." });
    res.json({ token: signToken(user), user: { id: user.id, username: user.username } });
  } catch (error) {
    console.error("login failed:", error.message);
    res.status(500).json({ error: "تعذر تسجيل الدخول." });
  }
});

app.get("/api/users", auth, async (req, res) => {
  try {
    const q = typeof req.query.q === "string" ? req.query.q.trim().toLowerCase().slice(0, 24) : "";
    const result = await pool.query(
      "SELECT id,username FROM users WHERE id <> $1 AND username LIKE $2 ORDER BY username LIMIT 50",
      [req.user.id, "%" + q.replace(/[\\%_]/g, "\\$&") + "%"]
    );
    res.json({ users: result.rows });
  } catch (error) {
    console.error("users failed:", error.message);
    res.status(500).json({ error: "تعذر تحميل المستخدمين." });
  }
});

app.get("/api/messages/:otherUserId", auth, async (req, res) => {
  const otherId = Number(req.params.otherUserId);
  if (!Number.isSafeInteger(otherId) || otherId < 1 || otherId === req.user.id) return res.status(400).json({ error: "معرّف مستخدم غير صالح." });
  const conversationKey = [req.user.id, otherId].sort((a, b) => a - b).join(":");
  try {
    const result = await pool.query(
      `SELECT m.id,m.conversation_key,m.body,m.created_at,u.id AS sender_id,u.username AS sender_username
       FROM messages m JOIN users u ON u.id=m.sender_id
       WHERE m.conversation_key=$1 ORDER BY m.created_at DESC LIMIT 100`,
      [conversationKey]
    );
    res.json({ messages: result.rows.reverse() });
  } catch (error) {
    console.error("messages load failed:", error.message);
    res.status(500).json({ error: "تعذر تحميل الرسائل." });
  }
});

io.use((socket, next) => {
  try {
    const token = socket.handshake.auth?.token;
    const claims = jwt.verify(typeof token === "string" ? token : "", jwtSecret, { issuer: "bilal-hany" });
    const id = Number(claims.sub);
    if (!Number.isSafeInteger(id) || id < 1) return next(new Error("unauthorized"));
    socket.user = { id, username: claims.username };
    next();
  } catch { next(new Error("unauthorized")); }
});

io.on("connection", (socket) => {
  socket.on("chat:join", async (payload, ack) => {
    const otherId = Number(payload?.otherUserId);
    if (!Number.isSafeInteger(otherId) || otherId < 1 || otherId === socket.user.id) {
      if (typeof ack === "function") ack({ ok: false, error: "invalid_recipient" });
      return;
    }
    const conversationKey = [socket.user.id, otherId].sort((a, b) => a - b).join(":");
    try {
      const exists = await pool.query("SELECT id FROM users WHERE id=$1", [otherId]);
      if (!exists.rowCount) {
        if (typeof ack === "function") ack({ ok: false, error: "user_not_found" });
        return;
      }
      for (const room of socket.rooms) if (room.startsWith("dm:")) socket.leave(room);
      socket.join("dm:" + conversationKey);
      if (typeof ack === "function") ack({ ok: true });
    } catch {
      if (typeof ack === "function") ack({ ok: false, error: "server_error" });
    }
  });

  socket.on("chat:send", async (payload, ack) => {
    const otherId = Number(payload?.otherUserId);
    const body = typeof payload?.text === "string" ? payload.text.trim() : "";
    if (!Number.isSafeInteger(otherId) || otherId < 1 || otherId === socket.user.id || !body || body.length > 2000) {
      if (typeof ack === "function") ack({ ok: false, error: "invalid_message" });
      return;
    }
    const conversationKey = [socket.user.id, otherId].sort((a, b) => a - b).join(":");
    const room = "dm:" + conversationKey;
    if (!socket.rooms.has(room)) {
      if (typeof ack === "function") ack({ ok: false, error: "join_conversation_first" });
      return;
    }
    try {
      const recipient = await pool.query("SELECT id FROM users WHERE id=$1", [otherId]);
      if (!recipient.rowCount) {
        if (typeof ack === "function") ack({ ok: false, error: "user_not_found" });
        return;
      }
      const inserted = await pool.query(
        "INSERT INTO messages(conversation_key,sender_id,body) VALUES($1,$2,$3) RETURNING id,body,created_at",
        [conversationKey, socket.user.id, body]
      );
      const row = inserted.rows[0];
      const message = { id: row.id, conversationKey, text: row.body, senderId: socket.user.id, senderUsername: socket.user.username, createdAt: row.created_at };
      io.to(room).emit("chat:message", message);
      if (typeof ack === "function") ack({ ok: true, message });
    } catch (error) {
      console.error("message send failed:", error.message);
      if (typeof ack === "function") ack({ ok: false, error: "server_error" });
    }
  });
});

async function start() {
  await initDb();
  server.listen(port, "0.0.0.0", () => console.log("Bilal Hany API listening on " + port));
}
start().catch((error) => { console.error("Startup failed:", error.message); process.exit(1); });
