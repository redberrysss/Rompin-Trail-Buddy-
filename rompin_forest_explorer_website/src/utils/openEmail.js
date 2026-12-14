// The site has no mail server, so forms hand over to the visitor's email app.
export function openEmail(to, subject, paragraphs) {
  const query = `subject=${encodeURIComponent(subject)}&body=${encodeURIComponent(paragraphs.join('\n\n'))}`
  window.location.href = `mailto:${to}?${query}`
}
