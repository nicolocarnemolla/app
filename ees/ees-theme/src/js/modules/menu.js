/**
 * Menu a schermo intero come "mappa di circuito".
 *
 * Accessibilità:
 * - <button aria-expanded aria-controls> apre/chiude; ESC, pulsante o clic fuori chiudono
 * - focus trap tra header e overlay; il resto della pagina è `inert`
 * - le sottovoci hanno un loro <button aria-expanded> (tastiera e touch);
 *   su desktop con mouse si aprono anche al passaggio
 * - le tracce SVG sono decorative (aria-hidden) e ricalcolate dal layout reale
 */

const SVG_NS = 'http://www.w3.org/2000/svg';
const DESKTOP = '(min-width: 1024px)';
const FOCUSABLE = 'a[href], button:not([disabled]), input, select, textarea, [tabindex]:not([tabindex="-1"])';

let gsapPromise;
const loadGsap = () => (gsapPromise ||= import('gsap').then((m) => m.gsap || m.default));

export function initMenu({ reducedMotion }) {
	const toggle = document.querySelector('[data-menu-toggle]');
	const overlay = document.querySelector('[data-menu]');
	if (!toggle || !overlay) return;

	const header = document.querySelector('[data-header]');
	const label = toggle.querySelector('[data-menu-label]');
	const svg = overlay.querySelector('[data-menu-traces]');
	const inner = overlay.querySelector('.menu-overlay__inner');
	const preview = overlay.querySelector('[data-menu-preview]');
	const items = [...overlay.querySelectorAll('.circuit__item')];
	const desktop = window.matchMedia(DESKTOP);
	const hoverCapable = window.matchMedia('(hover: hover) and (pointer: fine)');
	const i18n = (window.EES && window.EES.i18n) || {};
	const inertTargets = [document.querySelector('#main'), document.querySelector('.site-footer')].filter(Boolean);

	let isOpen = false;
	let activeItem = null;
	let branchPaths = new Map();
	let fanPaths = new Map();

	/* ---------------------------------------------------------- tracce */

	const path = (d, cls) => {
		const p = document.createElementNS(SVG_NS, 'path');
		p.setAttribute('d', d);
		p.setAttribute('class', `trace ${cls || ''}`);
		p.setAttribute('pathLength', '1');
		svg.appendChild(p);
		return p;
	};

	const rel = (el) => {
		const r = el.getBoundingClientRect();
		const o = inner.getBoundingClientRect();
		return { x: r.left - o.left, y: r.top - o.top, w: r.width, h: r.height, cx: r.left - o.left + r.width / 2, cy: r.top - o.top + r.height / 2 };
	};

	function drawTraces() {
		svg.replaceChildren();
		branchPaths = new Map();
		fanPaths = new Map();
		if (!desktop.matches || !items.length) return;

		const pads = items.map((it) => rel(it.querySelector('.circuit__pad')));
		const busX = pads[0].x - 22;
		const top = pads[0].cy;
		const bottom = pads[pads.length - 1].cy;

		// Bus verticale: entra dall'alto con una piega a 45°, come una traccia di PCB.
		path(`M ${busX - 40} ${Math.max(top - 90, 0)} H ${busX - 24} L ${busX} ${Math.max(top - 66, 0)} V ${bottom}`, 'trace--bus');

		items.forEach((it, i) => {
			const p = pads[i];
			branchPaths.set(it, path(`M ${busX} ${p.cy} H ${p.x}`));

			const fan = it.querySelector('.circuit__fan');
			if (fan && it.classList.contains('is-open')) {
				const anchor = rel(it.querySelector('.circuit__toggle') || it.querySelector('.circuit__link'));
				const startX = anchor.x + anchor.w;
				const subs = [...fan.querySelectorAll('.circuit__sub')];
				fanPaths.set(
					it,
					subs.map((sub) => {
						const s = rel(sub.querySelector('.circuit__subpad'));
						const elbow = Math.max(startX + 16, s.x - 48);
						const d = `M ${startX} ${anchor.cy} H ${startX + 16} L ${elbow} ${s.cy} H ${s.x}`;
						const fp = path(d, 'trace--fan');
						fp.dataset.sub = '1';
						sub._trace = fp;
						return fp;
					})
				);
			}
		});
		highlight(activeItem);
	}

	async function animateTraces(paths) {
		if (reducedMotion.matches || !paths.length) return;
		const gsap = await loadGsap();
		gsap.fromTo(paths, { strokeDasharray: 1, strokeDashoffset: 1 }, {
			strokeDashoffset: 0,
			duration: 0.7,
			ease: 'power2.out',
			stagger: 0.04,
			onComplete: () => paths.forEach((p) => p.style.removeProperty('stroke-dasharray')),
		});
	}

	/* ---------------------------------------------------------- stato attivo e anteprima */

	function highlight(item, sub) {
		svg.querySelectorAll('.trace.is-active').forEach((p) => p.classList.remove('is-active'));
		items.forEach((it) => it.classList.toggle('is-active', it === item));
		overlay.querySelectorAll('.circuit__sub.is-active').forEach((s) => s.classList.remove('is-active'));
		if (!item) return;
		branchPaths.get(item)?.classList.add('is-active');
		if (sub) {
			sub.classList.add('is-active');
			sub._trace?.classList.add('is-active');
		}
	}

	function showPreview(el) {
		if (!preview || !el) return;
		const img = preview.querySelector('[data-preview-img]');
		const title = preview.querySelector('[data-preview-title]');
		const text = preview.querySelector('[data-preview-text]');
		title.textContent = el.dataset.previewTitle || '';
		text.textContent = el.dataset.previewText || '';
		if (el.dataset.previewImg) {
			if (img.getAttribute('src') !== el.dataset.previewImg) img.src = el.dataset.previewImg;
			img.hidden = false;
		} else {
			img.hidden = true;
		}
	}

	function setActive(item, sub) {
		activeItem = item;
		highlight(item, sub);
		showPreview(sub || item);
	}

	/* ---------------------------------------------------------- ventaglio sottovoci */

	function setFan(item, open) {
		const btn = item.querySelector(':scope > .circuit__row .circuit__toggle');
		if (!btn) return;
		item.classList.toggle('is-open', open);
		btn.setAttribute('aria-expanded', String(open));
	}

	function openFan(item) {
		items.forEach((it) => it !== item && it.classList.contains('is-open') && setFan(it, false));
		const wasOpen = item.classList.contains('is-open');
		setFan(item, true);
		drawTraces();
		if (!wasOpen) animateTraces(fanPaths.get(item) || []);
	}

	items.forEach((item) => {
		const btn = item.querySelector(':scope > .circuit__row .circuit__toggle');
		btn?.addEventListener('click', () => {
			if (item.classList.contains('is-open')) {
				setFan(item, false);
				drawTraces();
			} else {
				openFan(item);
			}
			setActive(item);
		});

		item.addEventListener('mouseenter', () => {
			if (!desktop.matches || !hoverCapable.matches) return;
			if (item.classList.contains('has-children')) openFan(item);
			else {
				items.forEach((it) => it.classList.contains('is-open') && setFan(it, false));
				drawTraces();
			}
			setActive(item);
		});
		item.querySelector(':scope > .circuit__row').addEventListener('focusin', () => setActive(item));

		item.querySelectorAll('.circuit__sub').forEach((sub) => {
			const on = () => setActive(item, sub);
			sub.addEventListener('mouseenter', on);
			sub.addEventListener('focusin', on);
		});
	});

	/* ---------------------------------------------------------- apertura / chiusura */

	const focusables = () =>
		[...header.querySelectorAll(FOCUSABLE), ...overlay.querySelectorAll(FOCUSABLE)].filter(
			(el) => el.offsetParent !== null && getComputedStyle(el).visibility !== 'hidden'
		);

	function onKeydown(e) {
		if (e.key === 'Escape') {
			e.preventDefault();
			// ESC chiude prima un ventaglio aperto, poi il menu.
			const openItem = items.find((it) => it.classList.contains('is-open') && it.contains(document.activeElement));
			if (openItem) {
				setFan(openItem, false);
				drawTraces();
				openItem.querySelector('.circuit__toggle')?.focus();
				return;
			}
			close();
			return;
		}
		if (e.key !== 'Tab') return;
		const list = focusables();
		if (!list.length) return;
		const first = list[0];
		const last = list[list.length - 1];
		if (e.shiftKey && document.activeElement === first) {
			e.preventDefault();
			last.focus();
		} else if (!e.shiftKey && document.activeElement === last) {
			e.preventDefault();
			first.focus();
		}
	}

	function onOverlayClick(e) {
		if (!e.target.closest('a, button, .circuit__row, .circuit__sub, .menu-preview, .menu-overlay__foot')) close();
	}

	async function open() {
		if (isOpen) return;
		isOpen = true;
		overlay.hidden = false;
		document.body.classList.add('menu-is-open');
		header.classList.remove('is-hidden');
		toggle.setAttribute('aria-expanded', 'true');
		if (label) label.textContent = i18n.menuClose || 'Chiudi';
		inertTargets.forEach((el) => el.setAttribute('inert', ''));
		document.addEventListener('keydown', onKeydown);
		overlay.addEventListener('click', onOverlayClick);

		const current = items.find((it) => it.classList.contains('is-current')) || items[0];
		drawTraces();
		setActive(current);
		overlay.querySelector('.circuit__link')?.focus({ preventScroll: true });

		if (reducedMotion.matches) {
			overlay.style.opacity = '1';
			return;
		}
		const gsap = await loadGsap();
		if (!isOpen) return;
		const tl = gsap.timeline();
		// il sipario scende, come nelle transizioni tra pagine
		tl.fromTo(overlay, { clipPath: 'inset(0% 0% 100% 0%)' }, { clipPath: 'inset(0% 0% 0% 0%)', duration: 0.42, ease: 'power3.inOut', clearProps: 'clipPath' })
			.fromTo(svg.querySelectorAll('.trace'), { strokeDasharray: 1, strokeDashoffset: 1 }, {
				strokeDashoffset: 0,
				duration: 0.8,
				ease: 'power2.out',
				stagger: 0.05,
				onComplete() {
					svg.querySelectorAll('.trace').forEach((p) => p.style.removeProperty('stroke-dasharray'));
				},
			}, 0.05)
			.fromTo(overlay.querySelectorAll('.circuit__row'), { opacity: 0, x: -24 }, { opacity: 1, x: 0, duration: 0.5, ease: 'power3.out', stagger: 0.05, clearProps: 'transform,opacity' }, 0.12)
			.fromTo([preview, overlay.querySelector('.menu-overlay__foot')], { opacity: 0, y: 12 }, { opacity: 1, y: 0, duration: 0.5, ease: 'power2.out', clearProps: 'transform' }, 0.3);
	}

	async function close() {
		if (!isOpen) return;
		isOpen = false;
		toggle.setAttribute('aria-expanded', 'false');
		if (label) label.textContent = i18n.menuOpen || 'Menu';
		document.removeEventListener('keydown', onKeydown);
		overlay.removeEventListener('click', onOverlayClick);
		inertTargets.forEach((el) => el.removeAttribute('inert'));

		const finish = () => {
			overlay.hidden = true;
			overlay.style.removeProperty('opacity');
			document.body.classList.remove('menu-is-open');
			items.forEach((it) => setFan(it, false));
		};
		toggle.focus({ preventScroll: true });
		if (reducedMotion.matches) {
			finish();
			return;
		}
		const gsap = await loadGsap();
		// e risale
		gsap.fromTo(overlay, { clipPath: 'inset(0% 0% 0% 0%)' }, { clipPath: 'inset(0% 0% 100% 0%)', duration: 0.36, ease: 'power3.inOut', onComplete: () => (finish(), overlay.style.removeProperty('clip-path')) });
	}

	toggle.addEventListener('click', () => (isOpen ? close() : open()));
	window.addEventListener('resize', () => isOpen && drawTraces(), { passive: true });
	desktop.addEventListener('change', () => isOpen && drawTraces());

	// Precarica GSAP al primo segnale di intenzione, così l'apertura è fluida.
	['pointerenter', 'focus'].forEach((ev) => toggle.addEventListener(ev, loadGsap, { once: true }));
}
