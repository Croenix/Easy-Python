-- Seed Initial Easy Python Data from python-v1.json

-- 1. Categories
insert into public.categories (id, name, slug, description, icon, sort_order) values
('a1111111-1111-1111-1111-111111111111', 'Python Basics', 'python-basics', 'Foundational Python programming for beginners', 'code', 1),
('a2222222-2222-2222-2222-222222222222', 'Data Structures', 'data-structures', 'Lists, tuples, sets, dictionaries and algorithmic patterns', 'database', 2),
('a3333333-3333-3333-3333-333333333333', 'Advanced Python', 'advanced-python', 'Object-oriented programming, decorators, and concurrency', 'zap', 3)
on conflict (slug) do nothing;

-- 2. Main Course
insert into public.courses (id, title, slug, description, category_id, difficulty_level, status, sort_order, estimated_hours) values
('c1111111-1111-1111-1111-111111111111', 'Python Mastery Roadmap', 'python-mastery-roadmap', 'Complete zero to hero Python programming course designed for mobile and web learners with interactive code execution, guided examples, and practical projects.', 'a1111111-1111-1111-1111-111111111111', 'beginner', 'published', 1, 40)
on conflict (slug) do nothing;

-- 3. Modules (Stages)
insert into public.modules (id, course_id, title, subtitle, order_index, status) values
('m1111111-1111-1111-1111-111111111111', 'c1111111-1111-1111-1111-111111111111', 'Stage 1: Foundations', 'Setup, syntax, data types, logic, loops & functions', 1, 'published')
on conflict (id) do nothing;

insert into public.modules (id, course_id, title, subtitle, order_index, status) values
('m2222222-2222-2222-2222-222222222222', 'c1111111-1111-1111-1111-111111111111', 'Stage 2: Intermediate', 'Files, exceptions, OOP, comprehensions & standard libraries', 2, 'published')
on conflict (id) do nothing;

insert into public.modules (id, course_id, title, subtitle, order_index, status) values
('m3333333-3333-3333-3333-333333333333', 'c1111111-1111-1111-1111-111111111111', 'Stage 3: Advanced', 'Decorators, context managers, testing, databases, APIs & concurrency', 3, 'published')
on conflict (id) do nothing;

insert into public.modules (id, course_id, title, subtitle, order_index, status) values
('m4444444-4444-4444-4444-444444444444', 'c1111111-1111-1111-1111-111111111111', 'Stage 4: Mastery', 'Choose your specialized track & complete a real-world capstone project', 4, 'published')
on conflict (id) do nothing;


-- 5. Announcements
insert into public.announcements (title, content, course_id, status) values
('Welcome to Easy Python!', 'Welcome all aspiring developers to Easy Python. Start with Stage 1 Foundations and practice running your code daily!', 'c1111111-1111-1111-1111-111111111111', 'published'),
('New Interactive Lessons Published', 'We have added interactive Python code execution challenges to Stage 1. Test your skills in the IDE tab!', 'c1111111-1111-1111-1111-111111111111', 'published');
