/**
 * Easy Python Admin — Secure API Client
 * Manages Anti-CSRF token verification and handles API communications with Java Backend.
 */

const API = {
  csrfToken: null,
  currentUser: null,

  async init() {
    try {
      const res = await fetch('/api/auth/me');
      if (res.ok) {
        const data = await res.json();
        if (data.authenticated) {
          this.currentUser = data.user;
          this.csrfToken = data.csrfToken;
          return true;
        }
      }
    } catch (e) {
      console.warn('Session check error:', e);
    }
    this.currentUser = null;
    this.csrfToken = null;
    return false;
  },

  async login(email, password) {
    const res = await fetch('/api/auth/login', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ email, password }),
    });

    const data = await res.json();
    if (!res.ok) {
      throw new Error(data.error || 'Login failed');
    }

    this.currentUser = data.user;
    this.csrfToken = data.csrfToken;
    return data;
  },

  async logout() {
    try {
      await fetch('/api/auth/logout', {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          'X-CSRF-Token': this.csrfToken || '',
        },
      });
    } finally {
      this.currentUser = null;
      this.csrfToken = null;
    }
  },

  async request(endpoint, options = {}) {
    const method = options.method || 'GET';
    const headers = options.headers || {};

    if (!headers['Content-Type'] && options.body && typeof options.body === 'string') {
      headers['Content-Type'] = 'application/json';
    }

    // Attach Anti-CSRF Token on state-changing requests
    if (['POST', 'PUT', 'PATCH', 'DELETE'].includes(method.toUpperCase())) {
      headers['X-CSRF-Token'] = this.csrfToken || '';
    }

    const res = await fetch('/api/' + endpoint, {
      ...options,
      method,
      headers,
    });

    if (res.status === 401) {
      window.App?.showLoginOverlay();
      throw new Error('Session expired. Please log in again.');
    }

    if (res.status === 403) {
      throw new Error('Forbidden: CSRF validation failed or insufficient permissions.');
    }

    const text = await res.text();
    let data;
    try {
      data = text ? JSON.parse(text) : null;
    } catch {
      data = text;
    }

    if (!res.ok) {
      const err = (data && data.error) || 'Request failed with status ' + res.status;
      throw new Error(err);
    }

    return data;
  },

  // Resource Methods
  getStats() { return this.request('stats'); },
  
  getCourses() { return this.request('courses?order=sort_order.asc'); },
  createCourse(course) { return this.request('courses', { method: 'POST', body: JSON.stringify(course) }); },
  updateCourse(id, updates) { return this.request('courses?id=eq.' + id, { method: 'PATCH', body: JSON.stringify(updates) }); },
  deleteCourse(id) { return this.request('courses?id=eq.' + id, { method: 'DELETE' }); },

  getCategories() { return this.request('categories?order=sort_order.asc'); },
  createCategory(cat) { return this.request('categories', { method: 'POST', body: JSON.stringify(cat) }); },
  updateCategory(id, updates) { return this.request('categories?id=eq.' + id, { method: 'PATCH', body: JSON.stringify(updates) }); },
  deleteCategory(id) { return this.request('categories?id=eq.' + id, { method: 'DELETE' }); },

  getModules(courseId) {
    const q = courseId ? `modules?course_id=eq.${courseId}&order=order_index.asc` : 'modules?order=order_index.asc';
    return this.request(q);
  },
  createModule(mod) { return this.request('modules', { method: 'POST', body: JSON.stringify(mod) }); },
  updateModule(id, updates) { return this.request('modules?id=eq.' + id, { method: 'PATCH', body: JSON.stringify(updates) }); },
  deleteModule(id) { return this.request('modules?id=eq.' + id, { method: 'DELETE' }); },

  getLessons(moduleId) {
    const q = moduleId ? `lessons?module_id=eq.${moduleId}&order=order_index.asc` : 'lessons?order=order_index.asc';
    return this.request(q);
  },
  getLesson(id) { return this.request(`lessons?id=eq.${id}&select=*,lesson_blocks(*)`); },
  createLesson(lesson) { return this.request('lessons', { method: 'POST', body: JSON.stringify(lesson) }); },
  updateLesson(id, updates) { return this.request('lessons?id=eq.' + id, { method: 'PATCH', body: JSON.stringify(updates) }); },
  deleteLesson(id) { return this.request('lessons?id=eq.' + id, { method: 'DELETE' }); },

  getLessonBlocks(lessonId) { return this.request(`lesson_blocks?lesson_id=eq.${lessonId}&order=order_index.asc`); },
  saveLessonBlocks(lessonId, blocks) {
    // Delete existing blocks and insert new ordered blocks
    return this.request(`lesson_blocks?lesson_id=eq.${lessonId}`, { method: 'DELETE' })
      .then(() => {
        if (!blocks || blocks.length === 0) return [];
        const payload = blocks.map((b, idx) => ({
          lesson_id: lessonId,
          block_type: b.block_type,
          order_index: idx + 1,
          content: b.content,
        }));
        return this.request('lesson_blocks', { method: 'POST', body: JSON.stringify(payload) });
      });
  },

  getQuizzes() { return this.request('quizzes?order=order_index.asc'); },
  createQuiz(quiz) { return this.request('quizzes', { method: 'POST', body: JSON.stringify(quiz) }); },
  updateQuiz(id, updates) { return this.request('quizzes?id=eq.' + id, { method: 'PATCH', body: JSON.stringify(updates) }); },
  deleteQuiz(id) { return this.request('quizzes?id=eq.' + id, { method: 'DELETE' }); },

  getQuestions(quizId) {
    const q = quizId ? `questions?quiz_id=eq.${quizId}&order=order_index.asc&select=*,question_options(*)` : 'questions?order=order_index.asc&select=*,question_options(*)';
    return this.request(q);
  },
  createQuestion(question) { return this.request('questions', { method: 'POST', body: JSON.stringify(question) }); },
  deleteQuestion(id) { return this.request('questions?id=eq.' + id, { method: 'DELETE' }); },

  getStudents() { return this.request('students?order=created_at.desc'); },
  getEnrollments() { return this.request('enrollments?order=enrolled_at.desc'); },
  getProgress() { return this.request('lesson_progress?order=last_accessed_at.desc&limit=100'); },
  getCertificates() { return this.request('certificates?order=issued_at.desc'); },
  issueCertificate(cert) { return this.request('certificates', { method: 'POST', body: JSON.stringify(cert) }); },

  getAnnouncements() { return this.request('announcements?order=created_at.desc'); },
  createAnnouncement(ann) { return this.request('announcements', { method: 'POST', body: JSON.stringify(ann) }); },
  deleteAnnouncement(id) { return this.request('announcements?id=eq.' + id, { method: 'DELETE' }); },
};

window.API = API;
