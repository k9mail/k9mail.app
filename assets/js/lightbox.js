const viewer = document.querySelector('.lightbox');
const images = [...document.querySelectorAll('.article .image-link')];
const stage = viewer.querySelector('.lightbox-stage');
const caption = viewer.querySelector('#image-caption');
const count = viewer.querySelector('[data-count]');
const previous = viewer.querySelector('[data-prev]');
const next = viewer.querySelector('[data-next]');
const zoom = viewer.querySelector('[data-zoom]');
let openerLink;
let index;
let start;

function setZoom(expanded) {
  zoom.classList.toggle('zoomed', expanded);
  zoom.title = expanded ? 'Zoom out' : 'Zoom in';
  zoom.setAttribute('aria-label', zoom.title);
  if (expanded) stage.tabIndex = 0;
  else stage.removeAttribute('tabindex');
}

function show(position) {
  index = (position + images.length) % images.length;
  const link = images[index];
  const label = document.getElementById(link.getAttribute('aria-labelledby'));
  const description = label?.textContent || link.querySelector('img').alt;
  const image = new Image();
  image.alt = description;
  count.textContent = (index + 1) + ' of ' + images.length;
  setZoom(false);
  zoom.disabled = true;
  caption.textContent = 'Loading image…';
  image.onload = () => {
    if (!image.isConnected) return;
    caption.textContent = description;
    zoom.disabled = false;
  };
  image.onerror = () => {
    if (!image.isConnected) return;
    image.remove();
    caption.textContent = 'Could not load image. ' + description;
  };
  stage.replaceChildren(image);
  image.src = link.href;
}

// Zoom around the point selected, or the center when using the toolbar.
function toggleZoom(event) {
  if (zoom.disabled) return;
  const image = stage.firstElementChild;
  if (stage.hasAttribute('tabindex')) {
    image.removeAttribute('width');
    setZoom(false);
    zoom.focus({ preventScroll: true });
    return;
  }
  const x = event.target === image ? event.offsetX / image.width : .5;
  const y = event.target === image ? event.offsetY / image.height : .5;
  image.width = Math.max(image.naturalWidth, image.width * 2);
  setZoom(true);
  stage.scrollTo(x * image.width - stage.clientWidth / 2, y * image.height - stage.clientHeight / 2);
  stage.focus({ preventScroll: true });
}

previous.hidden = next.hidden = count.hidden = images.length === 1;
previous.onclick = () => show(index - 1);
next.onclick = () => show(index + 1);
zoom.onclick = toggleZoom;
viewer.querySelector('[data-download]').onclick = () => {
  const file = document.createElement('a');
  file.href = images[index].href;
  file.download = '';
  file.click();
};
viewer.querySelector('[data-close]').onclick = () => viewer.close();
stage.onclick = event => {
  if (event.target === stage) viewer.close();
  else toggleZoom(event);
};
viewer.onclose = () => {
  if (viewer.open) return;
  stage.replaceChildren();
  openerLink.focus({ preventScroll: true });
};

viewer.onkeydown = event => {
  if (event.altKey || event.ctrlKey || event.metaKey || event.shiftKey) return;
  // Leave arrow keys available for native scrolling at full size.
  if (stage.hasAttribute('tabindex') || images.length === 1) return;
  if (event.key === 'ArrowLeft') previous.click();
  if (event.key === 'ArrowRight') next.click();
};

stage.addEventListener('touchstart', event => {
  start = event.touches.length === 1 && !stage.hasAttribute('tabindex') ? event.touches[0] : null;
}, { passive: true });
stage.addEventListener('touchend', event => {
  if (!start || images.length === 1) return;
  const dx = event.changedTouches[0].clientX - start.clientX;
  const dy = event.changedTouches[0].clientY - start.clientY;
  if (Math.abs(dx) > Math.max(50, Math.abs(dy) * 2)) show(index + (dx < 0 ? 1 : -1));
  start = null;
}, { passive: true });

if (typeof viewer.showModal === 'function') {
  images.forEach((link, position) => {
    link.setAttribute('aria-haspopup', 'dialog');
    link.addEventListener('click', event => {
      if (event.button || event.ctrlKey || event.metaKey || event.altKey || event.shiftKey) return;
      event.preventDefault();
      openerLink = link;
      show(position);
      viewer.showModal();
    });
  });
}
