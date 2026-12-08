/**
 * Header sticky: si nasconde scorrendo in giù, riappare risalendo.
 * La CTA "Richiedi un preventivo" non viene mai nascosta (vedi CSS).
 */
export function initHeader() {
	const header = document.querySelector('[data-header]');
	if (!header) return;

	let lastY = window.scrollY;
	let ticking = false;
	const threshold = 8;

	const update = () => {
		const y = window.scrollY;
		const menuOpen = document.body.classList.contains('menu-is-open');
		header.classList.toggle('is-scrolled', y > 10);

		if (!menuOpen && Math.abs(y - lastY) > threshold) {
			const goingDown = y > lastY && y > 160;
			header.classList.toggle('is-hidden', goingDown);
			lastY = y;
		}
		ticking = false;
	};

	window.addEventListener(
		'scroll',
		() => {
			if (!ticking) {
				window.requestAnimationFrame(update);
				ticking = true;
			}
		},
		{ passive: true }
	);

	// Se un elemento dell'header riceve il focus da tastiera, l'header riappare.
	header.addEventListener('focusin', () => header.classList.remove('is-hidden'));
	update();
}
