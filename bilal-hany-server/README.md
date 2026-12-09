# Bilal Hany server

Authenticated REST + Socket.IO backend for direct messages.

## Required environment variables

- `DATABASE_URL`: managed PostgreSQL connection string.
- `JWT_SECRET`: random secret, at least 32 characters.
- `NODE_ENV=production` for hosted deployment.
- Optional `ALLOWED_ORIGIN`: comma-separated allowed web origins. Mobile apps do not use browser CORS restrictions.

## API

- `GET /` server status
- `GET /health` database health
- `POST /api/auth/register` JSON: `{"username":"bilal_123","password":"a-long-password"}`
- `POST /api/auth/login` same JSON
- `GET /api/users?q=bilal` with `Authorization: Bearer <token>`
- `GET /api/messages/:otherUserId` with bearer token, latest 100 messages
- Socket.IO connection auth: `{ token }`
- Socket event `chat:join`: `{ otherUserId }`
- Socket event `chat:send`: `{ otherUserId, text }`
- Server emits `chat:message` to the two-person conversation room.

## Deploy on Render

1. Create a managed PostgreSQL database and copy its internal/external connection string as appropriate for the web service.
2. Create a web service from this repository using the root directory `bilal-hany-server`, build command `npm install`, and start command `npm start`; or use the repository's `render.yaml` Blueprint.
3. Set `DATABASE_URL` to the PostgreSQL connection string. Generate `JWT_SECRET` as a random secret of 32+ characters. Never commit secrets.
4. Wait for the deploy to finish and verify `https://YOUR-SERVICE.onrender.com/health` returns `{"status":"ok","database":"connected"}`.
5. Set the Flutter app's API base URL to the deployed HTTPS URL and connect login, user search, message history, and Socket.IO events before distributing a production APK.

Note: Render's free web services may sleep after inactivity; the first request can take time. A hosted database may have separate plan/retention limits. Review provider terms before relying on it for important messages.

## Security and limitations

Passwords are hashed with bcrypt. API routes and Socket.IO require signed JWTs; message bodies are limited to 2,000 characters and persisted in PostgreSQL. Use HTTPS. This is a starter backend, not end-to-end encrypted; do not describe messages as E2E encrypted. Add email/phone verification, password reset, abuse reporting, push notifications, backups, and a privacy policy before public launch.
