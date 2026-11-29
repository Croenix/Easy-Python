-- Easy Python Schema Initialization
-- Migration: 20261129000000_init_easy_python_schema.sql
-- Enables UUID generation and sets up production-grade LMS schema

create extension if not exists "uuid-ossp";

-- 1. Profiles Table
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text not null,
  full_name text,
  avatar_url text,
  bio text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- 2. User Roles Table
create table if not exists public.user_roles (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  role text not null check (role in ('admin', 'instructor', 'student')),
  created_at timestamptz not null default now(),
  constraint unique_user_role unique (user_id, role)
);

-- 3. Categories Table
create table if not exists public.categories (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  slug text not null unique,
  description text,
  icon text,
  sort_order int not null default 0,
  created_at timestamptz not null default now()
);

-- 4. Courses Table
create table if not exists public.courses (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  slug text not null unique,
  description text,
  category_id uuid references public.categories(id) on delete set null,
  thumbnail_url text,
  difficulty_level text not null default 'beginner' check (difficulty_level in ('beginner', 'intermediate', 'advanced', 'all_levels')),
  status text not null default 'draft' check (status in ('draft', 'published', 'archived')),
  sort_order int not null default 0,
  estimated_hours numeric default 0,
  created_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- 5. Modules Table
create table if not exists public.modules (
  id uuid primary key default gen_random_uuid(),
  course_id uuid not null references public.courses(id) on delete cascade,
  title text not null,
  subtitle text,
  description text,
  order_index int not null default 0,
  status text not null default 'draft' check (status in ('draft', 'published', 'archived')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- 6. Lessons Table
create table if not exists public.lessons (
  id uuid primary key default gen_random_uuid(),
  module_id uuid not null references public.modules(id) on delete cascade,
  title text not null,
  subtitle text,
  slug text,
  overview text,
  minutes int not null default 10,
  order_index int not null default 0,
  status text not null default 'draft' check (status in ('draft', 'published', 'archived')),
  is_free_preview boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- 7. Lesson Blocks Table
create table if not exists public.lesson_blocks (
  id uuid primary key default gen_random_uuid(),
  lesson_id uuid not null references public.lessons(id) on delete cascade,
  block_type text not null check (block_type in ('rich_text', 'code', 'image', 'video', 'pdf', 'callout', 'quiz_inline')),
  order_index int not null default 0,
  content jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- 8. Lesson Resources Table
create table if not exists public.lesson_resources (
  id uuid primary key default gen_random_uuid(),
  lesson_id uuid not null references public.lessons(id) on delete cascade,
  title text not null,
  resource_type text not null check (resource_type in ('pdf', 'code_file', 'external_link', 'cheatsheet')),
  url text not null,
  file_size_bytes bigint,
  created_at timestamptz not null default now()
);

-- 9. Quizzes Table
create table if not exists public.quizzes (
  id uuid primary key default gen_random_uuid(),
  module_id uuid references public.modules(id) on delete cascade,
  lesson_id uuid references public.lessons(id) on delete set null,
  title text not null,
  description text,
  pass_percentage int not null default 70,
  time_limit_minutes int default 0,
  status text not null default 'draft' check (status in ('draft', 'published', 'archived')),
  order_index int not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- 10. Questions Table
create table if not exists public.questions (
  id uuid primary key default gen_random_uuid(),
  quiz_id uuid not null references public.quizzes(id) on delete cascade,
  question_text text not null,
  question_type text not null check (question_type in ('multiple_choice', 'true_false', 'fill_in_blank', 'code_output')),
  points int not null default 1,
  code_snippet text,
  explanation text,
  correct_answer text,
  order_index int not null default 0,
  created_at timestamptz not null default now()
);

-- 11. Question Options Table
create table if not exists public.question_options (
  id uuid primary key default gen_random_uuid(),
  question_id uuid not null references public.questions(id) on delete cascade,
  option_text text not null,
  is_correct boolean not null default false,
  order_index int not null default 0
);

-- 12. Quiz Attempts Table
create table if not exists public.quiz_attempts (
  id uuid primary key default gen_random_uuid(),
  quiz_id uuid not null references public.quizzes(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  score int not null default 0,
  max_score int not null default 0,
  percentage numeric not null default 0,
  passed boolean not null default false,
  submitted_answers jsonb default '{}'::jsonb,
  created_at timestamptz not null default now()
);

-- 13. Enrollments Table
create table if not exists public.enrollments (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  course_id uuid not null references public.courses(id) on delete cascade,
  enrolled_at timestamptz not null default now(),
  completed_at timestamptz,
  progress_percentage numeric not null default 0,
  constraint unique_user_enrollment unique (user_id, course_id)
);

-- 14. Lesson Progress Table
create table if not exists public.lesson_progress (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  lesson_id uuid not null references public.lessons(id) on delete cascade,
  is_completed boolean not null default false,
  completed_at timestamptz,
  last_accessed_at timestamptz not null default now(),
  constraint unique_user_lesson_progress unique (user_id, lesson_id)
);

-- 15. Announcements Table
create table if not exists public.announcements (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  content text not null,
  course_id uuid references public.courses(id) on delete cascade,
  status text not null default 'draft' check (status in ('draft', 'published', 'scheduled')),
  scheduled_for timestamptz,
  created_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- 16. Certificates Table
create table if not exists public.certificates (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  course_id uuid not null references public.courses(id) on delete cascade,
  certificate_code text not null unique,
  issued_at timestamptz not null default now(),
  download_url text
);

-- Function & Trigger to automatically handle updated_at
create or replace function public.handle_updated_at()
returns trigger as $$
begin
  new.updated_at = now();
  return new;
end;
$$ language plpgsql;

create or replace trigger tr_courses_updated_at
  before update on public.courses
  for each row execute function public.handle_updated_at();

create or replace trigger tr_modules_updated_at
  before update on public.modules
  for each row execute function public.handle_updated_at();

create or replace trigger tr_lessons_updated_at
  before update on public.lessons
  for each row execute function public.handle_updated_at();

create or replace trigger tr_lesson_blocks_updated_at
  before update on public.lesson_blocks
  for each row execute function public.handle_updated_at();

create or replace trigger tr_quizzes_updated_at
  before update on public.quizzes
  for each row execute function public.handle_updated_at();

create or replace trigger tr_announcements_updated_at
  before update on public.announcements
  for each row execute function public.handle_updated_at();

-- Auto-create profile on auth.users signup
create or replace function public.handle_new_user()
returns trigger as $$
begin
  insert into public.profiles (id, email, full_name, avatar_url)
  values (
    new.id,
    new.email,
    coalesce(new.raw_user_meta_data->>'full_name', split_part(new.email, '@', 1)),
    coalesce(new.raw_user_meta_data->>'avatar_url', '')
  )
  on conflict (id) do update
  set email = excluded.email,
      full_name = coalesce(excluded.full_name, public.profiles.full_name);

  -- First user becomes admin automatically if no admin exists yet
  if not exists (select 1 from public.user_roles where role = 'admin') then
    insert into public.user_roles (user_id, role)
    values (new.id, 'admin')
    on conflict do nothing;
  else
    insert into public.user_roles (user_id, role)
    values (new.id, 'student')
    on conflict do nothing;
  end if;

  return new;
end;
$$ language plpgsql security definer;

-- Trigger for auth.users
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Helper function: is_admin_or_instructor(user_id)
create or replace function public.is_admin_or_instructor(uid uuid)
returns boolean as $$
begin
  return exists (
    select 1 from public.user_roles
    where user_id = uid and role in ('admin', 'instructor')
  );
end;
$$ language plpgsql security definer;

-- 17. Secure Quiz Grading Function
create or replace function public.grade_quiz_attempt(
  p_quiz_id uuid,
  p_answers jsonb
)
returns jsonb as $$
declare
  v_uid uuid;
  v_quiz record;
  v_q record;
  v_total_points int := 0;
  v_earned_points int := 0;
  v_user_answer text;
  v_correct_opt_id uuid;
  v_passed boolean := false;
  v_percentage numeric := 0;
  v_attempt_id uuid;
begin
  v_uid := auth.uid();
  if v_uid is null then
    raise exception 'Unauthorized';
  end if;

  select * into v_quiz from public.quizzes where id = p_quiz_id;
  if not found then
    raise exception 'Quiz not found';
  end if;

  for v_q in (select * from public.questions where quiz_id = p_quiz_id order by order_index asc) loop
    v_total_points := v_total_points + v_q.points;
    v_user_answer := p_answers->>v_q.id::text;

    if v_q.question_type in ('multiple_choice', 'true_false') then
      select id into v_correct_opt_id
      from public.question_options
      where question_id = v_q.id and is_correct = true
      limit 1;

      if v_user_answer is not null and v_user_answer = v_correct_opt_id::text then
        v_earned_points := v_earned_points + v_q.points;
      end if;
    elsif v_q.question_type in ('fill_in_blank', 'code_output') then
      if v_user_answer is not null and lower(trim(v_user_answer)) = lower(trim(coalesce(v_q.correct_answer, ''))) then
        v_earned_points := v_earned_points + v_q.points;
      end if;
    end if;
  end loop;

  if v_total_points > 0 then
    v_percentage := round((v_earned_points::numeric / v_total_points::numeric) * 100, 1);
  else
    v_percentage := 100;
  end if;

  v_passed := (v_percentage >= v_quiz.pass_percentage);

  insert into public.quiz_attempts (quiz_id, user_id, score, max_score, percentage, passed, submitted_answers)
  values (p_quiz_id, v_uid, v_earned_points, v_total_points, v_percentage, v_passed, p_answers)
  returning id into v_attempt_id;

  return jsonb_build_object(
    'attempt_id', v_attempt_id,
    'score', v_earned_points,
    'max_score', v_total_points,
    'percentage', v_percentage,
    'passed', v_passed
  );
end;
$$ language plpgsql security definer;

-- 18. Row Level Security Policies
alter table public.profiles enable row level security;
alter table public.user_roles enable row level security;
alter table public.categories enable row level security;
alter table public.courses enable row level security;
alter table public.modules enable row level security;
alter table public.lessons enable row level security;
alter table public.lesson_blocks enable row level security;
alter table public.lesson_resources enable row level security;
alter table public.quizzes enable row level security;
alter table public.questions enable row level security;
alter table public.question_options enable row level security;
alter table public.quiz_attempts enable row level security;
alter table public.enrollments enable row level security;
alter table public.lesson_progress enable row level security;
alter table public.announcements enable row level security;
alter table public.certificates enable row level security;

-- Profiles policies
create policy "Public read profiles" on public.profiles for select using (true);
create policy "Users update self profile" on public.profiles for update using (auth.uid() = id);
create policy "Admins manage profiles" on public.profiles for all using (public.is_admin_or_instructor(auth.uid()));

-- User roles policies
create policy "Users read own role" on public.user_roles for select using (auth.uid() = user_id or public.is_admin_or_instructor(auth.uid()));
create policy "Admins manage user roles" on public.user_roles for all using (public.is_admin_or_instructor(auth.uid()));

-- Categories policies
create policy "Public read categories" on public.categories for select using (true);
create policy "Admins manage categories" on public.categories for all using (public.is_admin_or_instructor(auth.uid()));

-- Courses policies
create policy "Read courses" on public.courses for select using (status = 'published' or public.is_admin_or_instructor(auth.uid()));
create policy "Admins manage courses" on public.courses for all using (public.is_admin_or_instructor(auth.uid()));

-- Modules policies
create policy "Read modules" on public.modules for select using (status = 'published' or public.is_admin_or_instructor(auth.uid()));
create policy "Admins manage modules" on public.modules for all using (public.is_admin_or_instructor(auth.uid()));

-- Lessons policies
create policy "Read lessons" on public.lessons for select using (status = 'published' or public.is_admin_or_instructor(auth.uid()));
create policy "Admins manage lessons" on public.lessons for all using (public.is_admin_or_instructor(auth.uid()));

-- Lesson blocks policies
create policy "Read lesson blocks" on public.lesson_blocks for select using (
  exists (select 1 from public.lessons l where l.id = lesson_id and (l.status = 'published' or public.is_admin_or_instructor(auth.uid())))
);
create policy "Admins manage lesson blocks" on public.lesson_blocks for all using (public.is_admin_or_instructor(auth.uid()));

-- Lesson resources policies
create policy "Read lesson resources" on public.lesson_resources for select using (true);
create policy "Admins manage lesson resources" on public.lesson_resources for all using (public.is_admin_or_instructor(auth.uid()));

-- Quizzes policies
create policy "Read quizzes" on public.quizzes for select using (status = 'published' or public.is_admin_or_instructor(auth.uid()));
create policy "Admins manage quizzes" on public.quizzes for all using (public.is_admin_or_instructor(auth.uid()));

-- Questions policies
create policy "Read questions" on public.questions for select using (public.is_admin_or_instructor(auth.uid()) or exists (select 1 from public.quizzes q where q.id = quiz_id and q.status = 'published'));
create policy "Admins manage questions" on public.questions for all using (public.is_admin_or_instructor(auth.uid()));

-- Question options policies
create policy "Read question options" on public.question_options for select using (true);
create policy "Admins manage question options" on public.question_options for all using (public.is_admin_or_instructor(auth.uid()));

-- Quiz attempts policies
create policy "Users read own quiz attempts" on public.quiz_attempts for select using (auth.uid() = user_id or public.is_admin_or_instructor(auth.uid()));
create policy "Users insert own quiz attempts" on public.quiz_attempts for insert with check (auth.uid() = user_id);
create policy "Admins manage quiz attempts" on public.quiz_attempts for all using (public.is_admin_or_instructor(auth.uid()));

-- Enrollments policies
create policy "Users read own enrollments" on public.enrollments for select using (auth.uid() = user_id or public.is_admin_or_instructor(auth.uid()));
create policy "Users enroll themselves" on public.enrollments for insert with check (auth.uid() = user_id);
create policy "Admins manage enrollments" on public.enrollments for all using (public.is_admin_or_instructor(auth.uid()));

-- Lesson progress policies
create policy "Users manage own progress" on public.lesson_progress for all using (auth.uid() = user_id or public.is_admin_or_instructor(auth.uid()));

-- Announcements policies
create policy "Read announcements" on public.announcements for select using (status = 'published' or public.is_admin_or_instructor(auth.uid()));
create policy "Admins manage announcements" on public.announcements for all using (public.is_admin_or_instructor(auth.uid()));

-- Certificates policies
create policy "Users read certificates" on public.certificates for select using (auth.uid() = user_id or public.is_admin_or_instructor(auth.uid()));
create policy "Admins manage certificates" on public.certificates for all using (public.is_admin_or_instructor(auth.uid()));

-- Storage Buckets Setup
insert into storage.buckets (id, name, public)
values 
  ('media', 'media', true),
  ('thumbnails', 'thumbnails', true),
  ('resources', 'resources', true)
on conflict (id) do update set public = true;

-- Storage policies
create policy "Public Access Storage" on storage.objects for select using (bucket_id in ('media', 'thumbnails', 'resources'));
create policy "Admin Insert Storage" on storage.objects for insert with check (bucket_id in ('media', 'thumbnails', 'resources') and public.is_admin_or_instructor(auth.uid()));
create policy "Admin Update Storage" on storage.objects for update using (bucket_id in ('media', 'thumbnails', 'resources') and public.is_admin_or_instructor(auth.uid()));
create policy "Admin Delete Storage" on storage.objects for delete using (bucket_id in ('media', 'thumbnails', 'resources') and public.is_admin_or_instructor(auth.uid()));
