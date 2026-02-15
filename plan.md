# TiqTac (Electron) — Plan v2 (coherent + dependency-safe)

> Goal: a cross-platform desktop app that records audio (mic + optional system audio), stores recordings locally, transcribes with Whisper, and runs GPT analysis (summary, action items, custom prompts) — with strong security and a clean architecture.

---

## 0) Non-Negotiables

- **Security first:** API keys never stored in plaintext; use OS keychain.
- **Offline-friendly:** recordings + transcripts stored locally (SQLite).
- **Predictable builds:** avoid brittle native deps where possible; when needed, rebuild native modules against Electron’s ABI.
- **Cross-platform:** macOS + Windows first, Linux best-effort (system audio capture varies).

---

## 1) Target Runtime + Tooling Strategy (prevents Node 24 pain)

### 1.1 Electron Runtime (what the app actually runs)
- **Electron:** `^40` (current stable line; includes Node 24.x inside Electron)  
  - Electron releases show Electron 40 shipping with **Node 24.13.0**.  
  - Source: Electron releases table. :contentReference[oaicite:0]{index=0}

### 1.2 Dev Tooling Node (what `npm install` runs on your machine/CI)
- **Pin dev Node to 22 LTS** (via `.nvmrc` / Volta).  
  Why: some native modules have had Node 24 breakages historically (notably `better-sqlite3`), and the install step runs on *your tooling Node*, not Electron’s embedded Node. :contentReference[oaicite:1]{index=1}

✅ Result: You still *ship* Node 24 via Electron 40, but your dependency install/build is stable.

---

## 2) Tech Stack

### 2.1 UI / Renderer
- React 18 + TypeScript
- Vite (renderer bundling)
- TailwindCSS
- State: Zustand (simple) or Redux Toolkit (only if needed)

### 2.2 Main Process
- TypeScript
- IPC via `contextBridge` (preload) with strict channel allow-list
- SQLite via `better-sqlite3` (fast, local, no daemon)

### 2.3 Network / AI
- OpenAI API calls from **main process** only (never expose keys to renderer)
- Use `fetch` (built-in) or `undici` (optional); keep axios out unless you truly need it

---

## 3) Dependency Set (curated + compatible)

### 3.1 Core App
```bash
# Electron + build
npm i electron
npm i -D electron-builder @electron/rebuild

# Renderer
npm i react react-dom
npm i -D vite @vitejs/plugin-react typescript

# Styling
npm i -D tailwindcss postcss autoprefixer

# Utilities
npm i zod uuid
npm i -D @types/uuid