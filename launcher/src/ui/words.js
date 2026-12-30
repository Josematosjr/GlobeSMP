// The launcher in other languages. The code writes everything in English; this puts it into the player's language where it
// is shown. A new language: a table like es.js, a line in LANGUAGES and one in TABLES. Names stay out of it with translate="no".
import { ES } from './es.js';

export const LANGUAGES = { en: 'English', es: 'Español' };
const TABLES = { es: ES };
let lang = 'en', exact = new Map(), patterns = [];

export const language = () => lang;
/** For numbers and dates: the computer's own way when it speaks this language. */
export const locale = () => ((globalThis.navigator?.language ?? '').startsWith(lang) ? undefined : lang);

export function setLanguage(to) {
  lang = LANGUAGES[to] ? to : 'en'; exact = new Map(); patterns = [];
  for (const [en, own] of Object.entries(TABLES[lang] ?? {})) {
    if (!en.includes('{}')) { exact.set(en, own); continue; }
    patterns.push({ own, long: en.length, re: new RegExp(`^${en.split('{}').map((s) => s.replace(/[.*+?^$()[\]\\|]/g, '\\$&')).join('(.+?)')}$`, 's') });
  }
  patterns.sort((a, b) => b.long - a.long); // the most exact one first
}

/** In the table {} stands for anything; {0} puts it back translated and {0=} as it was, for names. Unknown words stay English.
 *  "Home|bed": a word with two meanings says after the bar which one it is. The bar is never shown. */
export function say(text) {
  if (!text) return text;
  const own = exact.get(text);
  if (own != null) return own;
  for (const p of patterns) {
    const m = p.re.exec(text);
    if (m) return p.own.replace(/\{(\d)(=?)\}/g, (_, i, raw) => (raw ? m[+i + 1] : say(m[+i + 1])));
  }
  return text.replace(/\|\w+$/, '');
}

const ATTRIBUTES = ['title', 'aria-label'], written = new WeakMap(); // node -> what stood there in English, and what it became
const mine = (el) => !el?.closest('[translate="no"], script, style');
function put(node, key, now, set) {
  const all = written.get(node) ?? written.set(node, {}).get(node), was = all[key];
  const en = was && was.own === now ? was.en : now, core = en.trim(), own = core ? en.replace(core, () => say(core)) : en;
  all[key] = { en, own };
  if (own !== now) set(own);
}
function show(node) {
  if (node.nodeType === 3) { if (mine(node.parentElement)) put(node, 'text', node.data, (v) => { node.data = v; }); return; }
  if (node.nodeType !== 1 || !mine(node)) return;
  for (const a of ATTRIBUTES) if (node.hasAttribute(a)) put(node, a, node.getAttribute(a), (v) => node.setAttribute(a, v));
  for (const c of node.childNodes) show(c);
}
/** Shows the whole page in the chosen language, and from then on everything that is written to it, before it is drawn. */
export function translatePage(doc) {
  const again = () => { doc.documentElement.lang = lang; show(doc.body); };
  new MutationObserver((list) => {
    for (const m of list) if (m.type === 'childList') m.addedNodes.forEach(show); else show(m.target);
  }).observe(doc.body, { subtree: true, childList: true, characterData: true, attributeFilter: ATTRIBUTES });
  again();
  return again;
}
