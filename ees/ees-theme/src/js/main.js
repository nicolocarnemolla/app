/**
 * EES — entry principale (tutte le pagine).
 * Header e menu sono subito interattivi; GSAP/ScrollTrigger arrivano in un
 * chunk separato per non pesare sul primo rendering.
 */
import '../css/main.css';
import { initHeader } from './modules/header.js';
import { initMenu } from './modules/menu.js';
import { initForms } from './modules/form.js';

const reducedMotion = window.matchMedia('(prefers-reduced-motion: reduce)');
document.documentElement.classList.toggle('reduced-motion', reducedMotion.matches);

initHeader();
initMenu({ reducedMotion });
initForms();

const startMotion = () =>
	import('./modules/motion.js')
		.then(({ initMotion }) => initMotion({ reducedMotion: reducedMotion.matches }))
		.catch(() => {
			// Se le animazioni non si caricano, il contenuto deve restare visibile.
			document.querySelectorAll('[data-reveal]').forEach((el) => el.classList.add('is-revealed'));
			document.querySelectorAll('[data-circuit]').forEach((el) => el.classList.add('is-drawn'));
		});

if (document.readyState === 'complete') {
	startMotion();
} else {
	window.addEventListener('load', startMotion, { once: true });
}
