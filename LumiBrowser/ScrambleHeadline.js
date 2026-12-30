// Lucian UX/UI Prompt #245 · MIT License (c) 2026 Seokwoooo · https://lucianlabs.dev/uxui-prompt/#245
(() => {
  const headline = document.querySelector('h1.u245');
  if (!headline) return;

  const reducedMotion = matchMedia('(prefers-reduced-motion: reduce)');
  const glyphs = '!<>-_/[]{}=+~^?#%&@$01';
  const duration = 1100;
  const title = headline.textContent.trim();

  const word = document.createElement('span');
  word.className = 'u245-w';
  word.setAttribute('aria-hidden', 'true');
  const cells = Array.from(title, (character) => {
    const element = document.createElement('span');
    element.className = 'u245-c';
    const letter = document.createElement('b');
    letter.textContent = character;
    const glyph = document.createElement('i');
    element.append(letter, glyph);
    word.append(element);
    return {element, glyph};
  });
  headline.setAttribute('aria-label', title);
  headline.replaceChildren(word);

  let frame = 0;
  let running = false;
  let runId = 0;

  function settle() {
    cancelAnimationFrame(frame);
    runId++;
    running = false;
    for (const {element, glyph} of cells) {
      element.className = 'u245-c';
      glyph.textContent = '';
    }
  }

  function run() {
    if (running || reducedMotion.matches) return;
    const activeRun = ++runId;
    const started = performance.now();
    const last = Math.max(1, cells.length - 1);
    for (const [index, cell] of cells.entries()) {
      cell.starts = Math.random() * duration * 0.3;
      cell.reveals = duration * (0.32 + 0.68 * index / last) + Math.random() * 90;
      cell.ticked = 0;
      cell.done = false;
      cell.element.className = 'u245-c z';
    }
    running = true;

    function tick(now) {
      const elapsed = now - started;
      let pending = false;
      for (const cell of cells) {
        if (cell.done) continue;
        if (elapsed >= cell.reveals) {
          cell.done = true;
          cell.element.className = 'u245-c f';
          cell.glyph.textContent = '';
          setTimeout(() => {
            if (activeRun === runId) cell.element.classList.remove('f');
          }, 40);
          continue;
        }
        pending = true;
        if (elapsed >= cell.starts) {
          cell.element.className = 'u245-c s';
          if (now - cell.ticked > 55) {
            cell.ticked = now;
            cell.glyph.textContent = glyphs[Math.floor(Math.random() * glyphs.length)];
          }
        }
      }
      if (pending) frame = requestAnimationFrame(tick);
      else running = false;
    }

    tick(started);
  }

  headline.addEventListener('pointerenter', (event) => {
    if (event.pointerType !== 'touch') run();
  });
  headline.addEventListener('lumi-home-reveal', run);
  window.addEventListener('pageshow', (event) => {
    if (event.persisted) run();
  });
  reducedMotion.addEventListener('change', () => {
    if (reducedMotion.matches) settle();
  });
  run();
})();
