'use strict';
// Language selection stays on this device. No analytics, remote fonts or network translation.
const button = document.querySelector('[data-language-toggle]');
function applyLanguage(language) {
  document.documentElement.lang = language;
  document.querySelectorAll('[data-en][data-vi]').forEach(element => {
    element.textContent = element.dataset[language];
  });
  if (button) button.textContent = language === 'vi' ? 'English' : 'Tiếng Việt';
}
let language = navigator.language.toLowerCase().startsWith('vi') ? 'vi' : 'en';
try { language = localStorage.getItem('tutoframe-language') || language; } catch (_) { /* Storage can be unavailable in private browsing. */ }
if (!['en', 'vi'].includes(language)) language = 'en';
applyLanguage(language);
button?.addEventListener('click', () => {
  language = language === 'en' ? 'vi' : 'en';
  applyLanguage(language);
  try { localStorage.setItem('tutoframe-language', language); } catch (_) { /* Selection still applies to the current page. */ }
});
