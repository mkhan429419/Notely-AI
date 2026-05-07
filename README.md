Notely AI – Mobile Application
Project Overview

Notely AI is an intelligent multilingual note-taking and productivity application designed to help users organize, summarize, and manage notes efficiently. The app uses AI-powered features for smart formatting, task extraction, and translation, providing a seamless user experience for students, professionals, and general users.

App Information

App Name: Notely AI

Platform: Cross-platform (Android & iOS)

Framework: Flutter (Dart)

Primary Language: Dart

Database: SQLite (planned for note storage)

AI Integration: Gemini API (for summarization), Google Translate API (for multilingual support)

Current Implementation
Splash / Logo Screen

The splash screen displays:

"Notely AI" text in bold orange (#FF6B35)

Custom orange symbol (arrow / folded paper design)

Vertical black separator line

Tagline: "AI Note Manager" in two lines

Minimalist white background

Fully responsive layout ensuring all elements are visible on various screen sizes

Authentication Screens

Sign Up Screen: Email and password input fields, Sign Up button, link to Login

Login Screen: Email and password input, Login button, navigation to Dashboard

Dashboard / Notes List

Scrollable list of notes displayed as cards

Gradient backgrounds on cards (bonus design feature)

Quick actions (placeholder buttons for Edit, Translate)

Note Detail & Edit Screens

Note Detail Screen: Full note content display with Edit & Translate buttons

Edit Note Screen: Form-based UI for editing title, description, and tags

Translate Screens

Translate Input Screen: Display note for translation

Translated Output Screen: Shows translated text with RTL support for Arabic

Project Structure

lib/
  ├── main.dart                 # App entry point
  └── screens/
      ├── logo_screen.dart      # Splash / Logo screen
      ├── signup_screen.dart    # Sign Up screen
      ├── login_screen.dart     # Login screen
      ├── dashboard_screen.dart # Notes List / Dashboard
      ├── note_detail_screen.dart
      ├── edit_note_screen.dart
      ├── translate_screen.dart
      └── translated_screen.dart
Design Features

Consistent Theme: Orange accent (#FF6B35), white backgrounds, rounded buttons/cards

Typography: Roboto font family with clear hierarchy

Layout: Responsive Column/Row/ListView/Stack combinations for all screens

Navigation: Smooth flow between screens using Navigator.push and Navigator.pushReplacement

AI Features: Summarization, task extraction (planned), translation

Setup Instructions

Install Flutter (if not installed)

Flutter installation guide

Get Dependencies
flutter pub get

Run the App
flutter run

Next Steps

Complete all remaining screens (Profile, Settings)

Integrate local database (SQLite) for persistent note storage

Integrate AI APIs (Gemini for summarization, Google Translate for translations)

Implement additional features: Dark mode toggle, note search/filter, card animations

Notes for Submission

Include screenshots of all implemented screens in the screenshots/ folder

Ensure all screen elements are visible and consistent with design guidelines

Follow proper code structure and naming conventions for easy readability