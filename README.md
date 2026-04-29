# Notely AI - Mobile Application

## Auth API (MongoDB)

User accounts are stored in **MongoDB** via a small **Node.js** REST API under `server/`. The Flutter app never talks to MongoDB directly; it calls `http://…/api/auth/*` over HTTPS in production.

### Prerequisites

- [Node.js](https://nodejs.org/) 18+
- MongoDB running locally (`mongodb://127.0.0.1:27017`) or a [MongoDB Atlas](https://www.mongodb.com/atlas) connection string

### Backend setup

```bash
cd server
cp .env.example .env
# Edit .env: set MONGODB_URI and JWT_SECRET (long random string)
npm install
npm run dev
```

Health check: `curl http://127.0.0.1:3000/health`

### Flutter: point to your API

Default base URL is `http://127.0.0.1:3000` (iOS simulator / desktop).

- **Android emulator** (host machine):  
  `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000`

### Password reset email (from your Gmail)

The app uses **Nodemailer** to send mail **as your Gmail address**. That uses Google’s built-in app mail path (`service: 'gmail'`) — you are **not** required to use Mailtrap, SendGrid, or your own SMTP hostname. You only need:

1. A Gmail account  
2. **2-Step Verification** on that Google account  
3. A **Google App Password** (16 characters): [App passwords](https://myaccount.google.com/apppasswords) — *not* your normal Gmail sign-in password  

In `server/.env`:

```env
GMAIL_USER=you@gmail.com
GMAIL_APP_PASSWORD=xxxx xxxx xxxx xxxx
PUBLIC_API_BASE_URL=http://127.0.0.1:3000
```

Optional: `GMAIL_FROM=you@gmail.com` if the visible “From” should differ (defaults to `GMAIL_USER`).

Reset emails contain a link to **`/reset-password-page`** on this API (a small HTML form that calls `POST /api/auth/reset-password`).

| Variable | Purpose |
|----------|---------|
| `PUBLIC_API_BASE_URL` | **No trailing slash.** URL the user can open from the email (see below). |

**Important:** `PUBLIC_API_BASE_URL` must be reachable in the browser that opens the link. `http://127.0.0.1:3000` only works on the **same computer** running the API. From a **phone**, use **ngrok** (`ngrok http 3000`) and set `PUBLIC_API_BASE_URL` to the HTTPS URL ngrok gives you, or your deployed API URL.

If `GMAIL_USER` / `GMAIL_APP_PASSWORD` are missing and `SMTP_HOST` is not set, **no email is sent** (check server logs for `[mail]` warnings).

#### Other providers (optional)

If you leave `GMAIL_*` empty, you can set **`SMTP_HOST`**, **`SMTP_PORT`**, **`SMTP_USER`**, **`SMTP_PASS`**, **`SMTP_FROM`** (e.g. [Mailtrap](https://mailtrap.io) for testing).

### Password reset without email (dev only)

Set in `server/.env`:

```env
DEV_RETURN_RESET_TOKEN=true
```

The forgot-password JSON response will include `devResetToken` so you can complete reset in the app. **Turn this off for any shared or production environment.** Reset emails are sent when `GMAIL_*` or `SMTP_*` is configured, regardless of this flag.

---

## Flutter app

```bash
flutter pub get
flutter run
```

### Project layout (auth-related)

```
lib/
  bootstrap.dart                 # Wires storage + API + AuthProvider
  main.dart
  core/
    config/api_config.dart       # API_BASE_URL dart-define
    validators/auth_validators.dart
  models/session_user.dart
  providers/auth_provider.dart
  services/
    token_storage.dart
    secure_token_storage.dart
    auth_api_client.dart
    auth_repository.dart
  screens/
    logo_screen.dart
    login_screen.dart
    sign_up_screen.dart
    forgot_password_screen.dart
    reset_password_screen.dart
    dashboard_screen.dart
server/
  src/index.js                   # Express app
  src/routes/authRoutes.js
  src/routes/resetPasswordPage.js
  src/services/mail.js
  src/models/User.js
```

## Project Overview
Notely AI is an Intelligent Multilingual Note-Taking and Productivity Application designed to help users organize, summarize, and manage their notes efficiently using AI-powered features.

## App Information
- **App Name**: Notely AI
- **Platform**: Cross-platform (Android & iOS)
- **Framework**: Flutter (Dart)

## Current Implementation

### Logo/Splash Screen
The logo screen displays:
- **Notely AI** text in bold orange color (fully visible)
- Orange stylized symbol (arrow/folded paper design)
- Vertical black separator line
- "AI note manager" tagline in two lines

## Project Structure
```
lib/
  ├── main.dart              # App entry point
  └── screens/
      └── logo_screen.dart   # Logo/Splash screen implementation
```

## Setup Instructions

1. **Install Flutter** (if not already installed):
   - Follow instructions at: https://flutter.dev/docs/get-started/install

2. **Get Dependencies**:
   ```bash
   flutter pub get
   ```

3. **Run the App**:
   ```bash
   flutter run
   ```

## Design Features
- Minimalist white background
- Orange color theme (#FF6B35)
- Custom orange symbol using CustomPainter
- Responsive layout ensuring "Notely AI" text is always fully visible
- Clean typography with Roboto font family

## Next Steps
- Add navigation to other screens
- Implement remaining screens (Login, Home, etc.)
- Add database integration (SQLite)
- Integrate AI APIs (Gemini, Google Translate)
