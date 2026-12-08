/**
 * Hero della home: decide se caricare la scena Three.js.
 *
 * Resta l'illustrazione SVG statica (già nel markup) se:
 * - la scena è disattivata dal Customizer
 * - l'utente preferisce movimento ridotto
 * - WebGL non è disponibile
 * - il dispositivo è debole (pochi core, poca memoria, risparmio dati)
 *
 * Three.js viene importato solo dopo il load e a browser inattivo,
 * così il titolo e la CTA (LCP) non aspettano il 3D.
 */

const host = document.querySelector('[data-hero-scene]');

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

function shouldRender() {
	if (!host || host.dataset.enabled !== '1') return false;
	if (window.matchMedia('(prefers-reduced-motion: reduce)').matches) return false;
	return hasWebGL() && !isWeakDevice();
}

function boot() {
	if (!shouldRender()) return;
	const simple = window.matchMedia('(max-width: 767px), (pointer: coarse)').matches;
	import('./three/pcb-scene.js')
		.then(({ createPcbScene }) => {
			const scene = createPcbScene(host, { simple });
			if (scene) host.classList.add('is-3d');
		})
		.catch(() => {
			/* fallback statico già visibile */
		});
}

const idle = window.requestIdleCallback || ((cb) => setTimeout(cb, 1200));
const start = () => idle(boot, { timeout: 3000 });

if (document.readyState === 'complete') start();
else window.addEventListener('load', start, { once: true });
