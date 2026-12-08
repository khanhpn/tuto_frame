'use strict';
// All preferences and interactions are local. No network translation or analytics.
const languageButton = document.querySelector('[data-language-toggle]');
function applyLanguage(value) {
  document.documentElement.lang = value;
  document.querySelectorAll('[data-en][data-vi]').forEach(element => {
    element.textContent = element.dataset[value];
  });
  if (languageButton) languageButton.textContent = value === 'vi' ? 'English' : 'Tiếng Việt';
  updatePreviewDescription();
}
let language = navigator.language.toLowerCase().startsWith('vi') ? 'vi' : 'en';
try { language = localStorage.getItem('tutoframe-language') || language; } catch (_) { /* Private browsing may disable storage. */ }
if (!['en', 'vi'].includes(language)) language = 'en';
let appearance = 'dark';
function updatePreviewDescription() {
  const preview = document.querySelector('[data-app-preview]');
  if (preview) preview.alt = document.documentElement.lang === 'vi'
    ? `Dashboard TutoFrame thật với giao diện ${appearance === 'dark' ? 'tối' : 'sáng'}`
    : `Actual TutoFrame dashboard in ${appearance} appearance`;
}
applyLanguage(language);
languageButton?.addEventListener('click', () => {
  language = document.documentElement.lang === 'en' ? 'vi' : 'en';
  applyLanguage(language);
  try { localStorage.setItem('tutoframe-language', language); } catch (_) { /* The current page still updates. */ }
});
const menuButton = document.querySelector('[data-menu-toggle]');
const navigation = document.getElementById('navigation');
function closeMenu() {
  navigation?.classList.remove('is-open');
  menuButton?.setAttribute('aria-expanded', 'false');
}
menuButton?.addEventListener('click', () => {
  const open = menuButton.getAttribute('aria-expanded') !== 'true';
  menuButton.setAttribute('aria-expanded', String(open));
  navigation?.classList.toggle('is-open', open);
  if (open) navigation?.querySelector('a')?.focus();
});
navigation?.querySelectorAll('a').forEach(link => link.addEventListener('click', closeMenu));
document.addEventListener('keydown', event => {
  if (event.key === 'Escape' && menuButton?.getAttribute('aria-expanded') === 'true') { closeMenu(); menuButton.focus(); }
});
window.matchMedia('(min-width: 601px)').addEventListener('change', closeMenu);
document.querySelectorAll('[data-appearance]').forEach(button => {
  button.addEventListener('click', () => {
    appearance = button.dataset.appearance;
    const preview = document.querySelector('[data-app-preview]');
    if (!preview || !['light', 'dark'].includes(appearance)) return;
    preview.src = `assets/dashboard-${appearance}.png`;
    document.querySelectorAll('[data-appearance]').forEach(item => item.setAttribute('aria-pressed', String(item === button)));
    updatePreviewDescription();
  });
});

const header = document.querySelector('.site-header');
function updateHeaderSurface() { header?.classList.toggle('is-scrolled', window.scrollY > 12); }
window.addEventListener('scroll', updateHeaderSurface, { passive: true });
updateHeaderSurface();
