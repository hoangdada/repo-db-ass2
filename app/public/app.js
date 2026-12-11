'use strict';

const byId = (id) => document.getElementById(id);
const role = byId('role');
const student = byId('student');
const addButton = byId('add-submission');
const dialog = byId('submission-dialog');
const editor = byId('submission-editor');
const saveButton = byId('save-edit');
const cancelButton = byId('cancel-edit');
const dialogError = byId('dialog-error');
const actionMessage = byId('submission-message');
const summary = byId('student-summary');
const assignmentDeadlines = new Map();

const screens = {
  submissions: {
    button: byId('show-submissions'),
    panel: byId('submissions-panel'),
    form: byId('submission-filters'),
    count: byId('submission-count'),
    rows: byId('submission-rows'),
    endpoint: '/api/submissions',
    label: 'submission',
    render: submissionRow,
    columns: 11,
  },
  report: {
    button: byId('show-report'),
    panel: byId('report-panel'),
    form: byId('report-filters'),
    count: byId('report-count'),
    rows: byId('report-rows'),
    endpoint: '/api/reports/assignment-stats',
    label: 'result',
    render: reportRow,
    columns: 14,
  },
};
const actions = {
  insert: { title: 'Add submission', button: 'Submit', focus: 'assignmentId' },
  update: { title: 'Edit submission', button: 'Save changes', focus: 'title' },
  delete: { title: 'Delete submission', button: 'Delete submission' },
  grade: { title: 'Grade submission', button: 'Save score', focus: 'finalScore' },
};
const numberFormat = new Intl.NumberFormat('en-GB', {
  minimumFractionDigits: 2,
  maximumFractionDigits: 2,
});
const dateFormat = new Intl.DateTimeFormat('en-GB', {
  dateStyle: 'short',
  timeStyle: 'short',
  timeZone: 'UTC',
});

let currentScreen = 'submissions';
let viewRequest;
let edit;
let ready = false;

async function api(path, { query, method = 'GET', body, signal } = {}) {
  const url = query?.size ? `${path}?${query}` : path;
  const response = await fetch(url, {
    method,
    signal,
    ...(body && { headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(body) }),
  });
  const payload = await response.json();
  if (!response.ok) throw new Error(payload.error || 'The request could not be completed.');
  return payload;
}

function paramsFrom(form) {
  const params = new URLSearchParams(new FormData(form));
  for (const [name, value] of [...params]) {
    if (value.trim() === '') params.delete(name);
  }
  return params;
}

function addOptions(select, entries, value, label) {
  for (const entry of entries) select.add(new Option(label(entry), value(entry)));
}

function notice(element, message = '', error = false) {
  element.textContent = message;
  element.classList.toggle('error', error);
  element.hidden = !message;
}

function decimal(value) {
  return value == null || value < 0 ? '—' : numberFormat.format(value);
}

function dateTime(value) {
  return value ? dateFormat.format(new Date(value)) : '—';
}

function deadlineHint(deadline) {
  const hint = document.createElement('span');
  hint.className = 'deadline-hint';
  const lock = document.createElement('span');
  lock.className = 'deadline-lock';
  lock.setAttribute('aria-hidden', 'true');
  const time = document.createElement('time');
  time.dateTime = deadline;
  time.textContent = dateTime(deadline);
  time.setAttribute('aria-label', `Deadline ${time.textContent}`);
  hint.append(lock, time);
  return hint;
}

function showAssignmentDeadline() {
  const deadline = assignmentDeadlines.get(editor.elements.assignmentId.value);
  const hint = byId('assignment-deadline');
  hint.replaceChildren(...(deadline ? [deadlineHint(deadline)] : []));
}

function courseSession(row) {
  return row.Course_Code ? `${row.Course_Code.trim()} / ${row.Semester}` : '—';
}

function cell(row, value, className) {
  const td = row.insertCell();
  td.textContent = value ?? '—';
  if (className) td.className = className;
  return td;
}

