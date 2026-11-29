/**
 * Easy Python Admin — Multi-Block Lesson Editor Studio
 */

const LessonEditor = {
  currentLessonId: null,
  blocks: [],

  init(lessonId = null) {
    this.currentLessonId = lessonId;
    this.blocks = [];

    const container = document.getElementById('lesson-editor-blocks');
    if (!container) return;

    if (lessonId) {
      this.loadLesson(lessonId);
    } else {
      // Default template blocks for new lesson
      this.blocks = [
        {
          block_type: 'rich_text',
          content: { heading: 'Overview', body: 'Explain the core Python concept clearly for beginners.' }
        },
        {
          block_type: 'code',
          content: {
            language: 'python',
            title: 'Example',
            code: '# Python Code Example\nname = "Easy Python"\nprint(f"Welcome to {name}!")',
            explanation: 'This code prints a personalized message.',
            expected_output: 'Welcome to Easy Python!'
          }
        }
      ];
      this.render();
    }
  },

  async loadLesson(id) {
    try {
      const data = await API.getLesson(id);
      const lesson = Array.isArray(data) ? data[0] : data;
      if (lesson) {
        document.getElementById('edit-lesson-title').value = lesson.title || '';
        document.getElementById('edit-lesson-subtitle').value = lesson.subtitle || '';
        document.getElementById('edit-lesson-minutes').value = lesson.minutes || 10;
        document.getElementById('edit-lesson-overview').value = lesson.overview || '';
        document.getElementById('edit-lesson-status').value = lesson.status || 'draft';
        document.getElementById('edit-lesson-preview').checked = !!lesson.is_free_preview;

        const blocks = await API.getLessonBlocks(id);
        this.blocks = Array.isArray(blocks) ? blocks : [];
        this.render();
      }
    } catch (err) {
      App.toast(err.message, 'error');
    }
  },

  addBlock(type) {
    let initialContent = {};
    if (type === 'rich_text') {
      initialContent = { heading: '', body: '' };
    } else if (type === 'code') {
      initialContent = {
        language: 'python',
        title: 'Python Example',
        code: '# Write Python code here\n',
        explanation: '',
        expected_output: ''
      };
    } else if (type === 'callout') {
      initialContent = { type: 'tip', title: 'Pro Tip', message: '' };
    } else if (type === 'image') {
      initialContent = { url: '', caption: '', alt: '' };
    } else if (type === 'video') {
      initialContent = { url: '', title: '', duration: '' };
    } else if (type === 'pdf') {
      initialContent = { url: '', title: 'Lesson Resource PDF', size: '' };
    }

    this.blocks.push({
      block_type: type,
      content: initialContent
    });
    this.render();
  },

  removeBlock(index) {
    this.blocks.splice(index, 1);
    this.render();
  },

  moveBlock(index, direction) {
    const target = direction === 'up' ? index - 1 : index + 1;
    if (target < 0 || target >= this.blocks.length) return;
    const temp = this.blocks[index];
    this.blocks[index] = this.blocks[target];
    this.blocks[target] = temp;
    this.render();
  },

  updateContent(index, key, value) {
    if (!this.blocks[index].content) this.blocks[index].content = {};
    this.blocks[index].content[key] = value;
  },

  render() {
    const container = document.getElementById('lesson-editor-blocks');
    if (!container) return;

    if (this.blocks.length === 0) {
      container.innerHTML = `
        <div style="text-align: center; padding: 2rem; border: 1px dashed var(--border-color); border-radius: 14px; color: var(--text-muted);">
          No content blocks yet. Click below to add your first Python code or rich text block.
        </div>
      `;
      return;
    }

    container.innerHTML = this.blocks.map((block, idx) => {
      const type = block.block_type;
      const c = block.content || {};

      let bodyHtml = '';
      if (type === 'rich_text') {
        bodyHtml = `
          <input type="text" placeholder="Section Heading (optional)" value="${this.escape(c.heading || '')}" 
            oninput="LessonEditor.updateContent(${idx}, 'heading', this.value)" class="form-control" style="margin-bottom: 0.5rem; font-weight: 700;">
          <textarea rows="4" placeholder="Detailed explanation, markdown concepts..." 
            oninput="LessonEditor.updateContent(${idx}, 'body', this.value)" class="form-control">${this.escape(c.body || '')}</textarea>
        `;
      } else if (type === 'code') {
        bodyHtml = `
          <div style="margin-bottom: 0.5rem;">
            <input type="text" placeholder="Example Title" value="${this.escape(c.title || '')}" 
              oninput="LessonEditor.updateContent(${idx}, 'title', this.value)" class="form-control" style="font-size: 0.8rem; margin-bottom: 0.5rem;">
            <div class="code-studio">
              <div class="code-header">
                <span style="color: #10B981; font-weight: bold;">Python 3.x</span>
                <button type="button" class="btn btn-secondary" style="padding: 2px 8px; font-size: 0.7rem;" onclick="navigator.clipboard.writeText(this.closest('.code-studio').querySelector('textarea').value); App.toast('Code copied', 'success');">Copy</button>
              </div>
              <textarea class="code-editor-area" rows="5" placeholder="# Write Python code here"
                oninput="LessonEditor.updateContent(${idx}, 'code', this.value)">${this.escape(c.code || '')}</textarea>
            </div>
          </div>
          <div style="display: grid; grid-template-columns: 1fr 1fr; gap: 0.5rem;">
            <textarea rows="2" placeholder="Explanation of code..." class="form-control" style="font-size: 0.78rem;"
              oninput="LessonEditor.updateContent(${idx}, 'explanation', this.value)">${this.escape(c.explanation || '')}</textarea>
            <textarea rows="2" placeholder="Expected output..." class="form-control" style="font-size: 0.78rem; font-family: var(--font-mono);"
              oninput="LessonEditor.updateContent(${idx}, 'expected_output', this.value)">${this.escape(c.expected_output || '')}</textarea>
          </div>
        `;
      } else if (type === 'callout') {
        bodyHtml = `
          <div style="display: grid; grid-template-columns: 120px 1fr; gap: 0.5rem; margin-bottom: 0.5rem;">
            <select class="form-control" onchange="LessonEditor.updateContent(${idx}, 'type', this.value)">
              <option value="tip" ${c.type === 'tip' ? 'selected' : ''}>Tip</option>
              <option value="info" ${c.type === 'info' ? 'selected' : ''}>Info</option>
              <option value="warning" ${c.type === 'warning' ? 'selected' : ''}>Warning</option>
            </select>
            <input type="text" placeholder="Title" value="${this.escape(c.title || '')}" class="form-control"
              oninput="LessonEditor.updateContent(${idx}, 'title', this.value)">
          </div>
          <textarea rows="2" placeholder="Insight or tip message..." class="form-control"
            oninput="LessonEditor.updateContent(${idx}, 'message', this.value)">${this.escape(c.message || '')}</textarea>
        `;
      } else if (type === 'image') {
        bodyHtml = `
          <input type="url" placeholder="Image URL (https://...)" value="${this.escape(c.url || '')}" class="form-control" style="margin-bottom: 0.5rem;"
            oninput="LessonEditor.updateContent(${idx}, 'url', this.value)">
          <input type="text" placeholder="Caption" value="${this.escape(c.caption || '')}" class="form-control"
            oninput="LessonEditor.updateContent(${idx}, 'caption', this.value)">
        `;
      } else if (type === 'video') {
        bodyHtml = `
          <input type="url" placeholder="Video URL (YouTube or MP4)" value="${this.escape(c.url || '')}" class="form-control" style="margin-bottom: 0.5rem;"
            oninput="LessonEditor.updateContent(${idx}, 'url', this.value)">
          <input type="text" placeholder="Video Title" value="${this.escape(c.title || '')}" class="form-control"
            oninput="LessonEditor.updateContent(${idx}, 'title', this.value)">
        `;
      } else if (type === 'pdf') {
        bodyHtml = `
          <input type="text" placeholder="PDF Resource Title" value="${this.escape(c.title || '')}" class="form-control" style="margin-bottom: 0.5rem;"
            oninput="LessonEditor.updateContent(${idx}, 'title', this.value)">
          <input type="url" placeholder="Download URL" value="${this.escape(c.url || '')}" class="form-control"
            oninput="LessonEditor.updateContent(${idx}, 'url', this.value)">
        `;
      }

      return `
        <div class="card" style="margin-bottom: 1rem; padding: 1.25rem;">
          <div style="display: flex; align-items: center; justify-content: space-between; margin-bottom: 0.75rem; padding-bottom: 0.5rem; border-bottom: 1px solid var(--border-color);">
            <div style="display: flex; align-items: center; gap: 0.5rem;">
              <span style="background: var(--primary-light); color: var(--primary); font-family: var(--font-mono); font-size: 0.75rem; font-weight: 700; padding: 2px 7px; border-radius: 6px;">#${idx + 1}</span>
              <strong style="font-size: 0.8rem; text-transform: uppercase; letter-spacing: 0.05em;">${type.replace('_', ' ')}</strong>
            </div>
            <div style="display: flex; gap: 0.25rem;">
              <button type="button" class="btn btn-secondary" style="padding: 2px 6px;" onclick="LessonEditor.moveBlock(${idx}, 'up')" ${idx === 0 ? 'disabled' : ''}>▲</button>
              <button type="button" class="btn btn-secondary" style="padding: 2px 6px;" onclick="LessonEditor.moveBlock(${idx}, 'down')" ${idx === this.blocks.length - 1 ? 'disabled' : ''}>▼</button>
              <button type="button" class="btn btn-danger" style="padding: 2px 6px; margin-left: 0.5rem;" onclick="LessonEditor.removeBlock(${idx})">✕</button>
            </div>
          </div>
          ${bodyHtml}
        </div>
      `;
    }).join('');
  },

  async save(publishNow = false) {
    const title = document.getElementById('edit-lesson-title').value.trim();
    const moduleId = document.getElementById('edit-lesson-module').value;
    if (!title || !moduleId) {
      App.toast('Lesson title and module assignment are required.', 'error');
      return;
    }

    const payload = {
      module_id: moduleId,
      title,
      subtitle: document.getElementById('edit-lesson-subtitle').value.trim(),
      minutes: parseInt(document.getElementById('edit-lesson-minutes').value) || 10,
      overview: document.getElementById('edit-lesson-overview').value.trim(),
      status: publishNow ? 'published' : document.getElementById('edit-lesson-status').value,
      is_free_preview: document.getElementById('edit-lesson-preview').checked,
    };

    try {
      let savedLessonId = this.currentLessonId;
      if (savedLessonId) {
        await API.updateLesson(savedLessonId, payload);
      } else {
        const created = await API.createLesson(payload);
        const record = Array.isArray(created) ? created[0] : created;
        savedLessonId = record.id;
      }

      // Save blocks
      if (savedLessonId) {
        await API.saveLessonBlocks(savedLessonId, this.blocks);
      }

      App.toast(publishNow ? 'Lesson published live to Android app!' : 'Lesson saved successfully.', 'success');
      App.closeModal();
      App.loadLessons();
    } catch (err) {
      App.toast(err.message, 'error');
    }
  },

  escape(s) {
    if (!s) return '';
    return String(s).replace(/"/g, '&quot;');
  }
};

window.LessonEditor = LessonEditor;
