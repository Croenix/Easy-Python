# Easy Python — Complete Educational Platform

**Easy Python** is a comprehensive educational ecosystem consisting of an **Android/iOS Mobile Learning Application** (Flutter) and a separate **Web Administration & LMS Dashboard** (Java 17 + HTML5/CSS/JavaScript with Maximum Security), unified by a shared **Supabase PostgreSQL** backend.

---

## 🏗️ Repository Architecture

```
Easy Python/
├── admin-panel/              # Standalone Web Administration Portal (Java 17 + HTML5/JS)
│   ├── src/com/easypython/admin/
│   │   ├── AdminServer.java         # High-performance Java 17 HTTP Server
│   │   ├── config/AppConfig.java    # Supabase & server configuration
│   │   ├── security/                # Anti-CSRF, SessionManager, RateLimiter, SecurityHeaders
│   │   ├── service/SupabaseService  # Authenticated backend proxy to Supabase
│   │   └── handlers/                # Auth, REST Proxy, and Safe Static File Handlers
│   ├── web/                         # Responsive SaaS Web UI (HTML5, CSS3, ES6 JS)
│   │   ├── index.html               # Single-page LMS dashboard (15 modules)
│   │   ├── css/app.css              # Custom SaaS theme (#16A36A green, dark/light modes)
│   │   ├── js/                      # API client with CSRF protection & lesson block editor
│   │   └── assets/                  # App branding and icons
│   ├── run.bat                      # 1-Click Windows server startup
│   ├── run.sh                       # 1-Click Linux/macOS server startup
│   └── README.md                    # Admin panel security architecture
│
├── android/                  # Android Native Shell (Flutter engine & native bindings)
├── ios/                      # iOS Native Shell (configured for upcoming iOS release)
├── lib/                      # Flutter Application Core Source
│   ├── main.dart                    # Application entry point & screen navigation
│   ├── python_ide_screen.dart       # PyCharm-inspired on-device Python IDE simulator
│   ├── python_teaching_mode.dart    # Interactive teaching mode & lessons
│   ├── pyodide_runner.dart          # Local Python code execution sandbox
│   ├── on_device_tutor.dart         # Local offline AI tutor integration
│   ├── content_pack.dart            # Curriculum pack loader & parser
│   ├── lesson_content.dart          # Lesson data guides & practicals
│   ├── lesson_retriever.dart        # Context-aware lesson retriever
│   ├── model_manager.dart           # On-device GGUF model manager
│   └── design_system.dart           # Mobile design tokens & widgets
│
├── assets/                   # Bundled Assets & Offline Packs
│   ├── branding/                    # Application icons & wordmarks
│   ├── content/en/python-v1.json    # Initial 4-stage Python curriculum pack
│   ├── fonts/                       # Poppins font family
│   ├── prompts/                     # Tutor prompt templates
│   └── pyodide/                     # Offline Pyodide runtime & WASM assets
│
├── supabase/                 # Supabase Cloud Backend & Database
│   ├── migrations/                  # Production PostgreSQL migrations
│   │   ├── 20261129000000_init_easy_python_schema.sql  # Complete LMS schema & RLS policies
│   │   └── 20261129000001_seed_initial_content.sql     # Initial curriculum seed data
│   └── README.md                    # Schema documentation & execution guide
│
├── start-admin.bat           # 1-Click launcher for Admin Panel (Windows)
├── start-admin.sh            # 1-Click launcher for Admin Panel (Linux/macOS)
├── pubspec.yaml              # Flutter dependencies and asset registrations
├── .gitignore                # Production gitignore (Java, Flutter, Android, iOS, Web)
└── README.md                 # Project documentation
```

---

## 🚀 Quick Start Guide

### 1. Launching the Admin Panel (Java 17 + HTML5)
The admin panel is completely standalone and requires only **Java 17** (no external Maven, Gradle, or npm installation needed).

**Windows**:
```cmd
start-admin.bat
```
*(Or navigate to `admin-panel/` and run `run.bat`)*

**Linux / macOS**:
```bash
chmod +x start-admin.sh
./start-admin.sh
```

Once started, open your browser at:
👉 **`http://localhost:8085`**

#### Admin Security Features
- **Hidden Credentials**: Supabase API keys remain protected on the Java backend.
- **Anti-CSRF Defense**: Cryptographic double-submit token validation on state-changing requests.
- **Session Hardening**: 256-bit `SecureRandom` session IDs delivered via `HttpOnly`, `SameSite=Strict` cookies.
- **Hardened HTTP Headers**: Content-Security-Policy (CSP), `X-Frame-Options: DENY`, `X-Content-Type-Options: nosniff`.
- **Brute-Force Rate Limiting**: Max 10 login attempts/min and 60 API requests/min per IP.

---

### 2. Running the Flutter Mobile App (Android & iOS)

Requirements:
- Flutter SDK (3.13+)
- Android Studio / Android SDK (for Android build)
- Xcode (for iOS build, macOS only)

```bash
# 1. Fetch dependencies
flutter pub get

# 2. Run unit tests
flutter test

# 3. Launch on connected Android device or emulator
flutter run
```

To create a release APK:
```bash
flutter build apk --release
```

---

### 3. Supabase Database Setup

Connects to the project at: `https://kitfziukeqwepsdgksnn.supabase.co`

To apply database tables and seed initial curriculum:
1. Open the [Supabase Dashboard SQL Editor](https://supabase.com/dashboard/project/kitfziukeqwepsdgksnn).
2. Execute `supabase/migrations/20261129000000_init_easy_python_schema.sql`.
3. Execute `supabase/migrations/20261129000001_seed_initial_content.sql`.
4. Create an admin user under **Authentication** → **Users**, and assign the `admin` role in `public.user_roles`:
   ```sql
   insert into public.user_roles (user_id, role)
   values ('<YOUR-USER-UID>', 'admin')
   on conflict do nothing;
   ```

---

## 📱 Mobile App Synchronization Workflow

When an instructor or administrator creates or updates content in the **Admin Panel**:
1. Marking a course, module, lesson, quiz, or announcement as **Published** saves it to Supabase.
2. The Easy Python Android application queries published records live.
3. Content changes appear immediately in the student app **without requiring an Android APK update or app reinstallation**.