function attachmentCell(row, submission) {
  const urls = submission.File_Urls;
  const element = cell(row, urls.length ? '' : '—', 'file-links');
  for (const [index, url] of urls.entries()) {
    const label = `File ${index + 1}`;
    const target = URL.canParse(url) ? new URL(url) : null;
    if (!target || !['http:', 'https:'].includes(target.protocol)) {
      const text = document.createElement('span');
      text.textContent = `${label} (unavailable)`;
      element.append(text);
      continue;
    }
    const link = document.createElement('a');
    link.href = target.href;
    link.target = '_blank';
    link.rel = 'noopener noreferrer';
    link.title = url;
    link.setAttribute('aria-label', `${label} for submission ${submission.Submission_ID}: ${url}`);
    link.textContent = url;
    element.append(link);
  }
}

function submissionRow(submission) {
  const row = document.createElement('tr');
  cell(row, submission.Submission_ID);
  cell(row, submission.Submission_Title, 'row-title');
  attachmentCell(row, submission);
  cell(row, submission.Assignment_Title);
  cell(row, courseSession(submission), 'nowrap');
  cell(row, submission.Student_Name, 'nowrap');
  const submitted = document.createElement('time');
  submitted.dateTime = submission.Submit_Time;
  submitted.textContent = dateTime(submission.Submit_Time);
  submitted.title = submission.Submit_Status;
  submitted.setAttribute('aria-label', `${submitted.textContent} · ${submission.Submit_Status}`);
  if (submission.Submit_Status === 'On Time') submitted.className = 'submitted-on-time';
  if (submission.Submit_Status === 'Late') submitted.className = 'submitted-late';
  cell(row, '', 'nowrap').append(submitted, deadlineHint(submission.Deadline));
  const requiredReviews = submission.Number_Of_Review_Require;
  cell(row, `${submission.Done_Reviews}/${requiredReviews}`, 'nowrap');
  cell(row, `${submission.Received_Reviews}/${requiredReviews}`, 'nowrap');
  cell(row, decimal(submission.Final_Score));
  const controls = cell(row, '', 'row-actions');
  const modes = role.value === 'student' ? [['update', 'Edit'], ['delete', 'Delete']] : [['grade', 'Grade']];
  for (const [mode, label] of modes) {
    const button = document.createElement('button');
    button.type = 'button';
    button.textContent = label;
    button.setAttribute('aria-label', `${label} submission ${submission.Submission_ID}`);
    button.addEventListener('click', () => openEditor(mode, submission));
    controls.append(button);
  }
  return row;
}

function reportRow(report) {
  const row = document.createElement('tr');
  cell(row, report.Assignment_ID);
  cell(row, report.Assignment_Title, 'row-title');
  cell(row, courseSession(report), 'nowrap');
  cell(row, dateTime(report.Deadline), 'nowrap');
  cell(row, report.Submission_Count);
  cell(row, report.Late_Count);
  cell(row, `${decimal(report.Late_Rate_Pct)}%`, 'nowrap');
  cell(row, report.Graded_Count);
  cell(row, decimal(report.Avg_Score));
  cell(row, decimal(report.Min_Score));
  cell(row, decimal(report.Max_Score));
  cell(row, `${report.Total_Reviews_Given}/${report.Expected_Reviews}`, 'nowrap');
  cell(row, `${report.Total_Reviews}/${report.Expected_Reviews}`, 'nowrap');
  cell(row, report.Submitted_Students, 'names');
  return row;
}

async function loadSummary(filters, signal) {
  const courseCode = filters.get('courseCode') || 'CO2013';
  const semester = filters.get('semester') || '261';
  const query = new URLSearchParams({ courseCode, semester });
  notice(summary, 'Loading student summary…');
  try {
    const { data } = await api(`/api/students/${student.value}/summary`, { query, signal });
    if (signal.aborted) return;
    const progress = data.courseProgress < 0 ? 'Not enrolled' : `${decimal(data.courseProgress)}%`;
    notice(summary, `Credits ${data.Total_Credits} · Cumulative GPA ${decimal(data.cumulativeGpa)} · Semester ${semester} GPA ${decimal(data.semesterGpa)} · Progress in ${courseCode} (${semester}) ${progress}`);
  } catch (error) {
    if (!signal.aborted) notice(summary, error.message, true);
  }
}

