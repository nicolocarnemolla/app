<?php
/**
 * Illustrazione statica della PCB: fallback senza WebGL, con reduced-motion
 * o su dispositivi deboli. È anche ciò che si vede prima che il 3D sia pronto.
 *
 * @package EES
 */

?>
<svg class="hero__fallback" viewBox="0 0 640 640" aria-hidden="true" focusable="false">
	<g class="pcb">
		<rect class="pcb__board" x="70" y="70" width="500" height="500" rx="18"/>
		<g class="pcb__traces">
			<path d="M120 160H250L290 200H420"/><path d="M120 200H230L270 240H330"/>
			<path d="M120 420H200L250 370H330"/><path d="M120 460H230L280 410H330"/>
			<path d="M470 330V250L520 200V120"/><path d="M430 330V280L470 240V120"/>
			<path d="M330 470V520H480"/><path d="M370 470V500L400 530H520"/>
			<path d="M410 400H470L500 430V520"/><path d="M180 260V340"/>
		</g>
		<g class="pcb__pads">
			<circle cx="120" cy="160" r="6"/><circle cx="120" cy="200" r="6"/><circle cx="120" cy="420" r="6"/><circle cx="120" cy="460" r="6"/>
			<circle cx="520" cy="120" r="6"/><circle cx="470" cy="120" r="6"/><circle cx="480" cy="520" r="6"/><circle cx="520" cy="530" r="6"/>
			<circle cx="420" cy="200" r="6"/><circle cx="180" cy="260" r="6"/><circle cx="180" cy="340" r="6"/>
		</g>
		<g class="pcb__chips">
			<rect x="330" y="230" width="140" height="140" rx="8"/>
			<rect x="200" y="470" width="70" height="40" rx="4"/>
			<rect x="150" y="90" width="60" height="30" rx="4"/>
			<rect x="500" y="420" width="40" height="60" rx="4"/>
		</g>
		<g class="pcb__bga">
			<?php
			for ( $r = 0; $r < 5; $r++ ) {
				for ( $c = 0; $c < 5; $c++ ) {
					printf( '<circle cx="%d" cy="%d" r="5"/>', 352 + $c * 24, 252 + $r * 24 );
				}
			}
			?>
		</g>
	</g>
</svg>
