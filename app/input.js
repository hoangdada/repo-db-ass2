class InputError extends Error {}

function integer(value, field, min = 1, max = 32767) {
  const validType = typeof value === 'number' || (typeof value === 'string' && /^-?\d+$/.test(value));
  const number = validType ? Number(value) : NaN;
  if (!validType || !Number.isInteger(number) || number < min || number > max) {
    throw new InputError(`${field} must be an integer between ${min} and ${max}.`);
  }
  return number;
}

function isBlank(value) {
  return value == null || (typeof value === 'string' && value.trim() === '');
}

function optionalInteger(value, field, min, max) {
  return isBlank(value) ? null : integer(value, field, min, max);
}

function text(value, field, maxLength) {
  if (value == null) return null;
  if (typeof value !== 'string' || value.length > maxLength) {
    throw new InputError(`${field} must be text with at most ${maxLength} characters.`);
  }
  return value;
}

function filterText(value, field, maxLength) {
  const trimmed = typeof value === 'string' ? value.trim() : value;
  return text(trimmed, field, maxLength) || null;
}

function attachmentUrls(value) {
  if (value == null) return null;
  if (!Array.isArray(value)) throw new InputError('fileUrls must be an array of URLs.');
  return value.map((url, index) => {
    const field = `Attachment URL ${index + 1}`;
    if (typeof url !== 'string') throw new InputError(`${field} must be text.`);
    return text(url.trim(), field, 300);
  });
}

function choice(value, field, values) {
  if (isBlank(value)) return null;
  if (!values.includes(value)) {
    throw new InputError(`${field} must be one of ${values.join(', ')}.`);
  }
  return value;
}

function semester(value) {
  const normalized = filterText(value, 'semester', 10);
  if (normalized !== null && !/^\d{2}[1-3]$/.test(normalized)) {
    throw new InputError('semester must have three digits and end in 1, 2, or 3. For example, use 261.');
  }
  return normalized;
}

function score(value, field, min, max) {
  const validType = typeof value === 'number' || typeof value === 'string';
  const number = validType ? Number(value) : NaN;
  if (!validType || !/^-?\d+(?:\.\d{1,2})?$/.test(String(value)) || number < min || number > max) {
    throw new InputError(`${field} must be between ${min} and ${max} with up to 2 decimal places.`);
  }
  return number;
}

function submitTime(value) {
  if (isBlank(value)) return null;
  if (typeof value === 'string' && /^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}(?::\d{2}(?:\.\d{1,3})?)?$/.test(value)) {
    const date = new Date(`${value}Z`);
    if (!Number.isNaN(date.getTime()) && date.toISOString().startsWith(value) && !value.startsWith('0000')) {
      return date;
    }
  }
  throw new InputError('submitTime must be a valid date and time in YYYY-MM-DDTHH:mm format.');
}

module.exports = { InputError, integer, isBlank, optionalInteger, text, filterText, attachmentUrls, choice, semester, score, submitTime };
