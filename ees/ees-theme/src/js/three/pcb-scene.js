/**
 * Scheda elettronica (PCB) procedurale per l'hero.
 *
 * Tutto è generato in codice: nessun modello da scaricare.
 * - scheda navy con bordo azzurro
 * - tracce blu instanziate (un solo draw call), con pieghe a 45° come un vero layout
 * - componenti SMD come volumi semplici (chip principale, SOIC, passivi) + via
 * - impulsi luminosi che percorrono le tracce (solo desktop)
 * - rotazione lenta, reazione a mouse e scroll; pausa fuori viewport
 */
import {
	AdditiveBlending,
	BoxGeometry,
	BufferAttribute,
	BufferGeometry,
	CanvasTexture,
	Clock,
	Color,
	CylinderGeometry,
	DirectionalLight,
	EdgesGeometry,
	Group,
	HemisphereLight,
	InstancedMesh,
	LineBasicMaterial,
	LineSegments,
	MathUtils,
	Matrix4,
	Mesh,
	MeshBasicMaterial,
	MeshLambertMaterial,
	Object3D,
	PerspectiveCamera,
	Points,
	PointsMaterial,
	Quaternion,
	Scene,
	Vector3,
	WebGLRenderer,
} from 'three';

const BLUE = new Color('#0364fb');
const NAVY = new Color('#00055f');
const SKY = new Color('#8ac8f8');
const WHITE = new Color('#ffffff');

const BOARD_W = 10;
const BOARD_D = 7;
const BOARD_T = 0.14;
const TOP = BOARD_T / 2;

/** Generatore pseudo-casuale con seme: la scheda è sempre la stessa. */
function rng(seed) {
	let s = seed >>> 0;
	return () => {
		s = (s + 0x6d2b79f5) >>> 0;
		let t = s;
		t = Math.imul(t ^ (t >>> 15), t | 1);
		t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
		return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
	};
}

const clampX = (x) => MathUtils.clamp(x, -BOARD_W / 2 + 0.35, BOARD_W / 2 - 0.35);
const clampZ = (z) => MathUtils.clamp(z, -BOARD_D / 2 + 0.35, BOARD_D / 2 - 0.35);

/**
 * Tracce in uscita dai 4 lati del chip principale: tratto dritto,
 * piega a 45°, tratto finale verso il bordo. Restituisce polilinee [x, z].
 */
function buildTraces(rand, chip, perSide) {
	const traces = [];
	const half = chip.size / 2;
	const pitch = chip.size / (perSide + 1);
	const sides = [
		{ n: [0, -1], t: [1, 0] },
		{ n: [0, 1], t: [1, 0] },
		{ n: [-1, 0], t: [0, 1] },
		{ n: [1, 0], t: [0, 1] },
	];
	sides.forEach((side, si) => {
		const bend = si % 2 === 0 ? 1 : -1;
		for (let i = 0; i < perSide; i++) {
			const off = -half + pitch * (i + 1);
			const sx = chip.x + side.n[0] * (half + 0.12) + side.t[0] * off;
			const sz = chip.z + side.n[1] * (half + 0.12) + side.t[1] * off;
			const l1 = 0.35 + (i % 3) * 0.12 + rand() * 0.25;
			const l2 = 0.4 + rand() * 1.1;
			const l3 = 0.6 + rand() * 2.4;
			const dir = (i < perSide / 2 ? -1 : 1) * bend;
			const p1 = [sx + side.n[0] * l1, sz + side.n[1] * l1];
			const p2 = [p1[0] + (side.n[0] + side.t[0] * dir) * l2 * 0.7071, p1[1] + (side.n[1] + side.t[1] * dir) * l2 * 0.7071];
			const p3 = [clampX(p2[0] + side.n[0] * l3), clampZ(p2[1] + side.n[1] * l3)];
			traces.push([[sx, sz], p1, p2, p3]);
		}
	});
	return traces;
}

/** Tracce secondarie tra componenti periferici (a L con piega a 45°). */
function buildLooseTraces(rand, count) {
	const out = [];
	for (let i = 0; i < count; i++) {
		const x = (rand() - 0.5) * (BOARD_W - 1.2);
		const z = (rand() - 0.5) * (BOARD_D - 1.2);
		if (Math.abs(x - 0.6) < 2.2 && Math.abs(z + 0.1) < 2.2) continue; // lontano dal chip
		const horiz = rand() > 0.5;
		const l1 = 0.6 + rand() * 1.4;
		const d = 0.3 + rand() * 0.5;
		const s = rand() > 0.5 ? 1 : -1;
		const p1 = horiz ? [clampX(x + l1), z] : [x, clampZ(z + l1)];
		const p2 = horiz ? [clampX(p1[0] + d), clampZ(z + d * s)] : [clampX(x + d * s), clampZ(p1[1] + d)];
		const p3 = horiz ? [clampX(p2[0] + 0.5 + rand()), p2[1]] : [p2[0], clampZ(p2[1] + 0.5 + rand())];
		out.push([[x, z], p1, p2, p3]);
	}
	return out;
}

