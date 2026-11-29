/**
 * Easy Python Admin — Main Application Controller
 */

const App = {
  currentView: 'dashboard',
  cache: {},

  async init() {
    this.setupTheme();
    const authenticated = await API.init();

    if (!authenticated) {
      this.showLoginOverlay();
    } else {
      this.hideLoginOverlay();
      this.renderUser();
      this.navigateTo('dashboard');
    }

    this.setupEventListeners();
  },

  setupTheme() {
    const saved = localStorage.getItem('ep_theme') || 'dark';
    document.documentElement.setAttribute('data-theme', saved);
    this.updateThemeButton();
  },

  toggleTheme() {
    const current = document.documentElement.getAttribute('data-theme') || 'dark';
    const next = current === 'dark' ? 'light' : 'dark';
    document.documentElement.setAttribute('data-theme', next);
    localStorage.setItem('ep_theme', next);
    this.updateThemeButton();
  },

  updateThemeButton() {
    const current = document.documentElement.getAttribute('data-theme') || 'dark';
    const btn = document.getElementById('theme-toggle-btn');
    if (btn) {
      btn.innerHTML = current === 'dark' ? '☀️ Light' : '🌙 Dark';
    }
  },

  setupEventListeners() {
    // Sidebar navigation
    document.querySelectorAll('[data-view]').forEach(el => {
      el.addEventListener('click', (e) => {
        e.preventDefault();
        const view = el.getAttribute('data-view');
        this.navigateTo(view);
      });
    });

    // Sidebar collapse toggle
    const toggleSidebar = document.getElementById('toggle-sidebar');
    if (toggleSidebar) {
      toggleSidebar.addEventListener('click', () => {
        document.querySelector('.sidebar').classList.toggle('collapsed');
      });
    }

    // Login form
    const loginForm = document.getElementById('login-form');
    if (loginForm) {
      loginForm.addEventListener('submit', async (e) => {
        e.preventDefault();
        const email = document.getElementById('login-email').value;
        const password = document.getElementById('login-password').value;
        const btn = document.getElementById('login-submit-btn');

        btn.disabled = true;
        btn.textContent = 'Verifying...';

        try {
          await API.login(email, password);
          this.toast('Authentication successful. Welcome to Easy Python Admin.', 'success');
          this.hideLoginOverlay();
          this.renderUser();
          this.navigateTo('dashboard');
        } catch (err) {
          this.toast(err.message, 'error');
        } finally {
          btn.disabled = false;
          btn.textContent = 'Sign In';
        }
      });
    }
  },

  showLoginOverlay() {
    document.getElementById('login-modal').style.display = 'flex';
  },

  hideLoginOverlay() {
    document.getElementById('login-modal').style.display = 'none';
  },

  renderUser() {
    const u = API.currentUser;
    if (!u) return;
    const nameEl = document.getElementById('user-email-display');
    const roleEl = document.getElementById('user-role-display');
    const avatarEl = document.getElementById('user-avatar-display');

    if (nameEl) nameEl.textContent = u.email;
    if (roleEl) roleEl.textContent = u.role.toUpperCase();
    if (avatarEl) avatarEl.textContent = (u.email[0] || 'A').toUpperCase();
  },

  async logout() {
    await API.logout();
    this.toast('Logged out successfully.', 'info');
    this.showLoginOverlay();
  },

  navigateTo(view) {
    this.currentView = view;
    document.querySelectorAll('.nav-item').forEach(el => {
      el.classList.toggle('active', el.getAttribute('data-view') === view);
    });

    // Update page title
    const titles = {
      dashboard: 'Dashboard & Analytics',
      courses: 'Course Management',
      categories: 'Curriculum Categories',
      modules: 'Modules & Chapters',
      lessons: 'Lesson Management',
      resources: 'Lesson Resources',
      quizzes: 'Quiz Management',
      questions: 'Question Bank',
      students: 'Student Directory',
      enrollments: 'Course Enrollments',
      progress: 'Learning Progress',
      certificates: 'Issued Certificates',
      announcements: 'Announcements',
      media: 'Media Library',
      settings: 'System Settings',
    };
    document.getElementById('page-heading').textContent = titles[view] || 'Admin Portal';

    // Hide all view sections
    document.querySelectorAll('.view-section').forEach(sec => sec.style.display = 'none');

    // Show target section
    const target = document.getElementById(`view-${view}`);
    if (target) {
      target.style.display = 'block';
    }

    // Trigger load
    switch (view) {
      case 'dashboard': this.loadDashboard(); break;
      case 'courses': this.loadCourses(); break;
      case 'categories': this.loadCategories(); break;
      case 'modules': this.loadModules(); break;
      case 'lessons': this.loadLessons(); break;
      case 'resources': this.loadResources(); break;
      case 'quizzes': this.loadQuizzes(); break;
      case 'questions': this.loadQuestions(); break;
      case 'students': this.loadStudents(); break;
      case 'enrollments': this.loadEnrollments(); break;
      case 'progress': this.loadProgress(); break;
      case 'certificates': this.loadCertificates(); break;
      case 'announcements': this.loadAnnouncements(); break;
      case 'media': this.loadMedia(); break;
    }
  },

  // 1. Dashboard
  async loadDashboard() {
    try {
      const stats = await API.getStats();
      document.getElementById('kpi-students').textContent = stats.totalStudents ?? 0;
      document.getElementById('kpi-courses').textContent = stats.totalCourses ?? 0;
      document.getElementById('kpi-lessons').textContent = stats.totalLessons ?? 0;
      document.getElementById('kpi-quizzes').textContent = stats.totalQuizzes ?? 0;
      document.getElementById('kpi-completion-rate').textContent = (stats.completionRate ?? 0) + '%';
      document.getElementById('kpi-published').textContent = stats.publishedCourses ?? 0;
      document.getElementById('kpi-draft').textContent = stats.draftCourses ?? 0;
    } catch (err) {
      console.warn('Dashboard stats error:', err);
    }
  },

  // 2. Courses
  async loadCourses() {
    const list = document.getElementById('courses-list');
    list.innerHTML = '<div style="padding: 2rem; text-align: center;">Loading courses...</div>';
    try {
      const courses = await API.getCourses();
      this.cache.courses = courses;

      if (!courses || courses.length === 0) {
        list.innerHTML = '<div class="card" style="text-align: center; padding: 3rem; color: var(--text-muted);">No courses created yet. Click "New Course" to publish your first learning track.</div>';
        return;
      }

      list.innerHTML = `
        <div class="cards-grid">
          ${courses.map(c => `
            <div class="card" style="display: flex; flex-direction: column; justify-content: space-between;">
              <div>
                <div style="display: flex; justify-content: space-between; align-items: center; margin-bottom: 0.75rem;">
                  <span class="badge ${c.status === 'published' ? 'badge-published' : 'badge-draft'}">${c.status.toUpperCase()}</span>
                  <span style="font-size: 0.75rem; color: var(--text-muted); font-family: var(--font-mono);">#${c.sort_order}</span>
                </div>
                <h3 style="font-size: 1.05rem; font-weight: 700; margin-bottom: 0.35rem;">${this.escape(c.title)}</h3>
                <p style="font-size: 0.78rem; color: var(--text-muted); line-height: 1.4; margin-bottom: 1rem; display: -webkit-box; -webkit-line-clamp: 2; -webkit-box-orient: vertical; overflow: hidden;">
                  ${this.escape(c.description || 'No description.')}
                </p>
              </div>
              <div style="display: flex; align-items: center; justify-content: space-between; padding-top: 0.75rem; border-top: 1px solid var(--border-color);">
                <button class="btn btn-secondary" style="font-size: 0.75rem; padding: 4px 10px;" onclick="App.toggleCourseStatus('${c.id}', '${c.status}')">
                  ${c.status === 'published' ? 'Unpublish' : 'Publish to App'}
                </button>
                <div style="display: flex; gap: 0.35rem;">
                  <button class="btn btn-secondary" style="padding: 4px 8px;" onclick="App.editCourse('${c.id}')">Edit</button>
                  <button class="btn btn-danger" style="padding: 4px 8px;" onclick="App.deleteCourse('${c.id}', '${this.escape(c.title)}')">Delete</button>
                </div>
              </div>
            </div>
          `).join('')}
        </div>
      `;
    } catch (err) {
      list.innerHTML = `<div style="color: var(--danger);">${err.message}</div>`;
    }
  },

  async toggleCourseStatus(id, currentStatus) {
    const nextStatus = currentStatus === 'published' ? 'draft' : 'published';
    try {
      await API.updateCourse(id, { status: nextStatus });
      this.toast(`Course ${nextStatus === 'published' ? 'published live to Android app' : 'set to draft'}`, 'success');
      this.loadCourses();
    } catch (err) {
      this.toast(err.message, 'error');
    }
  },

  openNewCourseModal() {
    document.getElementById('modal-title').textContent = 'Create New Course';
    document.getElementById('modal-content').innerHTML = `
      <form onsubmit="App.saveCourse(event)">
        <div class="form-group">
          <label>Course Title *</label>
          <input type="text" id="course-title" required placeholder="e.g. Python Mastery Roadmap" class="form-control">
        </div>
        <div class="form-group">
          <label>Unique Slug *</label>
          <input type="text" id="course-slug" required placeholder="python-mastery-roadmap" class="form-control" style="font-family: var(--font-mono);">
        </div>
        <div class="form-group">
          <label>Description</label>
          <textarea id="course-desc" rows="3" class="form-control" placeholder="Course summary for learners..."></textarea>
        </div>
        <div style="display: grid; grid-template-columns: 1fr 1fr; gap: 1rem;">
          <div class="form-group">
            <label>Difficulty</label>
            <select id="course-diff" class="form-control">
              <option value="beginner">Beginner</option>
              <option value="intermediate">Intermediate</option>
              <option value="advanced">Advanced</option>
            </select>
          </div>
          <div class="form-group">
            <label>Status</label>
            <select id="course-status" class="form-control">
              <option value="draft">Draft</option>
              <option value="published">Published</option>
            </select>
          </div>
        </div>
        <div class="modal-footer" style="padding: 1rem 0 0; margin-top: 1rem;">
          <button type="button" class="btn btn-secondary" onclick="App.closeModal()">Cancel</button>
          <button type="submit" class="btn btn-primary">Create Course</button>
        </div>
      </form>
    `;
    this.openModal();
  },

  async saveCourse(e, id = null) {
    e.preventDefault();
    const payload = {
      title: document.getElementById('course-title').value.trim(),
      slug: document.getElementById('course-slug').value.trim(),
      description: document.getElementById('course-desc').value.trim(),
      difficulty_level: document.getElementById('course-diff').value,
      status: document.getElementById('course-status').value,
      sort_order: 1,
    };

    try {
      if (id) {
        await API.updateCourse(id, payload);
        this.toast('Course updated successfully.', 'success');
      } else {
        await API.createCourse(payload);
        this.toast('Course created successfully.', 'success');
      }
      this.closeModal();
      this.loadCourses();
    } catch (err) {
      this.toast(err.message, 'error');
    }
  },

  async deleteCourse(id, title) {
    if (!confirm(`Are you sure you want to delete course "${title}"?`)) return;
    try {
      await API.deleteCourse(id);
      this.toast('Course deleted.', 'success');
      this.loadCourses();
    } catch (err) {
      this.toast(err.message, 'error');
    }
  },

  // 3. Modules
  async loadModules() {
    const list = document.getElementById('modules-list');
    list.innerHTML = '<div style="padding: 2rem; text-align: center;">Loading modules...</div>';
    try {
      const modules = await API.getModules();
      if (!modules || modules.length === 0) {
        list.innerHTML = '<div class="card" style="text-align: center; padding: 3rem; color: var(--text-muted);">No modules found. Create a module to structure lessons.</div>';
        return;
      }
      list.innerHTML = `
        <div style="display: flex; flex-direction: column; gap: 0.75rem;">
          ${modules.map(m => `
            <div class="card" style="display: flex; align-items: center; justify-content: space-between; padding: 1rem 1.25rem;">
              <div style="display: flex; align-items: center; gap: 1rem;">
                <span style="font-family: var(--font-mono); font-weight: 700; color: var(--primary); background: var(--primary-light); padding: 4px 8px; border-radius: 8px;">#${m.order_index}</span>
                <div>
                  <h4 style="font-size: 0.95rem; font-weight: 700;">${this.escape(m.title)}</h4>
                  <p style="font-size: 0.75rem; color: var(--text-muted);">${this.escape(m.subtitle || '')}</p>
                </div>
              </div>
              <div style="display: flex; align-items: center; gap: 0.5rem;">
                <span class="badge ${m.status === 'published' ? 'badge-published' : 'badge-draft'}">${m.status.toUpperCase()}</span>
                <button class="btn btn-danger" style="padding: 4px 8px;" onclick="App.deleteModule('${m.id}')">Delete</button>
              </div>
            </div>
          `).join('')}
        </div>
      `;
    } catch (err) {
      list.innerHTML = `<div style="color: var(--danger);">${err.message}</div>`;
    }
  },

  openNewModuleModal() {
    document.getElementById('modal-title').textContent = 'Create Curriculum Module';
    const courses = this.cache.courses || [];
    document.getElementById('modal-content').innerHTML = `
      <form onsubmit="App.saveModule(event)">
        <div class="form-group">
          <label>Assign to Course *</label>
          <select id="module-course" class="form-control" required>
            ${courses.map(c => `<option value="${c.id}">${this.escape(c.title)}</option>`).join('')}
          </select>
        </div>
        <div class="form-group">
          <label>Module Title *</label>
          <input type="text" id="module-title" required placeholder="e.g. Stage 1: Foundations" class="form-control">
        </div>
        <div class="form-group">
          <label>Subtitle</label>
          <input type="text" id="module-subtitle" placeholder="Setup, variables, basic input/output" class="form-control">
        </div>
        <div class="modal-footer" style="padding: 1rem 0 0; margin-top: 1rem;">
          <button type="button" class="btn btn-secondary" onclick="App.closeModal()">Cancel</button>
          <button type="submit" class="btn btn-primary">Create Module</button>
        </div>
      </form>
    `;
    this.openModal();
  },

  async saveModule(e) {
    e.preventDefault();
    const payload = {
      course_id: document.getElementById('module-course').value,
      title: document.getElementById('module-title').value.trim(),
      subtitle: document.getElementById('module-subtitle').value.trim(),
      order_index: 1,
      status: 'published'
    };
    try {
      await API.createModule(payload);
      this.toast('Module created successfully.', 'success');
      this.closeModal();
      this.loadModules();
    } catch (err) {
      this.toast(err.message, 'error');
    }
  },

  async deleteModule(id) {
    if (!confirm('Are you sure you want to delete this module and its lessons?')) return;
    try {
      await API.deleteModule(id);
      this.toast('Module deleted.', 'success');
      this.loadModules();
    } catch (err) {
      this.toast(err.message, 'error');
    }
  },

  // 4. Lessons
  async loadLessons() {
    const list = document.getElementById('lessons-list');
    list.innerHTML = '<div style="padding: 2rem; text-align: center;">Loading lessons...</div>';
    try {
      const lessons = await API.getLessons();
      if (!lessons || lessons.length === 0) {
        list.innerHTML = '<div class="card" style="text-align: center; padding: 3rem; color: var(--text-muted);">No lessons created yet. Click "New Lesson" to create your first interactive lesson.</div>';
        return;
      }
      list.innerHTML = `
        <div style="display: flex; flex-direction: column; gap: 0.75rem;">
          ${lessons.map(l => `
            <div class="card" style="display: flex; align-items: center; justify-content: space-between; padding: 1.25rem;">
              <div style="display: flex; align-items: center; gap: 1rem;">
                <span style="font-family: var(--font-mono); font-weight: 700; color: var(--primary); background: var(--primary-light); padding: 4px 8px; border-radius: 8px;">#${l.order_index}</span>
                <div>
                  <div style="display: flex; align-items: center; gap: 0.5rem; margin-bottom: 0.25rem;">
                    <span class="badge ${l.status === 'published' ? 'badge-published' : 'badge-draft'}">${l.status.toUpperCase()}</span>
                    ${l.is_free_preview ? '<span class="badge" style="background: rgba(59, 130, 246, 0.15); color: #3B82F6;">FREE PREVIEW</span>' : ''}
                    <span style="font-size: 0.75rem; color: var(--text-muted);">${l.minutes || 10} min</span>
                  </div>
                  <h4 style="font-size: 1rem; font-weight: 700;">${this.escape(l.title)}</h4>
                  <p style="font-size: 0.75rem; color: var(--text-muted);">${this.escape(l.subtitle || '')}</p>
                </div>
              </div>
              <div style="display: flex; align-items: center; gap: 0.5rem;">
                <button class="btn btn-primary" style="padding: 4px 10px; font-size: 0.75rem;" onclick="App.openLessonEditor('${l.id}')">Open Editor</button>
                <button class="btn btn-danger" style="padding: 4px 8px;" onclick="App.deleteLesson('${l.id}')">Delete</button>
              </div>
            </div>
          `).join('')}
        </div>
      `;
    } catch (err) {
      list.innerHTML = `<div style="color: var(--danger);">${err.message}</div>`;
    }
  },

  async openLessonEditor(lessonId = null) {
    document.getElementById('modal-title').textContent = lessonId ? 'Lesson Content Editor Studio' : 'Create New Lesson';
    
    // Fetch modules for assignment
    const modules = await API.getModules();
    
    document.getElementById('modal-content').innerHTML = `
      <div style="max-height: 75vh; overflow-y: auto; padding-right: 0.5rem;">
        <div style="display: grid; grid-template-columns: 1fr 1fr; gap: 0.75rem; margin-bottom: 0.75rem;">
          <div class="form-group">
            <label>Parent Module *</label>
            <select id="edit-lesson-module" class="form-control" required>
              ${modules.map(m => `<option value="${m.id}">${this.escape(m.title)}</option>`).join('')}
            </select>
          </div>
          <div class="form-group">
            <label>Lesson Title *</label>
            <input type="text" id="edit-lesson-title" required placeholder="e.g. Variables and Data Types" class="form-control">
          </div>
        </div>

        <div style="display: grid; grid-template-columns: 1fr 120px 140px; gap: 0.75rem; margin-bottom: 0.75rem;">
          <div class="form-group">
            <label>Subtitle</label>
            <input type="text" id="edit-lesson-subtitle" placeholder="Storing values, types, input/output" class="form-control">
          </div>
          <div class="form-group">
            <label>Minutes</label>
            <input type="number" id="edit-lesson-minutes" value="10" class="form-control">
          </div>
          <div class="form-group">
            <label>Status</label>
            <select id="edit-lesson-status" class="form-control">
              <option value="draft">Draft</option>
              <option value="published">Published</option>
            </select>
          </div>
        </div>

        <div class="form-group" style="margin-bottom: 0.75rem;">
          <label>Overview & Learning Objective</label>
          <textarea id="edit-lesson-overview" rows="2" class="form-control" placeholder="What the learner will achieve..."></textarea>
        </div>

        <div class="form-group" style="margin-bottom: 1.25rem;">
          <label style="display: flex; align-items: center; gap: 0.45rem; cursor: pointer;">
            <input type="checkbox" id="edit-lesson-preview">
            <span>Mark as Free Preview in Android App</span>
          </label>
        </div>

        <div style="margin-bottom: 1rem;">
          <div style="display: flex; justify-content: space-between; align-items: center; margin-bottom: 0.75rem;">
            <h4 style="font-size: 0.85rem; font-weight: 700; text-transform: uppercase; color: var(--text-muted);">Ordered Content Blocks</h4>
          </div>
          <div id="lesson-editor-blocks"></div>
        </div>

        <div style="display: flex; gap: 0.5rem; flex-wrap: wrap; background: var(--bg-color); padding: 0.75rem; border-radius: 12px; border: 1px dashed var(--border-color); margin-bottom: 1rem;">
          <span style="font-size: 0.75rem; font-weight: 600; color: var(--text-muted); margin-right: 0.5rem; align-self: center;">+ Add Block:</span>
          <button type="button" class="btn btn-secondary" style="font-size: 0.75rem; padding: 4px 8px;" onclick="LessonEditor.addBlock('rich_text')">📝 Rich Text</button>
          <button type="button" class="btn btn-secondary" style="font-size: 0.75rem; padding: 4px 8px;" onclick="LessonEditor.addBlock('code')">🐍 Python Code</button>
          <button type="button" class="btn btn-secondary" style="font-size: 0.75rem; padding: 4px 8px;" onclick="LessonEditor.addBlock('callout')">💡 Pro Tip</button>
          <button type="button" class="btn btn-secondary" style="font-size: 0.75rem; padding: 4px 8px;" onclick="LessonEditor.addBlock('image')">🖼️ Image</button>
          <button type="button" class="btn btn-secondary" style="font-size: 0.75rem; padding: 4px 8px;" onclick="LessonEditor.addBlock('video')">▶️ Video</button>
          <button type="button" class="btn btn-secondary" style="font-size: 0.75rem; padding: 4px 8px;" onclick="LessonEditor.addBlock('pdf')">📄 PDF Resource</button>
        </div>

        <div class="modal-footer" style="padding: 1rem 0 0;">
          <button type="button" class="btn btn-secondary" onclick="App.closeModal()">Cancel</button>
          <button type="button" class="btn btn-secondary" onclick="LessonEditor.save(false)">Save Draft</button>
          <button type="button" class="btn btn-primary" onclick="LessonEditor.save(true)">🚀 Publish to Android App</button>
        </div>
      </div>
    `;

    this.openModal();
    LessonEditor.init(lessonId);
  },

  async deleteLesson(id) {
    if (!confirm('Are you sure you want to delete this lesson and its content blocks?')) return;
    try {
      await API.deleteLesson(id);
      this.toast('Lesson deleted.', 'success');
      this.loadLessons();
    } catch (err) {
      this.toast(err.message, 'error');
    }
  },

  // 5. Quizzes
  async loadQuizzes() {
    const list = document.getElementById('quizzes-list');
    list.innerHTML = '<div style="padding: 2rem; text-align: center;">Loading quizzes...</div>';
    try {
      const quizzes = await API.getQuizzes();
      if (!quizzes || quizzes.length === 0) {
        list.innerHTML = '<div class="card" style="text-align: center; padding: 3rem; color: var(--text-muted);">No quizzes found. Create a quiz to test learners.</div>';
        return;
      }
      list.innerHTML = `
        <div class="cards-grid">
          ${quizzes.map(q => `
            <div class="card">
              <div style="display: flex; justify-content: space-between; align-items: center; margin-bottom: 0.5rem;">
                <span class="badge ${q.status === 'published' ? 'badge-published' : 'badge-draft'}">${q.status.toUpperCase()}</span>
                <span style="font-size: 0.75rem; color: var(--text-muted);">Passing: ${q.pass_percentage}%</span>
              </div>
              <h4 style="font-size: 1rem; font-weight: 700; margin-bottom: 0.5rem;">${this.escape(q.title)}</h4>
              <p style="font-size: 0.78rem; color: var(--text-muted); margin-bottom: 1rem;">${this.escape(q.description || 'No description.')}</p>
              <div style="display: flex; justify-content: space-between; align-items: center; padding-top: 0.5rem; border-top: 1px solid var(--border-color);">
                <button class="btn btn-secondary" style="padding: 4px 8px; font-size: 0.75rem;" onclick="App.navigateTo('questions')">Manage Questions</button>
                <button class="btn btn-danger" style="padding: 4px 8px;" onclick="App.deleteQuiz('${q.id}')">Delete</button>
              </div>
            </div>
          `).join('')}
        </div>
      `;
    } catch (err) {
      list.innerHTML = `<div style="color: var(--danger);">${err.message}</div>`;
    }
  },

  openNewQuizModal() {
    document.getElementById('modal-title').textContent = 'Create Quiz';
    document.getElementById('modal-content').innerHTML = `
      <form onsubmit="App.saveQuiz(event)">
        <div class="form-group">
          <label>Quiz Title *</label>
          <input type="text" id="quiz-title" required placeholder="e.g. Stage 1 Knowledge Check" class="form-control">
        </div>
        <div class="form-group">
          <label>Description</label>
          <textarea id="quiz-desc" rows="2" class="form-control" placeholder="Quiz instructions..."></textarea>
        </div>
        <div style="display: grid; grid-template-columns: 1fr 1fr; gap: 1rem;">
          <div class="form-group">
            <label>Pass Percentage (%)</label>
            <input type="number" id="quiz-pass" value="70" min="1" max="100" class="form-control">
          </div>
          <div class="form-group">
            <label>Status</label>
            <select id="quiz-status" class="form-control">
              <option value="published">Published</option>
              <option value="draft">Draft</option>
            </select>
          </div>
        </div>
        <div class="modal-footer" style="padding: 1rem 0 0; margin-top: 1rem;">
          <button type="button" class="btn btn-secondary" onclick="App.closeModal()">Cancel</button>
          <button type="submit" class="btn btn-primary">Create Quiz</button>
        </div>
      </form>
    `;
    this.openModal();
  },

  async saveQuiz(e) {
    e.preventDefault();
    const payload = {
      title: document.getElementById('quiz-title').value.trim(),
      description: document.getElementById('quiz-desc').value.trim(),
      pass_percentage: parseInt(document.getElementById('quiz-pass').value) || 70,
      status: document.getElementById('quiz-status').value,
    };
    try {
      await API.createQuiz(payload);
      this.toast('Quiz created successfully.', 'success');
      this.closeModal();
      this.loadQuizzes();
    } catch (err) {
      this.toast(err.message, 'error');
    }
  },

  async deleteQuiz(id) {
    if (!confirm('Are you sure you want to delete this quiz?')) return;
    try {
      await API.deleteQuiz(id);
      this.toast('Quiz deleted.', 'success');
      this.loadQuizzes();
    } catch (err) {
      this.toast(err.message, 'error');
    }
  },

  // 6. Students
  async loadStudents() {
    const list = document.getElementById('students-list');
    list.innerHTML = '<div style="padding: 2rem; text-align: center;">Loading students...</div>';
    try {
      const students = await API.getStudents();
      if (!students || students.length === 0) {
        list.innerHTML = '<div class="card" style="text-align: center; padding: 3rem; color: var(--text-muted);">No students registered yet. Users will appear here when they register in the Android application.</div>';
        return;
      }
      list.innerHTML = `
        <div class="table-responsive">
          <table class="data-table">
            <thead>
              <tr>
                <th>Student</th>
                <th>Email</th>
                <th>Registered Date</th>
              </tr>
            </thead>
            <tbody>
              ${students.map(s => `
                <tr>
                  <td><strong>${this.escape(s.full_name || 'Student')}</strong></td>
                  <td>${this.escape(s.email)}</td>
                  <td>${new Date(s.created_at).toLocaleDateString()}</td>
                </tr>
              `).join('')}
            </tbody>
          </table>
        </div>
      `;
    } catch (err) {
      list.innerHTML = `<div style="color: var(--danger);">${err.message}</div>`;
    }
  },

  // Modal Helpers
  openModal() {
    document.getElementById('app-modal').style.display = 'flex';
  },

  closeModal() {
    document.getElementById('app-modal').style.display = 'none';
  },

  toast(msg, type = 'info') {
    const container = document.getElementById('toast-container');
    if (!container) return;
    const t = document.createElement('div');
    t.className = `toast toast-${type}`;
    t.innerHTML = `<span>${type === 'success' ? '✓' : type === 'error' ? '✕' : 'ℹ'}</span> <span>${this.escape(msg)}</span>`;
    container.appendChild(t);
    setTimeout(() => t.remove(), 4000);
  },

  escape(s) {
    if (!s) return '';
    const div = document.createElement('div');
    div.innerText = s;
    return div.innerHTML;
  }
};

window.App = App;
document.addEventListener('DOMContentLoaded', () => App.init());
