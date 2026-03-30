# Flodo Task Manager 📋

A full-stack Task Management app built with **Flutter** (frontend) and **FastAPI + SQLite** (backend).

---

## 📌 Track & Stretch Goal

- **Track Chosen:** Track A — Full-Stack Builder (Flutter + Python FastAPI)
- **Stretch Goal:** Recurring Tasks Logic — When a recurring task is marked "Done", a new copy is auto-created with the next due date (Daily or Weekly).

---

## ✨ Features

- ✅ Create, Read, Update, Delete tasks (CRUD)
- ✅ Task fields: Title, Description, Due Date, Status, Blocked By
- ✅ **Blocked By logic** — tasks are visually greyed out until their dependency is "Done"
- ✅ **Draft saving** — if you minimize the app while typing a new task, your text is restored when you return
- ✅ **Search** — filter tasks by title in real-time
- ✅ **Status filter** — filter by To-Do / In Progress / Done
- ✅ **2-second simulated delay** on Create/Update with loading state + double-tap prevention
- ✅ **Recurring tasks** — Daily or Weekly recurrence with auto next-occurrence creation
- ✅ Dark theme with polished UI

---

## 🛠️ Tech Stack

| Layer    | Technology |
|----------|------------|
| Frontend | Flutter / Dart |
| Backend  | Python FastAPI |
| Database | SQLite (via SQLAlchemy + aiosqlite) |
| State    | Provider pattern |
| Drafts   | SharedPreferences |

---

## 🚀 Setup Instructions

### Prerequisites

Make sure you have these installed:

| Tool | Check | Install |
|------|-------|---------|
| Python 3.10+ | `python --version` | [python.org](https://python.org) |
| Flutter 3.x | `flutter --version` | [flutter.dev](https://flutter.dev/docs/get-started/install) |
| Android Studio / Emulator | - | [developer.android.com](https://developer.android.com/studio) |

---

### Step 1: Start the Python Backend

```bash
# Navigate to backend folder
cd backend

# Create a virtual environment (keeps dependencies isolated)
python -m venv venv

# Activate it
# On Mac/Linux:
source venv/bin/activate
# On Windows:
venv\Scripts\activate

# Install dependencies
pip install -r requirements.txt

# Start the server
uvicorn main:app --host 0.0.0.0 --port 8000 --reload
```

You should see:
```
INFO:     Uvicorn running on http://0.0.0.0:8000
INFO:     ✅ Database connected
```

Test it by visiting: [http://localhost:8000](http://localhost:8000)  
API docs available at: [http://localhost:8000/docs](http://localhost:8000/docs)

---

### Step 2: Run the Flutter App

Open a **new terminal window** (keep the backend running in the first).

```bash
# Navigate to flutter folder
cd flutter_app

# Download Flutter packages
flutter pub get

# Check available devices
flutter devices

# Run on Android emulator
flutter run

# OR run on a connected physical Android device
flutter run

# OR run on Chrome (web) — note: localhost URL might need changing
flutter run -d chrome
```

> **Important for physical devices:** Change the `baseUrl` in `lib/services/api_service.dart`  
> from `http://10.0.2.2:8000` to your computer's local IP (e.g., `http://192.168.1.10:8000`)

---

### Step 3: Using the App

1. **Create tasks** using the purple "+ New Task" button
2. **Edit tasks** by tapping any task card
3. **Change status** quickly by tapping the status chip on a card
4. **Search** using the search bar at the top
5. **Filter** by status using the chips below the search bar
6. **Block a task** using the "Blocked By" dropdown — it will grey out until the dependency is Done
7. **Recurring tasks** — toggle "Recurring Task", pick Daily or Weekly; when marked Done, a new task appears automatically

---

## 📁 Project Structure

```
task_app/
├── backend/
│   ├── main.py              # FastAPI server — all API routes
│   ├── requirements.txt     # Python dependencies
│   └── tasks.db             # SQLite database (auto-created on first run)
│
└── flutter_app/
    ├── lib/
    │   ├── main.dart                    # App entry point
    │   ├── models/
    │   │   └── task.dart                # Task data model
    │   ├── services/
    │   │   └── api_service.dart         # HTTP calls to backend
    │   ├── providers/
    │   │   └── task_provider.dart       # State management (Provider)
    │   ├── screens/
    │   │   ├── task_list_screen.dart    # Main list screen
    │   │   └── task_form_screen.dart    # Create / Edit screen
    │   └── widgets/
    │       └── task_card.dart           # Individual task card UI
    ├── pubspec.yaml                     # Flutter dependencies
    └── android/
        └── app/src/main/
            └── AndroidManifest.xml     # Android permissions
```

---

## 🤖 AI Usage Report

This project was built with significant assistance from Claude (Anthropic).

### Most Helpful Prompts

1. **"Build a FastAPI backend with SQLite for a task management app with these exact fields: title, description, due_date, status, blocked_by_id, is_recurring, recur_interval. Add a 2-second simulated delay on create/update."**  
   → Generated the entire `main.py` including the recurring task auto-creation logic in one pass.

2. **"Write a Flutter Provider class that manages task state including search query, status filter, and calls to ApiService. Include optimistic UI updates."**  
   → Produced a clean `task_provider.dart` that exactly matched the architecture needed.

3. **"Create a Flutter task card widget that renders differently when a task is 'blocked' (greyed out, lock icon, warning text) versus normal."**  
   → Produced the `TaskCard` widget with animated opacity and all the blocked/status visual states.

### When AI Got It Wrong (and the Fix)

**Problem:** The AI initially used `localhost` as the Android emulator base URL in `api_service.dart`, which doesn't work — Android emulators use `10.0.2.2` to reach the host machine's localhost.

**Fix:** Updated `baseUrl` to `http://10.0.2.2:8000` and added a comment explaining this quirk, plus instructions in the README for physical device users.

---

## 📝 Technical Decisions

1. **Why FastAPI over Flask/Django?** FastAPI is async-native (using `databases` + `aiosqlite`), which is perfect for the simulated 2-second delay requirement. It also auto-generates `/docs` which speeds up debugging.

2. **Why Provider over Riverpod/Bloc?** Provider is Flutter's officially recommended beginner-friendly state solution. It's sufficient for this app's complexity and keeps the code readable.

3. **Why SharedPreferences for drafts?** It's the simplest persistent key-value store in Flutter. The draft only needs to store two strings (title + description), making SharedPreferences a perfect fit.
