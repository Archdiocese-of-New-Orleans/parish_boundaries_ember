const ENTITIES = {
  '&': '&amp;',
  '<': '&lt;',
  '>': '&gt;',
  '"': '&quot;',
  "'": '&#39;',
};

// For text from the API that goes into an HTML string, such as a map popup.
// A parish can edit its own address, and the map is public.
export function escapeHtml(value) {
  return String(value ?? '').replace(/[&<>"']/g, (char) => ENTITIES[char]);
}

// A link target from the API: http(s) only, so not javascript: or data:.
export function safeUrl(value) {
  return /^https?:\/\//i.test(String(value ?? '')) ? escapeHtml(value) : '';
}
