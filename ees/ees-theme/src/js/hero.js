/**
 * Home: scheda reale nell'hero e stack esploso ("Dentro ogni scheda").
 *
 * Tre modalità, scelte all'avvio:
 * - "webgl"  desktop ≥1024 px, WebGL presente, dispositivo non debole, senza reduced-motion:
 *            viewer Three.js, importato solo dopo il load e a browser inattivo
 * - "stack"  tutti gli altri casi: layer SVG sovrapposti. Su desktop formano uno
 *            stack CSS 3D che si separa con lo scroll (fermo con reduced-motion);
 *            su mobile restano un'immagine statica, con la legenda in un menu
 * - senza JS resta la vista top statica (board-top.svg)
 *
 * La legenda (<button aria-pressed>) accende e spegne i layer in tutte le modalità.
 */

const viewer = document.querySelector('[data-pcb-viewer]');

const desktop = window.matchMedia('(min-width: 1024px)');
const reduced = window.matchMedia('(prefers-reduced-motion: reduce)');

function hasWebGL() {
	try {
		const c = document.createElement('canvas');
		return Boolean(c.getContext('webgl2') || c.getContext('webgl'));
	} catch {
		return false;
	}
}

function isWeakDevice() {
	const cores = navigator.hardwareConcurrency || 4;
	const memory = navigator.deviceMemory || 4;
	const saveData = navigator.connection && navigator.connection.saveData;
	return cores <= 2 || memory <= 2 || Boolean(saveData);
}

const wantsWebGL = () => viewer.dataset.enabled === '1' && desktop.matches && !reduced.matches && !isWeakDevice() && hasWebGL();

if (viewer) init();

