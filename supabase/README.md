# Supabase PostgreSQL Database — Easy Python LMS

This directory contains database schema migrations and seed scripts for the **Easy Python** mobile application and **Easy Python Admin** dashboard.

---

## 🗄️ Database Architecture

The schema defines a full Learning Management System (LMS) with Row-Level Security (RLS) enabled on all tables:

| Table | Purpose |
| :--- | :--- |
| `profiles` | User profiles linked to `auth.users(id)`. |
| `user_roles` | Role-based authorization (`admin`, `instructor`, `student`). |
| `categories` | Course topic taxonomy and categorizations. |
| `courses` | Main courses with difficulty levels, ordering, and publishing lifecycle. |
| `modules` | Sequential chapters and stages within a course. |
| `lessons` | Lessons with duration, overview, and free preview flags. |
| `lesson_blocks` | Ordered content blocks: `rich_text`, `code`, `callout`, `image`, `video`, `pdf`. |
| `lesson_resources` | Downloadable cheatsheets, slide decks, and code archives. |
| `quizzes` | Assessments with passing score criteria and time limits. |
| `questions` | Question bank: Multiple choice, True/False, Fill in blanks, Code prediction. |
| `question_options` | Answer options with correct designation. |
| `quiz_attempts` | Quiz evaluation attempts, scores, and timestamps. |
| `enrollments` | Student course enrollments and overall completion percentages. |
| `lesson_progress` | Granular completion tracking per student per lesson. |
| `announcements` | Global and course-specific announcements displayed in the Android app. |
| `certificates` | Verified course completion awards with unique codes (`EP-XXXXXX-XXXX`). |

---

## 🔒 Security & RPC Functions

1. **`grade_quiz_attempt(p_quiz_id uuid, p_answers jsonb)`**:
   - Evaluates quiz attempts securely on the PostgreSQL server.
   - Prevents leaking correct answers to student-facing client queries.
2. **`is_admin_or_instructor(uid uuid)`**:
   - Secure helper function checking whether the user holds an administrative role in `user_roles`.
3. **Row-Level Security (RLS)**:
   - Public/student users can only view **published** courses, modules, lessons, blocks, and quizzes.
   - Administrators and instructors (verified via `user_roles`) have full CRUD access.

---

## 🚀 Running Migrations in Supabase

1. Open your [Supabase Project Dashboard](https://supabase.com/dashboard/project/kitfziukeqwepsdgksnn).
2. Navigate to **SQL Editor**.
3. Run `migrations/20261129000000_init_easy_python_schema.sql` (Creates all tables, RLS policies, triggers, and functions).
4. Run `migrations/20261129000001_seed_initial_content.sql` (Seeds initial categories, course roadmap, modules, lessons, code blocks, and quizzes).
