# InterviewAI 🎯

> AI-powered mock interview coach that adapts to your career goals.

![Flutter](https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white)
![Gemini AI](https://img.shields.io/badge/Gemini_AI-4285F4?style=for-the-badge&logo=google&logoColor=white)

---

## 📱 About

InterviewAI is a Flutter-based mobile application that helps developers and designers
prepare for technical interviews using Google's Gemini AI. The app generates role-specific
questions, evaluates answers in real-time, and tracks performance over time.

---

## ✨ Features

- 🤖 **AI-Generated Questions** — Role-specific technical questions powered by Gemini 3.5 Flash-Lite
- 📊 **Smart Evaluation** — Detailed feedback with score, strengths, and improvement areas
- 🎯 **8 Job Roles** — Flutter, React, Python, Data Analyst, UI/UX, Backend, DevOps, AI/ML
- 📈 **Session History** — Track your progress across multiple sessions locally
- 🌙 **Dark Theme** — Premium dark UI inspired by modern design systems
- ⚡ **Smooth Animations** — Fluid transitions and micro-interactions throughout

---

## 🏗️ Architecture
Flutter App
│
├── Gemini API (called directly, key from secrets.json)
│
└── Local Storage (shared_preferences)

---

## 🛠️ Tech Stack

| Layer | Technology |
|-------|-----------|
| Frontend | Flutter (Dart) |
| AI Model | Google Gemini 3.5 Flash-Lite |
| Local Storage | shared_preferences |
| Animations | flutter_animate |
| Fonts | Google Fonts (Poppins) |

---

## 📂 Project Structure
lib/
├── main.dart
├── screens/
│   ├── splash_screen.dart
│   ├── home_screen.dart
│   ├── interview_screen.dart
│   ├── feedback_screen.dart
│   └── history_screen.dart
├── services/
│   ├── gemini_service.dart
│   └── history_service.dart
└── models/

---

## 🚀 Getting Started

### Prerequisites
- Flutter SDK (3.x+)
- Google Gemini API key — [Get here](https://aistudio.google.com)

### Installation

```bash
# Clone the repo
git clone https://github.com/Ahmed-javeri/interview_coach.git

# Install dependencies
cd interview_coach
flutter pub get

# Run the app
flutter run
```

### Environment Setup

1. Copy `secrets.example.json` to `secrets.json` (already ignored by git).
2. Paste your Gemini API key into `GEMINI_API_KEY`. Optionally change `GEMINI_MODEL`.
3. Run or build with the secrets file:

```bash
flutter run --dart-define-from-file=secrets.json
flutter build apk --release --dart-define-from-file=secrets.json
```

In VS Code, the "InterviewAI" launch configuration already passes the file.

> The key is compiled into the app, so don't share the APK publicly.

---

## 📸 Screenshots

| Splash | Home | Interview |
|--------|------|-----------|
| ![Splash](screenshots/splash.png) | ![Home](screenshots/home.png) | ![Interview](screenshots/interview.png) |

| Feedback | History |
|----------|---------|
| ![Feedback](screenshots/feedback.png) | ![History](screenshots/history.png) |

---

## 👨‍💻 Author

**Muhammad Ahmed Javeri** — BS Information Technology, Bahria University Karachi  
Building real-world AI applications as portfolio projects.

---

## 📄 License

MIT License — feel free to use this project for learning and portfolio purposes.