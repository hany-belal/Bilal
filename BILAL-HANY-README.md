# Bilal Hany

A custom Android messaging app prototype and a separate Node.js + Socket.IO backend.

## Repository layout

- `bilal-hany-app/` — Flutter Android application.
- `bilal-hany-server/` — Node.js realtime messaging prototype.
- `.github/workflows/bilal-hany-apk.yml` — builds a release APK and uploads it as a GitHub Actions artifact.

## Current status

The Flutter UI is a design prototype. Chat previews are sample data and messages typed in a chat are local to that screen. The server can relay test messages between connected Socket.IO clients, but it does not yet authenticate users or persist messages.

## Build the APK

Open the GitHub Actions tab and run **Build Bilal Hany APK**, or push a change under `bilal-hany-app/`. Download the artifact named `bilal-hany-release-apk` from a successful run.

## Run the backend locally

Requires Node.js 20 or newer.

```bash
cd bilal-hany-server
npm install
npm start
```

Open `http://localhost:3000/` to check the health endpoint.

## Important production work remaining

Before real users or public deployment: add authentication, a persistent database, private conversations and membership checks, rate limits, secure transport, push notifications, privacy controls, and a reviewed end-to-end encryption design. The current relay broadcasts test messages to all connected clients and is not suitable for private chats.