async function refreshView() {
  if (!ready) return;
  viewRequest?.abort();
  viewRequest = new AbortController();
  const { signal } = viewRequest;
  const screen = screens[currentScreen];
  const query = paramsFrom(screen.form);
  const studentMode = currentScreen === 'submissions' && role.value === 'student';
  if (studentMode && !student.value) {
    screen.rows.replaceChildren();
    notice(screen.count, 'No students available.');
    return;
  }
  if (studentMode) {
    query.set('studentId', student.value);
    void loadSummary(query, signal);
  } else {
    notice(summary);
  }

  screen.rows.replaceChildren();
  notice(screen.count, `Loading ${screen.label}s…`);
  try {
    const { data } = await api(screen.endpoint, { query, signal });
    if (signal.aborted) return;
    if (data.length === 0) {
      const row = document.createElement('tr');
      cell(row, `No matching ${screen.label}s.`).colSpan = screen.columns;
      screen.rows.replaceChildren(row);
    } else {
      screen.rows.replaceChildren(...data.map(screen.render));
    }
    notice(screen.count, `${data.length} ${screen.label}${data.length === 1 ? '' : 's'}`);
  } catch (error) {
    if (!signal.aborted) notice(screen.count, error.message, true);
  }
}

function showScreen(name) {
  const studentMode = role.value === 'student';
  currentScreen = name === 'report' && !studentMode ? 'report' : 'submissions';
  for (const [key, screen] of Object.entries(screens)) {
    screen.panel.hidden = key !== currentScreen;
    screen.button.setAttribute('aria-pressed', String(key === currentScreen));
  }
  screens.report.button.hidden = studentMode;
  byId('student-control').hidden = !studentMode;
  addButton.hidden = !studentMode;
  addButton.disabled = !student.value || editor.elements.assignmentId.options.length === 0;
  notice(actionMessage);
  void refreshView();
}

function openEditor(mode, row) {
  edit = { mode, row, studentId: student.value };
  const action = actions[mode];
  editor.reset();
  for (const field of editor.querySelectorAll('[data-modes]')) {
    field.hidden = !field.dataset.modes.split(' ').includes(mode);
  }

  let context = student.selectedOptions[0]?.textContent ?? '';
  if (row) context = `#${row.Submission_ID} · Assignment #${row.Assignment_ID} · ${row.Student_Name} (#${row.Student_ID})`;
  if (mode === 'insert') {
    const assignment = screens.submissions.form.elements.assignmentId.value;
    if (assignment) editor.elements.assignmentId.value = assignment;
    showAssignmentDeadline();
    context += '. If you already submitted this assignment, this will resubmit it.';
  } else if (mode === 'update') {
    editor.elements.title.value = row.Submission_Title;
    editor.elements.fileUrls.value = (row.File_Urls ?? []).join('\n');
    context += '. Editing the title also updates the submission time.';
  } else if (mode === 'delete') {
    context += '. Delete this submission and its attachment links?';
  } else {
    editor.elements.finalScore.value = row.Final_Score ?? '';
    const required = row.Number_Of_Review_Require;
    context += `. Reviews given ${row.Done_Reviews}/${required} · Reviews received ${row.Received_Reviews}/${required}.`;
  }

  byId('dialog-title').textContent = action.title;
  byId('dialog-context').textContent = context;
  saveButton.textContent = action.button;
  saveButton.classList.toggle('danger', mode === 'delete');
  notice(dialogError);
  dialog.showModal();
  (action.focus ? editor.elements[action.focus] : cancelButton).focus();
}

