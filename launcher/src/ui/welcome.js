// The film that greets a player once, the first time this launcher runs on their computer. src/ui/welcome/film.mp4 and its
// captions film.vtt are the film. Without them nothing is shown and nothing is remembered, so it still comes later.
const $ = (id) => document.getElementById(id);

/** Resolves when the launcher may go on: right away, or when the film is over, skipped or can't be played. */
export async function welcome(call) {
  const box = $('welcome'), film = $('w-film'), help = $('w-help'), skip = $('w-skip');
  if (!(await call('welcome').catch(() => false))) { box.remove(); return; }
  await new Promise((resolve) => {
    let donate = null, away = false, over = false;
    const finish = () => {
      if (over) return;
      over = true; clearTimeout(stuck); removeEventListener('keydown', key); removeEventListener('focus', back);
      film.pause(); box.classList.add('gone'); setTimeout(() => box.remove(), 500); // fades while the worlds appear behind it
      resolve();
    };
    const key = (e) => { if (e.key === 'Escape') finish(); };
    const back = () => { if (away && !film.ended) film.play().catch(finish); away = false; };
    const stuck = setTimeout(finish, 10000);
    addEventListener('keydown', key); addEventListener('focus', back);
    film.addEventListener('playing', () => { clearTimeout(stuck); call('welcomeSeen').catch(() => {}); }, { once: true });
    film.addEventListener('ended', () => { if (!donate) return finish(); $('w-end').hidden = false; skip.textContent = 'Start exploring'; box.classList.add('ended'); });
    film.addEventListener('error', finish);
    skip.onclick = finish;
    help.onclick = () => { away = true; film.pause(); call('openLink', donate).catch(() => {}); };
    call('donatePage').then((url) => { donate = url; help.hidden = !url; }).catch(() => {});
    box.hidden = false; skip.focus({ focusVisible: false });
    film.src = 'welcome/film.mp4'; film.firstElementChild.src = 'welcome/film.vtt';
    film.play().catch((e) => { if (e.name !== 'AbortError') finish(); });
  });
}