function pathLength(pts) {
	let len = 0;
	for (let i = 1; i < pts.length; i++) len += Math.hypot(pts[i][0] - pts[i - 1][0], pts[i][1] - pts[i - 1][1]);
	return len;
}

function pointAt(pts, t, total, out) {
	let target = t * total;
	for (let i = 1; i < pts.length; i++) {
		const a = pts[i - 1];
		const b = pts[i];
		const seg = Math.hypot(b[0] - a[0], b[1] - a[1]);
		if (target <= seg || i === pts.length - 1) {
			const k = seg ? Math.min(target / seg, 1) : 0;
			out.set(a[0] + (b[0] - a[0]) * k, TOP + 0.03, a[1] + (b[1] - a[1]) * k);
			return out;
		}
		target -= seg;
	}
	return out;
}

/** Punto luminoso a bordo netto (niente sfumature radiali). */
function dotTexture() {
	const c = document.createElement('canvas');
	c.width = c.height = 64;
	const ctx = c.getContext('2d');
	ctx.fillStyle = '#ffffff';
	ctx.beginPath();
	ctx.arc(32, 32, 26, 0, Math.PI * 2);
	ctx.fill();
	return new CanvasTexture(c);
}

export function createPcbScene(host, { simple = false } = {}) {
	const rand = rng(1987);
	let renderer;
	try {
		renderer = new WebGLRenderer({ antialias: !simple, alpha: true, powerPreference: 'low-power' });
	} catch {
		return null;
	}
	renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, simple ? 1.25 : 1.75));
	renderer.setClearColor(0x000000, 0);
	renderer.domElement.setAttribute('aria-hidden', 'true');
	renderer.domElement.setAttribute('role', 'presentation');
	host.appendChild(renderer.domElement);

	const scene = new Scene();
	const camera = new PerspectiveCamera(30, 1, 0.1, 100);
	const board = new Group();
	const tilt = new Group();
	tilt.add(board);
	scene.add(tilt);

	scene.add(new HemisphereLight(SKY, NAVY, 1.6));
	const sun = new DirectionalLight(WHITE, 1.2);
	sun.position.set(-4, 8, 6);
	scene.add(sun);

	const disposables = [];
	const track = (o) => (disposables.push(o), o);

	/* --- scheda */
	const boardGeo = track(new BoxGeometry(BOARD_W, BOARD_T, BOARD_D));
	const boardMat = track(new MeshLambertMaterial({ color: NAVY.clone().lerp(BLUE, 0.16) }));
	board.add(new Mesh(boardGeo, boardMat));
	const edges = new LineSegments(track(new EdgesGeometry(boardGeo)), track(new LineBasicMaterial({ color: SKY, transparent: true, opacity: 0.7 })));
	board.add(edges);

	/* --- chip principale */
	const chip = { x: 0.6, z: -0.1, size: 2.1 };
	const chipBody = new Mesh(track(new BoxGeometry(chip.size, 0.24, chip.size)), track(new MeshLambertMaterial({ color: NAVY.clone().multiplyScalar(0.55) })));
	chipBody.position.set(chip.x, TOP + 0.12, chip.z);
	board.add(chipBody);
	const chipMark = new Mesh(track(new CylinderGeometry(0.09, 0.09, 0.01, 20)), track(new MeshBasicMaterial({ color: SKY })));
	chipMark.position.set(chip.x - chip.size / 2 + 0.25, TOP + 0.245, chip.z - chip.size / 2 + 0.25);
	board.add(chipMark);

	/* --- tracce */
	const perSide = simple ? 6 : 12;
	const traces = [...buildTraces(rand, chip, perSide), ...buildLooseTraces(rand, simple ? 10 : 26)];
	const segs = [];
	traces.forEach((pts) => {
		for (let i = 1; i < pts.length; i++) segs.push([pts[i - 1], pts[i]]);
	});

	const unitBox = track(new BoxGeometry(1, 1, 1));
	const traceMesh = new InstancedMesh(unitBox, track(new MeshBasicMaterial({ color: BLUE })), segs.length);
	const m = new Matrix4();
	const q = new Quaternion();
	const up = new Vector3(0, 1, 0);
	const pos = new Vector3();
	const scl = new Vector3();
	segs.forEach(([a, b], i) => {
		const dx = b[0] - a[0];
		const dz = b[1] - a[1];
		const len = Math.hypot(dx, dz) + 0.05;
		q.setFromAxisAngle(up, -Math.atan2(dz, dx));
		pos.set((a[0] + b[0]) / 2, TOP + 0.006, (a[1] + b[1]) / 2);
		scl.set(len, 0.012, 0.05);
		traceMesh.setMatrixAt(i, m.compose(pos, q, scl));
	});
	board.add(traceMesh);

	/* --- pin del chip, via e pad */
	const pinCount = perSide * 4;
	const pins = new InstancedMesh(unitBox, track(new MeshLambertMaterial({ color: SKY })), pinCount);
	traces.slice(0, pinCount).forEach((pts, i) => {
		const [sx, sz] = pts[0];
		const horizontal = Math.abs(sz - chip.z) < chip.size / 2;
		pos.set(sx, TOP + 0.04, sz);
		scl.set(horizontal ? 0.26 : 0.07, 0.06, horizontal ? 0.07 : 0.26);
		pins.setMatrixAt(i, m.compose(pos, q.identity(), scl));
	});
	board.add(pins);

	const viaGeo = track(new CylinderGeometry(0.075, 0.075, 0.03, 14));
	const vias = new InstancedMesh(viaGeo, track(new MeshBasicMaterial({ color: SKY })), traces.length);
	traces.forEach((pts, i) => {
		const end = pts[pts.length - 1];
		pos.set(end[0], TOP + 0.015, end[1]);
		vias.setMatrixAt(i, m.compose(pos, q.identity(), scl.set(1, 1, 1)));
	});
	board.add(vias);

	/* --- componenti SMD: SOIC con pin e passivi con terminali */
	const bodyMat = track(new MeshLambertMaterial({ color: NAVY.clone().multiplyScalar(0.6) }));
	const metalMat = track(new MeshLambertMaterial({ color: SKY }));
	const soics = [
		[-3.2, -1.9, 0],
		[-3.4, 1.6, Math.PI / 2],
		[3.6, 2.2, 0],
		[3.9, -2.1, Math.PI / 2],
	];
	const soicBodies = new InstancedMesh(unitBox, bodyMat, soics.length);
	const soicPins = new InstancedMesh(unitBox, metalMat, soics.length * 8);
	const tmp = new Object3D();
	soics.forEach(([x, z, r], i) => {
		tmp.position.set(x, TOP + 0.09, z);
		tmp.rotation.set(0, r, 0);
		tmp.scale.set(1.1, 0.16, 0.6);
		tmp.updateMatrix();
		soicBodies.setMatrixAt(i, tmp.matrix);
		for (let k = 0; k < 8; k++) {
			const side = k < 4 ? -1 : 1;
			const off = -0.42 + (k % 4) * 0.28;
			const local = new Vector3(off, 0, side * 0.38).applyAxisAngle(up, r);
			tmp.position.set(x + local.x, TOP + 0.03, z + local.z);
			tmp.scale.set(0.08, 0.05, 0.2);
			tmp.updateMatrix();
			soicPins.setMatrixAt(i * 8 + k, tmp.matrix);
		}
	});
	board.add(soicBodies, soicPins);

	const passiveCount = simple ? 18 : 42;
	const passives = new InstancedMesh(unitBox, bodyMat, passiveCount);
	const caps = new InstancedMesh(unitBox, metalMat, passiveCount * 2);
	let placed = 0;
	for (let tries = 0; placed < passiveCount && tries < 400; tries++) {
		const x = (rand() - 0.5) * (BOARD_W - 1);
		const z = (rand() - 0.5) * (BOARD_D - 1);
		if (Math.abs(x - chip.x) < 1.6 && Math.abs(z - chip.z) < 1.6) continue;
		const r = rand() > 0.5 ? 0 : Math.PI / 2;
		tmp.position.set(x, TOP + 0.05, z);
		tmp.rotation.set(0, r, 0);
		tmp.scale.set(0.26, 0.09, 0.15);
		tmp.updateMatrix();
		passives.setMatrixAt(placed, tmp.matrix);
		[-1, 1].forEach((s, k) => {
			const local = new Vector3(s * 0.15, 0, 0).applyAxisAngle(up, r);
			tmp.position.set(x + local.x, TOP + 0.05, z + local.z);
			tmp.scale.set(0.07, 0.1, 0.16);
			tmp.updateMatrix();
			caps.setMatrixAt(placed * 2 + k, tmp.matrix);
		});
		placed++;
	}
	passives.count = placed;
	caps.count = placed * 2;
	board.add(passives, caps);

	/* --- impulsi lungo le tracce (desktop) */
	let pulses = null;
	const pulseData = [];
	if (!simple) {
		const n = 28;
		const geo = track(new BufferGeometry());
		geo.setAttribute('position', new BufferAttribute(new Float32Array(n * 3), 3));
		const tex = track(dotTexture());
		const mat = track(new PointsMaterial({ color: WHITE, size: 0.16, map: tex, transparent: true, alphaTest: 0.4, blending: AdditiveBlending, depthWrite: false }));
		pulses = new Points(geo, mat);
		for (let i = 0; i < n; i++) {
			const pts = traces[Math.floor(rand() * traces.length)];
			pulseData.push({ pts, len: pathLength(pts), t: rand(), speed: 0.12 + rand() * 0.22, dir: i < n * 0.65 ? 1 : -1 });
		}
		board.add(pulses);
	}

	/* --- layout, interazione, loop */
	board.rotation.y = -0.5;
	tilt.rotation.x = 0.08;

	const target = { x: 0, y: 0 };
	const current = { x: 0, y: 0 };
	let scrollP = 0;
	let visible = true;
	let raf = 0;
	const clock = new Clock();
	const v = new Vector3();

	function resize() {
		const w = host.clientWidth;
		const h = host.clientHeight;
		if (!w || !h) return;
		renderer.setSize(w, h, false);
		camera.aspect = w / h;
		// Desktop: la scheda sta per intero nella colonna destra, così non passa mai sotto il titolo.
		// Mobile/tablet: più vicina, fa da sfondo attenuato (vedi CSS).
		const desktop = window.innerWidth >= 1024;
		const dist = desktop ? 21 : 15;
		camera.position.set(0, dist * 0.7, dist * 0.72);
		camera.lookAt(0, -0.4, 0);
		camera.updateProjectionMatrix();
	}

	function onPointer(e) {
		target.x = (e.clientX / window.innerWidth - 0.5) * 2;
		target.y = (e.clientY / window.innerHeight - 0.5) * 2;
	}

	function onScroll() {
		const rect = host.getBoundingClientRect();
		scrollP = MathUtils.clamp(-rect.top / Math.max(rect.height, 1), 0, 1);
	}

	let last = 0;
	function frame(now) {
		raf = requestAnimationFrame(frame);
		if (simple && now - last < 32) return; // ~30 fps su mobile
		last = now;
		const dt = Math.min(clock.getDelta(), 0.05);

		current.x += (target.x - current.x) * 0.05;
		current.y += (target.y - current.y) * 0.05;

		board.rotation.y += dt * 0.06;
		tilt.rotation.x = 0.08 + current.y * 0.12 + scrollP * 0.55;
		tilt.rotation.z = -current.x * 0.08;
		tilt.position.y = -scrollP * 1.2;

		if (pulses) {
			const arr = pulses.geometry.attributes.position.array;
			pulseData.forEach((p, i) => {
				p.t += (dt * p.speed * p.dir) / Math.max(p.len * 0.25, 0.4);
				if (p.t > 1) p.t -= 1;
				if (p.t < 0) p.t += 1;
				pointAt(p.pts, p.t, p.len, v);
				arr[i * 3] = v.x;
				arr[i * 3 + 1] = v.y;
				arr[i * 3 + 2] = v.z;
			});
			pulses.geometry.attributes.position.needsUpdate = true;
		}
		renderer.render(scene, camera);
	}

	function play() {
		if (!raf && visible && !document.hidden) {
			clock.getDelta();
			raf = requestAnimationFrame(frame);
		}
	}

	function pause() {
		cancelAnimationFrame(raf);
		raf = 0;
	}

	const ro = new ResizeObserver(resize);
	ro.observe(host);
	const io = new IntersectionObserver(([entry]) => {
		visible = entry.isIntersecting;
		visible ? play() : pause();
	});
	io.observe(host);
	const onVisibility = () => (document.hidden ? pause() : play());
	document.addEventListener('visibilitychange', onVisibility);
	if (!simple) window.addEventListener('pointermove', onPointer, { passive: true });
	window.addEventListener('scroll', onScroll, { passive: true });

	resize();
	onScroll();
	renderer.render(scene, camera);
	play();

	return {
		destroy() {
			pause();
			ro.disconnect();
			io.disconnect();
			document.removeEventListener('visibilitychange', onVisibility);
			window.removeEventListener('pointermove', onPointer);
			window.removeEventListener('scroll', onScroll);
			disposables.forEach((d) => d.dispose && d.dispose());
			renderer.dispose();
			renderer.domElement.remove();
		},
	};
}