async function submitEdit() {
  const { mode, row, studentId } = edit;
  const fields = Object.fromEntries(new FormData(editor));
  if (mode === 'insert') {
    const { assignmentId, title, submitTime } = fields;
    const fileUrls = fields.fileUrls.split(/\r?\n/).map((url) => url.trim()).filter(Boolean);
    const { data } = await api('/api/submissions', {
      method: 'POST',
      body: { assignmentId, studentId, title, submitTime, fileUrls },
    });
    return `Submission #${data.Submission_ID} saved · ${data.Submission_Status}.`;
  }

  const path = `/api/submissions/${row.Submission_ID}`;
  const key = { assignmentId: row.Assignment_ID, studentId: row.Student_ID };
  if (mode === 'delete') {
    await api(path, { method: 'DELETE', query: new URLSearchParams(key) });
    return `Submission #${row.Submission_ID} deleted.`;
  }
  if (mode === 'grade') {
    const { info } = await api(`${path}/grade`, {
      method: 'POST',
      body: { ...key, finalScore: fields.finalScore },
    });
    return [`Score saved for submission #${row.Submission_ID}.`, ...info].join(' ');
  }
  const fileUrls = fields.fileUrls.split(/\r?\n/).map((url) => url.trim()).filter(Boolean);
  const { info } = await api(path, {
    method: 'PUT',
    body: { ...key, newTitle: fields.title, fileUrls },
  });
  return [`Submission #${row.Submission_ID} updated.`, ...info].join(' ');
}

editor.addEventListener('submit', async (event) => {
  event.preventDefault();
  if (saveButton.disabled || !edit) return;
  notice(dialogError);
  saveButton.disabled = true;
  cancelButton.disabled = true;
  try {
    const message = await submitEdit();
    dialog.close();
    notice(actionMessage, message);
    void refreshView();
  } catch (error) {
    notice(dialogError, error.message, true);
  } finally {
    saveButton.disabled = false;
    cancelButton.disabled = false;
  }
});

dialog.addEventListener('cancel', (event) => {
  if (saveButton.disabled) event.preventDefault();
});
cancelButton.addEventListener('click', () => dialog.close());
addButton.addEventListener('click', () => openEditor('insert'));
editor.elements.assignmentId.addEventListener('change', showAssignmentDeadline);
role.addEventListener('change', () => showScreen(currentScreen));
student.addEventListener('change', () => showScreen('submissions'));

for (const [name, { button, form }] of Object.entries(screens)) {
  button.addEventListener('click', () => showScreen(name));
  form.addEventListener('submit', (event) => {
    event.preventDefault();
    notice(actionMessage);
    void refreshView();
  });
  form.addEventListener('reset', () => {
    notice(actionMessage);
    requestAnimationFrame(() => void refreshView());
  });
}
student.addEventListener('change', () => showScreen('submissions'));
for (const [key, screen] of Object.entries(screens)) {
  screen.button.addEventListener('click', () => showScreen(key));
  screen.form.addEventListener('submit', (event) => {
    event.preventDefault();
    void refreshView();
  });
  screen.form.addEventListener('reset', () => requestAnimationFrame(refreshView));
}

async function initialize() {
  try {
    const { data } = await api('/api/lookups');
    addOptions(student, data.students, (item) => item.id, (item) => `#${item.id} · ${item.fullName}`);
    if (data.students.some(({ id }) => id === 15)) student.value = '15';
    const assignmentLabel = (item) => `#${item.id} · ${item.title}`;
    for (const item of data.assignments) assignmentDeadlines.set(String(item.id), item.deadline);
    addOptions(editor.elements.assignmentId, data.assignments, (item) => item.id, assignmentLabel);
    addOptions(screens.submissions.form.elements.assignmentId, data.assignments, (item) => item.id, assignmentLabel);
    addOptions(screens.report.form.elements.departmentId, data.departments, (item) => item.id, (item) => item.name);
    for (const { form } of Object.values(screens)) {
      addOptions(form.elements.courseCode, data.courses, (item) => item.code, (item) => `${item.code} · ${item.title}`);
      addOptions(form.elements.semester, data.semesters, (value) => value, (value) => value);
    }
    ready = true;
    role.disabled = false;
    student.disabled = !student.value;
    showScreen('submissions');
  } catch (error) {
    notice(screens.submissions.count, error.message, true);
  }
}

void initialize();
