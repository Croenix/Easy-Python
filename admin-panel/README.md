# Easy Python Admin — Java 17 Backend & Secure HTML Frontend

A standalone, production-oriented administration dashboard for the **Easy Python** educational platform built with **Java 17** and **HTML5 / CSS / JavaScript**, engineered with **Maximum Security**.

---

## 🔒 Security Architecture Highlights

1. **Hidden Supabase Credentials**:
   - The frontend browser never interacts directly with Supabase with sensitive keys. All requests are securely brokered through the Java backend proxy.
2. **Anti-CSRF Defense**:
   - Cryptographic anti-CSRF token generated via `SecureRandom` on every authenticated session.
   - Non-GET requests (`POST`, `PUT`, `PATCH`, `DELETE`) require the `X-CSRF-Token` header.
3. **Session Hardening**:
   - Session identifiers generated using 256-bit entropy (`SecureRandom`).
   - Delivered via `HttpOnly`, `SameSite=Strict`, `Path=/` cookies to eliminate XSS session hijacking.
   - Automatic 4-hour idle expiration.
4. **Hardened HTTP Security Headers**:
   - `Content-Security-Policy (CSP)`
   - `X-Frame-Options: DENY` (anti-clickjacking)
   - `X-Content-Type-Options: nosniff` (anti-MIME confusion)
   - `X-XSS-Protection: 1; mode=block`
   - `Strict-Transport-Security (HSTS)`
   - `Referrer-Policy: strict-origin-when-cross-origin`
   - `Permissions-Policy`
5. **Brute-Force Rate Limiting**:
   - Client IP tracking restricting login attempts to 10 per minute and general API requests to 60 per minute.
6. **Path Traversal Guard**:
   - Static file server normalizes file paths and strictly verifies files reside within the authorized `web/` directory.
7. **Role-Based Access Control (RBAC)**:
   - Evaluates the user's role against Supabase `user_roles`. Ordinary student accounts are blocked from receiving admin sessions.

---

## 🚀 Running the Server

### Windows
Run `run.bat` or execute in PowerShell / Command Prompt:
```cmd
cd admin-panel
javac -d bin src/com/easypython/admin/config/*.java src/com/easypython/admin/security/*.java src/com/easypython/admin/service/*.java src/com/easypython/admin/handlers/*.java src/com/easypython/admin/*.java
java -cp bin com.easypython.admin.AdminServer
```

Open your browser at:
**`http://localhost:8085`**

---

## 📱 Mobile App Synchronization
- Changes made in the admin panel and marked as **Published** write directly to the shared Supabase PostgreSQL database.
- The Easy Python Android mobile application queries the published records live.
- New courses, interactive Python snippets, quizzes, and announcements appear immediately inside the Android application without modifying Flutter source code or releasing a new APK.
