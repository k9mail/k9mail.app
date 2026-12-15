// Keep native fragment navigation and Back/Forward history intact.
const links = [...document.querySelectorAll('#contributions a')];
const headings = links.map(link => document.getElementById(link.hash.slice(1)));
let current;
let pending = false;

function updateSection() {
  pending = false;
  const offset = parseFloat(getComputedStyle(headings[0]).scrollMarginTop);
  const marker = Math.max(offset + 8, innerHeight * 0.3);
  const atEnd = scrollY + innerHeight >= document.documentElement.scrollHeight - 1;
  // The short final section can be visible alongside Documentation.
  const index = headings.findLastIndex((heading, i) => {
    const threshold = i === headings.length - 1 ? offset + 8 : marker;
    return heading.getBoundingClientRect().top <= threshold;
  });
  // On tall screens two fragment links can share the same final scroll position.
  const target = atEnd && links.find((link, i) =>
    link.hash === location.hash && headings[i].getBoundingClientRect().top >= offset - 1
  );
  const active = target || (atEnd ? links.at(-1) : links[Math.max(0, index)]);

  if (active !== current) {
    current?.removeAttribute('aria-current');
    active.setAttribute('aria-current', 'location');
    current = active;
  }
}

function scheduleUpdate() {
  if (pending) return;
  pending = true;
  requestAnimationFrame(updateSection);
}

addEventListener('scroll', scheduleUpdate, { passive: true });
addEventListener('resize', scheduleUpdate);
addEventListener('hashchange', scheduleUpdate);
addEventListener('pageshow', scheduleUpdate);
document.fonts.ready.then(scheduleUpdate);
scheduleUpdate();
