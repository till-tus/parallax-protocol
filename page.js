const find = selector => document.querySelector(selector);
const dialog = find('dialog');
const video = find('video');
function playTrailer() {
  dialog.showModal();
  video.play().catch(() => video.focus());
}
find('.watch').onclick = find('.film button').onclick = playTrailer;
find('dialog button').onclick = () => dialog.close();
dialog.onclick = e => { if (e.target === dialog) dialog.close(); };
dialog.onclose = () => video.pause();

const sectors = [
  ['Optics', find('#info').textContent],
  ['Electromagnetism', 'Shoot a coil to pull enemies and incoming fire toward it. Hit it again to send everything flying back.'],
  ['Thermodynamics', 'Raise a wall of ice with the blue target. Wait for enemies to close in, then hit orange to turn the wall into scalding steam.'],
  ['Gravity', 'Fire at the core to lift nearby enemies off the ground. Shoot it again to slam them down before they can escape.'],
  ['Acoustics', 'Strike the tuning fork, then open fire. The fork records two seconds of shots and plays them back across the room.'],
  ['The Singularity', 'Send shots through paired portals in the heart of the observatory. Catch enemy fire in the link to turn it against them.']
];
let current = 0;
const tabs = find('#tabs');
const motion = matchMedia('(prefers-reduced-motion: no-preference)');
function show(i) {
  current = (i + sectors.length) % sectors.length;
  const [name, info] = sectors[current];
  find('#name').textContent = name;
  find('#info').textContent = info;
  find('#counter').textContent = '0' + (current + 1) + ' / 06';
  const image = find('#scene');
  image.src = 'media/sector' + current + '.webp';
  image.alt = name + ' sector';
  if (motion.matches) image.animate([{opacity:.4,transform:'translateX(10px)'},{opacity:1,transform:'none'}],350);
  Array.from(tabs.children).forEach((tab, index) => tab.setAttribute('aria-pressed', index === current));
}
sectors.forEach(([name], i) => {
  const button = document.createElement('button');
  button.setAttribute('aria-label', name);
  button.setAttribute('aria-pressed', i === current);
  const thumb = new Image();
  thumb.src = 'media/sector' + i + '.webp';
  thumb.alt = '';
  button.append(thumb);
  button.onclick = () => show(i);
  tabs.append(button);
});
find('.arrows button').onclick = () => show(current - 1);
find('.arrows button:last-child').onclick = () => show(current + 1);
let start;
find('#scene').ontouchstart = e => start = e.touches[0].clientX;
find('#scene').ontouchend = e => {
  const distance = start - e.changedTouches[0].clientX;
  if (Math.abs(distance) > 50) show(current + Math.sign(distance));
};
const observer = new IntersectionObserver(entries => {
  for (const entry of entries) if (entry.isIntersecting) {
    entry.target.classList.add('seen');
    observer.unobserve(entry.target);
  }
});
document.querySelectorAll('.filmtext,.block>div,footer>*').forEach(el => {
  el.classList.add('reveal');
  observer.observe(el);
});
function parallax() {
  const shift = motion.matches ? Math.min(scrollY, innerHeight, innerWidth * .55) * .17 : 0;
  find('.art').style.setProperty('--shift', shift + 'px');
}
addEventListener('scroll',parallax,{passive:true});
motion.addEventListener('change',parallax);
