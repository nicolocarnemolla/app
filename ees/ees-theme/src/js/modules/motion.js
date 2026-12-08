/**
 * Animazioni allo scroll (GSAP + ScrollTrigger). Ogni movimento ha uno scopo:
 * - reveal delle sezioni: guida l'occhio nell'ordine di lettura
 * - tracce che si disegnano: collegano le fasi (sviluppo → produzione → test)
 * - contatori: danno peso ai numeri quando entrano in vista
 * - timeline: mostra il flusso del seriale, fase dopo fase
 *
 * Con prefers-reduced-motion tutto diventa una semplice dissolvenza.
 */
import { gsap } from 'gsap';
import { ScrollTrigger } from 'gsap/ScrollTrigger';

gsap.registerPlugin(ScrollTrigger);

const fmt = new Intl.NumberFormat('it-IT');

export function initMotion({ reducedMotion }) {
	reveals();
	circuits(reducedMotion);
	counters(reducedMotion);
	timelines(reducedMotion);
	if (!reducedMotion) heroParallax();
	// I font o le immagini possono spostare il layout: ricalcola i trigger.
	document.fonts?.ready.then(() => ScrollTrigger.refresh());
}

function reveals() {
	ScrollTrigger.batch('[data-reveal]', {
		start: 'top 90%',
		once: true,
		onEnter: (els) => els.forEach((el) => el.classList.add('is-revealed')),
	});
}

function circuits(reduced) {
	document.querySelectorAll('[data-circuit]').forEach((wrap) => {
		wrap.querySelectorAll('.draw').forEach((p) => p.setAttribute('pathLength', '1'));
		if (reduced) {
			wrap.classList.add('is-drawn');
			return;
		}
		// La traccia dei servizi segue lo scroll: collega le 3 fasi mentre si legge.
		if (wrap.classList.contains('service-flow')) {
			gsap.fromTo(wrap.querySelectorAll('.draw'), { strokeDashoffset: 1 }, {
				strokeDashoffset: 0,
				ease: 'none',
				scrollTrigger: { trigger: wrap, start: 'top 80%', end: 'bottom 55%', scrub: 0.6 },
			});
			return;
		}
		ScrollTrigger.create({ trigger: wrap, start: 'top 85%', once: true, onEnter: () => wrap.classList.add('is-drawn') });
	});
}

function counters(reduced) {
	document.querySelectorAll('[data-count]').forEach((el) => {
		const target = Number(el.dataset.count) || 0;
		const pre = el.dataset.prefix || '';
		const suf = el.dataset.suffix || '';
		const final = el.textContent;
		if (reduced || !target) return;
		const state = { v: 0 };
		const render = () => (el.textContent = `${pre}${fmt.format(Math.round(state.v))}${suf}`);
		ScrollTrigger.create({
			trigger: el,
			start: 'top 92%',
			once: true,
			onEnter: () =>
				gsap.to(state, {
					v: target,
					duration: 1.6,
					ease: 'power2.out',
					onUpdate: render,
					onComplete: () => (el.textContent = final),
				}),
		});
		// Se il numero è già visibile al caricamento parte subito; altrimenti parte da zero.
		if (el.getBoundingClientRect().top > window.innerHeight) render();
	});
}

function timelines(reduced) {
	document.querySelectorAll('[data-timeline]').forEach((tl) => {
		const steps = [...tl.querySelectorAll('[data-step]')];
		const track = tl.querySelector('.timeline__track');
		const thresholds = () => {
			const t = track.getBoundingClientRect();
			const vertical = t.height > t.width;
			return steps.map((s) => {
				const n = s.querySelector('.timeline__node').getBoundingClientRect();
				return vertical ? (n.top + n.height / 2 - t.top) / t.height : (n.left + n.width / 2 - t.left) / t.width;
			});
		};
		let marks = thresholds();
		const apply = (p) => {
			tl.style.setProperty('--progress', p.toFixed(4));
			steps.forEach((s, i) => s.classList.toggle('is-on', p >= marks[i] - 0.01));
		};
		if (reduced) {
			apply(1);
			return;
		}
		ScrollTrigger.create({
			trigger: tl,
			start: 'top 75%',
			end: 'bottom 55%',
			scrub: 0.4,
			onUpdate: (self) => apply(self.progress),
			onRefresh: (self) => {
				marks = thresholds();
				apply(self.progress);
			},
		});
	});
}

function heroParallax() {
	const copy = document.querySelector('.hero__inner');
	if (!copy) return;
	gsap.to(copy, {
		yPercent: -12,
		opacity: 0.35,
		ease: 'none',
		scrollTrigger: { trigger: '.hero', start: 'top top', end: 'bottom top', scrub: true },
	});
}