function init() {
	const stage = document.querySelector('[data-pcb-stage]');
	const story = document.querySelector('[data-stack-story]');
	const stack = viewer.querySelector('[data-pcb-stack]');
	const poster = viewer.querySelector('[data-pcb-poster]');
	const canvasHost = viewer.querySelector('[data-pcb-canvas]');
	const labels = new Map([...viewer.querySelectorAll('[data-pcb-labels] [data-layer]')].map((el) => [el.dataset.layer, el]));
	const ids = [...viewer.querySelectorAll('.pcb-legend__btn')].map((b) => b.dataset.layer);
	const hidden = new Set();

	let api = null; // viewer WebGL, quando pronto
	let explode = 0;
	let active = null;

	/* ---------------------------------------------------------- stato condiviso */

	const apply = () => {
		viewer.style.setProperty('--explode', explode.toFixed(4));
		viewer.classList.toggle('is-exploded', explode > 0.35);
		viewer.dataset.active = active ? active.join(' ') : '';
		stack.querySelectorAll('[data-layer]').forEach((el) => {
			el.classList.toggle('is-off', hidden.has(el.dataset.layer));
			el.classList.toggle('is-dim', Boolean(active) && !active.includes(el.dataset.layer));
		});
		labels.forEach((el, id) => {
			el.hidden = hidden.has(id);
			if (!api) el.classList.toggle('is-active', Boolean(active?.includes(id)));
		});
		if (api) {
			api.setExplode(explode);
			api.setActive(active);
			ids.forEach((id) => api.setVisible(id, !hidden.has(id)));
		}
	};

	/* ---------------------------------------------------------- legenda */

	legend();

	function legend() {
		const box = viewer.querySelector('[data-pcb-legend]');
		const toggle = box.querySelector('[data-pcb-legend-toggle]');
		const list = box.querySelector('.pcb-legend__list');
		const count = box.querySelector('[data-pcb-legend-count]');

		box.querySelectorAll('.pcb-legend__btn').forEach((btn) => {
			btn.addEventListener('click', () => {
				const on = btn.getAttribute('aria-pressed') !== 'true';
				btn.setAttribute('aria-pressed', String(on));
				if (on) hidden.delete(btn.dataset.layer);
				else hidden.add(btn.dataset.layer);
				count.textContent = `${ids.length - hidden.size}/${ids.length}`;
				apply();
			});
		});

		// Mobile: la legenda è un menu a comparsa (disclosure). Su desktop è sempre aperta.
		const setOpen = (open, focusToggle) => {
			toggle.setAttribute('aria-expanded', String(open));
			box.classList.toggle('is-open', open);
			if (!open && focusToggle) toggle.focus();
		};
		toggle.addEventListener('click', () => setOpen(toggle.getAttribute('aria-expanded') !== 'true'));
		box.addEventListener('keydown', (e) => {
			if (e.key === 'Escape' && box.classList.contains('is-open')) {
				e.stopPropagation();
				setOpen(false, true);
			}
		});
		document.addEventListener('click', (e) => {
			if (box.classList.contains('is-open') && !box.contains(e.target)) setOpen(false);
		});
		list.addEventListener('focusout', (e) => {
			if (!desktop.matches && !box.contains(e.relatedTarget) && e.relatedTarget) setOpen(false);
		});
	}

	/* ---------------------------------------------------------- stack SVG */

	const useStack = () => {
		stack.querySelectorAll('img[data-src]').forEach((img) => {
			img.loading = 'lazy';
			img.src = img.dataset.src;
			img.removeAttribute('data-src');
		});
		stack.hidden = false;
		viewer.classList.add('is-stack');
	};

	/* ---------------------------------------------------------- scroll */

	const scroll = async () => {
		const [{ gsap }, { ScrollTrigger }] = await Promise.all([import('gsap'), import('gsap/ScrollTrigger')]);
		gsap.registerPlugin(ScrollTrigger);
		const mm = gsap.matchMedia();
		mm.add('(min-width: 1024px)', () => {
			const still = reduced.matches;
			let pin = 0;
			let out = 0;
			const set = () => {
				explode = still ? 0 : pin * (1 - out);
				apply();
			};
			// la scheda si separa entrando nella sezione e si ricompone alla fine
			ScrollTrigger.create({ trigger: story, start: 'top 85%', end: 'top 10%', scrub: true, onUpdate: (s) => ((pin = s.progress), set()) });
			ScrollTrigger.create({ trigger: story, start: 'bottom 140%', end: 'bottom 85%', scrub: true, onUpdate: (s) => ((out = s.progress), set()) });
			story.querySelectorAll('[data-stack-step]').forEach((step) => {
				ScrollTrigger.create({
					trigger: step,
					start: 'top center',
					end: 'bottom center',
					onToggle: (s) => {
						step.classList.toggle('is-active', s.isActive);
						if (s.isActive) active = step.dataset.layers.split(' ');
						else if (active?.join(' ') === step.dataset.layers) active = null;
						apply();
					},
				});
			});
			if (api && !still) {
				ScrollTrigger.create({ trigger: '.hero', start: 'top top', end: 'bottom top', scrub: true, onUpdate: (s) => api?.setTilt(s.progress) });
			}
			ScrollTrigger.create({ trigger: story, start: 'top 60%', end: 'bottom 40%', onToggle: (s) => viewer.classList.toggle('is-story', s.isActive) });
			return () => {
				explode = 0;
				active = null;
				apply();
			};
		});
		document.fonts?.ready.then(() => ScrollTrigger.refresh());
	};

	/* ---------------------------------------------------------- avvio */

	const boot = () => {
		if (!wantsWebGL()) {
			useStack();
			apply();
			if (stage && story) scroll();
			return;
		}
		import('./three/pcb-viewer.js')
			.then(({ createPcbViewer }) =>
				createPcbViewer({
					host: canvasHost,
					base: viewer.dataset.src,
					labels,
					rulers: viewer.querySelector('[data-pcb-rulers]'),
					coords: viewer.querySelector('[data-pcb-coords]'),
					pick: viewer.querySelector('[data-pcb-pick]'),
				})
			)
			.then((v) => {
				api = v;
				viewer.classList.add('is-3d');
				apply();
				if (stage && story) scroll();
			})
			.catch(() => {
				useStack();
				apply();
				if (stage && story) scroll();
			});
	};

	// Il layout cambia modalità solo ricaricando: evita di tenere in memoria due scene.
	if (!desktop.matches || reduced.matches) {
		useStack();
		apply();
		if (desktop.matches && stage && story) scroll();
		return;
	}
	const idle = window.requestIdleCallback || ((cb) => setTimeout(cb, 1200));
	const start = () => idle(boot, { timeout: 3000 });
	if (document.readyState === 'complete') start();
	else window.addEventListener('load', start, { once: true });
}
