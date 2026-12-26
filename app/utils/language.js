import ENV from '../config/environment';
import en from '../translations/en';
import es from '../translations/es';
import vi from '../translations/vi';

const TRANSLATIONS = { en, es, vi };
const REMEMBERED = 'language';

// The languages visitors are offered, set by `LANGUAGES` when the app is built.
// One that is still being reviewed stays out of it, and is seen only by adding
// ?lang=es (or vi) to the address.
export const offered = (ENV.LANGUAGES ?? ['en']).filter(
  (code) => TRANSLATIONS[code],
);

// Decided once, when the page loads: Google's map can't change language later,
// so choosing another one reloads the page.
let current = pick({
  preview: new URLSearchParams(window.location.search).get('lang'),
  wanted: [remembered(), ...(navigator.languages ?? [])],
  offered,
});
document.documentElement.lang = current;

// `preview` is from the address and works for any language that is written.
// `wanted` is what the visitor chose before, then what their browser asks for.
export function pick({ preview, wanted, offered }) {
  if (TRANSLATIONS[preview]) return preview;

  const codes = wanted
    .filter(Boolean)
    .map((language) => language.slice(0, 2).toLowerCase());
  return codes.find((code) => offered.includes(code)) ?? 'en';
}

function remembered() {
  try {
    return window.localStorage.getItem(REMEMBERED);
  } catch {
    return null; // Storage can be turned off.
  }
}

export function language() {
  return current;
}

// The text for a key, with each `{name}` replaced by its value.
export function t(key, values = {}) {
  return translate(current, key, values);
}

export function translate(code, key, values = {}) {
  const text = TRANSLATIONS[code][key] ?? TRANSLATIONS.en[key];
  return text.replace(/\{(\w+)\}/g, (match, name) => values[name] ?? match);
}

// What the language switch shows. Empty until there is more than one to offer.
export function choices() {
  if (offered.length < 2) return [];
  return offered.map((code) => ({
    code,
    name: TRANSLATIONS[code].languageName,
    isCurrent: code === current,
  }));
}

export function chooseLanguage(code) {
  try {
    window.localStorage.setItem(REMEMBERED, code);
  } catch {
    // It still applies to this visit through the address.
  }
  const url = new URL(window.location.href);
  url.searchParams.set('lang', code);
  window.location.assign(url);
}

// For tests.
export function useLanguage(code) {
  current = code;
}
