/**
 * Viewer della scheda reale in stile CAM/ODB++ (Three.js).
 *
 * Dati: assets/pcb/board.json + due texture "channel packed" generate da
 * tools/pcb/build-pcb.mjs (vedi lì il significato dei canali).
 *
 * Coordinate: la scheda è in mm, origine in alto a sinistra, y verso il basso.
 * In scena: X = x - W/2, Z = y - H/2, Y = altezza.
 *
 * Il movimento è volutamente contenuto: oscillazione lenta entro ±10°, parallax
 * leggero del mouse, inclinazione legata allo scroll. Niente rotazione libera.
 */
import {
	BufferGeometry,
	CircleGeometry,
	Color,
	ColorManagement,
	EdgesGeometry,
	ExtrudeGeometry,
	Float32BufferAttribute,
	Group,
	LinearSRGBColorSpace,
	LineBasicMaterial,
	LineSegments,
	Mesh,
	MeshBasicMaterial,
	NoColorSpace,
	PerspectiveCamera,
	Plane,
	Raycaster,
	RingGeometry,
	Scene,
	Shape,
	ShapeGeometry,
	ShaderMaterial,
	TextureLoader,
	Vector2,
	Vector3,
	WebGLRenderer,
} from 'three';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';

// Colori del brand usati "così come sono": niente conversione sRGB → lineare.
ColorManagement.enabled = false;

const NAVY = 0x00055f;
const BLUE = 0x0364fb;
const SKY = 0x8ac8f8;
const WHITE = 0xffffff;
const TOP_FACE = 0x03167b; // navy con velo di blu al 18%: lato superiore dei componenti

const DEG = Math.PI / 180;
const GAP = 11; // mm tra un layer e l'altro a scheda esplosa
const ORDER = ['components', 'silk', 'mask', 'fcu', 'drill', 'core', 'bcu']; // dall'alto

const fmt = new Intl.NumberFormat('it-IT', { minimumFractionDigits: 2, maximumFractionDigits: 2 });
const clamp = (v, a, b) => Math.min(b, Math.max(a, v));
const lerp = (a, b, t) => a + (b - a) * t;

/* ------------------------------------------------------------------ shader dei layer */

const vert = /* glsl */ `
varying vec2 vUv;
void main() {
	vUv = uv;
	gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0);
}`;

// Ogni layer legge uno o più canali delle due texture; "invert" serve alla
// solder mask (il Gerber descrive le aperture, noi disegniamo la lastra).
const frag = /* glsl */ `
uniform sampler2D tA;
uniform sampler2D tB;
uniform vec3 selA;
uniform vec3 selB;
uniform vec3 color;
uniform float alpha;
uniform float invert;
varying vec2 vUv;
void main() {
	vec3 a = texture2D(tA, vUv).rgb * selA;
	vec3 b = texture2D(tB, vUv).rgb * selB;
	float m = max(max(max(a.r, a.g), a.b), max(max(b.r, b.g), b.b));
	m = mix(m, 1.0 - m * 0.92, invert);
	float o = m * alpha;
	if (o < 0.004) discard;
	gl_FragColor = vec4(color, o);
}`;

function layerMaterial(tex, { color, selA = [0, 0, 0], selB = [0, 0, 0], alpha = 1, invert = 0 }) {
	return new ShaderMaterial({
		vertexShader: vert,
		fragmentShader: frag,
		transparent: true,
		depthWrite: false,
		uniforms: {
			tA: { value: tex.a },
			tB: { value: tex.b },
			selA: { value: new Vector3(...selA) },
			selB: { value: new Vector3(...selB) },
			color: { value: new Color(color) },
			alpha: { value: alpha },
			invert: { value: invert },
		},
	});
}

/* ------------------------------------------------------------------ geometrie */

function boardShape(outline, W, H) {
	const s = new Shape();
	outline.forEach(([x, y], i) => (i ? s.lineTo(x - W / 2, H / 2 - y) : s.moveTo(x - W / 2, H / 2 - y)));
	s.closePath();
	return s;
}

/** Piano orizzontale della scheda con UV in coordinate scheda (u = x/W, v = 1 - y/H). */
function planeGeometry(shape, W, H) {
	const g = new ShapeGeometry(shape, 8);
	const p = g.attributes.position;
	const uv = new Float32Array(p.count * 2);
	for (let i = 0; i < p.count; i++) {
		uv[i * 2] = (p.getX(i) + W / 2) / W;
		uv[i * 2 + 1] = 0.5 + p.getY(i) / H;
	}
	g.setAttribute('uv', new Float32BufferAttribute(uv, 2));
	g.rotateX(-Math.PI / 2);
	return g;
}

function polyShape(pts, W, H) {
	const s = new Shape();
	pts.forEach(([x, y], i) => (i ? s.lineTo(x - W / 2, H / 2 - y) : s.moveTo(x - W / 2, H / 2 - y)));
	s.closePath();
	return s;
}

/** Corpo estruso all'altezza reale; il lato superiore leggermente più chiaro. */
function bodyGeometry(c, W, H) {
	const g = new ExtrudeGeometry(polyShape(c.body, W, H), { depth: c.z, bevelEnabled: false, curveSegments: 4 });
	g.rotateX(-Math.PI / 2);
	const n = g.attributes.normal;
	const col = new Float32Array(n.count * 3);
	const top = new Color(TOP_FACE);
	const side = new Color(NAVY);
	for (let i = 0; i < n.count; i++) (n.getY(i) > 0.5 ? top : side).toArray(col, i * 3);
	g.setAttribute('color', new Float32BufferAttribute(col, 3));
	g.deleteAttribute('uv');
	return g;
}

function lines(segments) {
	const g = new BufferGeometry();
	g.setAttribute('position', new Float32BufferAttribute(segments, 3));
	return g;
}

/* ------------------------------------------------------------------ viewer */

/**
 * @param {object} o
 * @param {HTMLElement} o.host        contenitore del canvas
 * @param {string} o.base             URL della cartella assets/pcb/
 * @param {Map<string, HTMLElement>} o.labels  etichette DOM dei layer
 * @param {HTMLElement} [o.rulers]    contenitore delle quote dei righelli
 * @param {HTMLElement} [o.coords]    lettura X/Y del cursore
 * @param {HTMLElement} [o.pick]      nome del componente sotto il cursore
 */
export async function createPcbViewer({ host, base, labels, rulers, coords, pick }) {
	const data = await fetch(base + 'board.json').then((r) => {
		if (!r.ok) throw new Error('board.json');
		return r.json();
	});
	const [W, H] = data.size;
	const T = data.thickness;

	const renderer = new WebGLRenderer({ antialias: true, alpha: true, powerPreference: 'low-power' });
	renderer.outputColorSpace = LinearSRGBColorSpace;
	renderer.setClearColor(0x000000, 0);
	const canvas = renderer.domElement;

	// Texture: versione piccola se il canvas non la richiede.
	const size = () => host.getBoundingClientRect();
	const dpr = Math.min(window.devicePixelRatio || 1, 2);
	const set = size().width * dpr > 1100 ? data.textures.lg : data.textures.sm;
	const loader = new TextureLoader();
	const load = (f) =>
		loader.loadAsync(base + f).then((t) => {
			t.colorSpace = NoColorSpace;
			t.anisotropy = Math.min(8, renderer.capabilities.getMaxAnisotropy());
			return t;
		});
	const tex = { a: await load(set.a), b: await load(set.b) };

	const scene = new Scene();
	const camera = new PerspectiveCamera(20, 1, 1, 2000);
	const root = new Group(); // ruota (yaw) attorno al centro della scheda
	scene.add(root);

	const shape = boardShape(data.outline, W, H);
	const plane = planeGeometry(shape, W, H);
	const outlineSegs = [];
	data.outline.forEach(([x, y], i) => {
		const [x2, y2] = data.outline[(i + 1) % data.outline.length];
		outlineSegs.push(x - W / 2, 0, y - H / 2, x2 - W / 2, 0, y2 - H / 2);
	});
	const outlineGeo = lines(outlineSegs);

	/* ---------------- layer */

	const layers = {};
	const mats = []; // { mat, uniform|prop, base, layer }
	const addLayer = (id, y, order) => {
		const g = new Group();
		g.userData = { base: y, emph: 1, target: 1, order };
		root.add(g);
		layers[id] = g;
		return g;
	};
	const track = (layer, mat, base, key = 'opacity') => {
		mats.push({ layer, mat, base, key });
		return mat;
	};
	const addPlane = (layer, mat, order) => {
		const m = new Mesh(plane, mat);
		m.renderOrder = order;
		layer.add(m);
		return m;
	};
	const addOutline = (layer, opacity, order) => {
		const l = new LineSegments(outlineGeo, track(layer, new LineBasicMaterial({ color: SKY, transparent: true, opacity, depthWrite: false }), opacity));
		l.renderOrder = order;
		layer.add(l);
	};
	const shaderLayer = (layer, opts, order) => {
		const mat = layerMaterial(tex, opts);
		mats.push({ layer, mat, base: opts.alpha, key: 'alpha' });
		return addPlane(layer, mat, order);
	};

	// Rame bottom (azzurro al 35%)
	const bcu = addLayer('bcu', 0, 6);
	shaderLayer(bcu, { color: SKY, selB: [0, 1, 0], alpha: 0.35 }, 1);
	addOutline(bcu, 0.35, 1);

	// Dielettrico: lastra FR-4 traslucida + i due layer interni in trasparenza
	const core = addLayer('core', 0.045, 5);
	const slabGeo = new ExtrudeGeometry(shape, { depth: T - 0.09, bevelEnabled: false, curveSegments: 8 });
	slabGeo.rotateX(-Math.PI / 2);
	const slab = new Mesh(slabGeo, track(core, new MeshBasicMaterial({ color: NAVY, transparent: true, opacity: 0.62, depthWrite: false }), 0.62));
	slab.renderOrder = 2;
	core.add(slab);
	const slabEdges = new LineSegments(new EdgesGeometry(slabGeo, 25), track(core, new LineBasicMaterial({ color: SKY, transparent: true, opacity: 0.55, depthWrite: false }), 0.55));
	slabEdges.renderOrder = 3;
	core.add(slabEdges);
	const inner = shaderLayer(core, { color: BLUE, selB: [0, 0, 1], alpha: 0.32 }, 3);
	inner.position.y = T - 0.09 + 0.002;

	// Forature: anello azzurro + foro navy
	const drill = addLayer('drill', T + 0.006, 4);
	{
		const rings = [];
		const holes = [];
		for (const d of data.drills) {
			const x = (d.x2 !== undefined ? (d.x + d.x2) / 2 : d.x) - W / 2;
			const z = (d.y2 !== undefined ? (d.y + d.y2) / 2 : d.y) - H / 2;
			const r = d.d / 2;
			const ring = new RingGeometry(r, r + 0.13, 20);
			const hole = new CircleGeometry(r, 20);
			for (const g of [ring, hole]) {
				g.rotateX(-Math.PI / 2);
				g.translate(x, 0, z);
				g.deleteAttribute('uv');
				g.deleteAttribute('normal');
			}
			rings.push(ring);
			holes.push(hole);
		}
		const h = new Mesh(mergeGeometries(holes), track(drill, new MeshBasicMaterial({ color: NAVY, transparent: true, opacity: 1, depthWrite: false }), 1));
		const r = new Mesh(mergeGeometries(rings), track(drill, new MeshBasicMaterial({ color: SKY, transparent: true, opacity: 0.95, depthWrite: false }), 0.95));
		h.renderOrder = 9;
		r.renderOrder = 10;
		drill.add(h, r);
		[...rings, ...holes].forEach((g) => g.dispose());
	}

	// Rame top: tracce e pad pieni, piani al 38%
	const fcu = addLayer('fcu', T - 0.045, 3);
	shaderLayer(fcu, { color: BLUE, selA: [1, 0.38, 0], alpha: 1 }, 4);
	addOutline(fcu, 0.3, 4);

	// Solder mask: lastra azzurra traslucida con le aperture sui pad
	const mask = addLayer('mask', T - 0.01, 2);
	shaderLayer(mask, { color: SKY, selB: [1, 0, 0], alpha: 0.16, invert: 1 }, 5);
	addOutline(mask, 0.3, 5);

	// Serigrafia
	const silk = addLayer('silk', T + 0.003, 1);
	shaderLayer(silk, { color: WHITE, selA: [0, 0, 1], alpha: 1 }, 7);
	addOutline(silk, 0.2, 7);

	// Componenti: corpi estrusi alle altezze dell'ODB++, pin azzurri, spigoli azzurri
	const comps = addLayer('components', T + 0.004, 0);
	const bodyGeos = data.components.map((c) => bodyGeometry(c, W, H));
	{
		const bodies = new Mesh(mergeGeometries(bodyGeos), track(comps, new MeshBasicMaterial({ vertexColors: true, transparent: true, opacity: 1 }), 1));
		bodies.renderOrder = 8;
		const edges = new LineSegments(
			mergeGeometries(bodyGeos.map((g) => new EdgesGeometry(g, 30))),
			track(comps, new LineBasicMaterial({ color: SKY, transparent: true, opacity: 0.75 }), 0.75)
		);
		edges.renderOrder = 8;
		const pinGeos = data.components.flatMap((c) =>
			c.pins.map((p) => {
				const g = new ShapeGeometry(polyShape(p, W, H));
				g.rotateX(-Math.PI / 2);
				g.translate(0, 0.02, 0);
				g.deleteAttribute('uv');
				g.deleteAttribute('normal');
				return g;
			})
		);
		const pins = new Mesh(mergeGeometries(pinGeos), track(comps, new MeshBasicMaterial({ color: SKY, transparent: true, opacity: 0.85 }), 0.85));
		pins.renderOrder = 8;
		comps.add(pins, bodies, edges);
		pinGeos.forEach((g) => g.dispose());
	}
	const hover = new LineSegments(new BufferGeometry(), new LineBasicMaterial({ color: WHITE }));
	hover.renderOrder = 11;
	hover.visible = false;
	comps.add(hover);

	/* ---------------- griglia mm e righelli (fissi, sotto lo stack) */

	const grid = new Group();
	grid.position.y = -0.3;
	root.add(grid);
	{
		const m = 6;
		const minor = [];
		const major = [];
		for (let x = -m; x <= Math.ceil(W) + m; x++) (x % 10 === 0 ? major : minor).push(x - W / 2, 0, -m - H / 2, x - W / 2, 0, H / 2 + m);
		for (let y = -m; y <= Math.ceil(H) + m; y++) (y % 10 === 0 ? major : minor).push(-m - W / 2, 0, y - H / 2, W / 2 + m, 0, y - H / 2);
		grid.add(new LineSegments(lines(minor), new LineBasicMaterial({ color: SKY, transparent: true, opacity: 0.07, depthWrite: false })));
		grid.add(new LineSegments(lines(major), new LineBasicMaterial({ color: SKY, transparent: true, opacity: 0.18, depthWrite: false })));

		// Righelli sul bordo superiore e sinistro, tacche ogni 1/5/10 mm
		const r = [];
		const off = 3;
		r.push(-W / 2, 0, -H / 2 - off, W / 2, 0, -H / 2 - off);
		r.push(-W / 2 - off, 0, -H / 2, -W / 2 - off, 0, H / 2);
		for (let x = 0; x <= W; x++) {
			const l = x % 10 === 0 ? 1.8 : x % 5 === 0 ? 1.1 : 0.6;
			r.push(x - W / 2, 0, -H / 2 - off, x - W / 2, 0, -H / 2 - off - l);
		}
		for (let y = 0; y <= H; y++) {
			const l = y % 10 === 0 ? 1.8 : y % 5 === 0 ? 1.1 : 0.6;
			r.push(-W / 2 - off, 0, y - H / 2, -W / 2 - off - l, 0, y - H / 2);
		}
		grid.add(new LineSegments(lines(r), new LineBasicMaterial({ color: SKY, transparent: true, opacity: 0.6, depthWrite: false })));
	}
	const rulerMarks = [];
	if (rulers) {
		rulers.textContent = '';
		const mark = (text, pos) => {
			const el = document.createElement('span');
			el.className = 'pcb-ruler';
			el.textContent = text;
			rulers.append(el);
			rulerMarks.push({ el, pos });
		};
		for (let x = 0; x <= W; x += 10) mark(String(x), new Vector3(x - W / 2, 0, -H / 2 - 6.2));
		for (let y = 10; y <= H; y += 10) mark(String(y), new Vector3(-W / 2 - 6.4, 0, y - H / 2));
		mark('mm', new Vector3(W / 2 + 4, 0, -H / 2 - 6.2));
	}

	/* ---------------- stato */

	const state = {
		explode: 0,
		explodeTarget: 0,
		tilt: 0,
		tiltTarget: 0,
		mouse: new Vector2(),
		mouseTarget: new Vector2(),
		active: null,
		dist: 220,
		shiftX: 0,
		shiftY: 0,
		running: false,
		visible: true,
		t0: performance.now(),
	};

	host.append(canvas);

	const resize = () => {
		const r = size();
		if (!r.width || !r.height) return;
		renderer.setPixelRatio(dpr);
		renderer.setSize(r.width, r.height, false);
		camera.aspect = r.width / r.height;
		camera.updateProjectionMatrix();
	};
	resize();
	const ro = new ResizeObserver(resize);
	ro.observe(host);

	/* ---------------- inquadratura: tutta la scheda (anche esplosa) dentro un riquadro */

	const corners = [];
	const v = new Vector3();
	const frame = (pitch, yaw) => {
		const top = T + 7 + state.explode * GAP * 6;
		corners.length = 0;
		for (const x of [-W / 2 - 6, W / 2 + 1]) for (const z of [-H / 2 - 6, H / 2 + 1]) for (const y of [0, top]) corners.push(new Vector3(x, y, z));
		const target = new Vector3(0, top * 0.42, 0);
		// Riquadro utile in NDC: lascia spazio a sinistra alle etichette, sopra all'header, sotto alla legenda.
		const box = { x0: lerp(-0.86, -0.3, state.explode), x1: 0.96, y0: -0.58, y1: 0.66 };
		let d = state.dist;
		let ndc = null;
		camera.clearViewOffset();
		for (let k = 0; k < 3; k++) {
			camera.position.set(Math.sin(yaw) * Math.cos(pitch) * d, Math.sin(pitch) * d, Math.cos(yaw) * Math.cos(pitch) * d).add(target);
			camera.lookAt(target);
			camera.updateMatrixWorld();
			ndc = { x0: 1e9, x1: -1e9, y0: 1e9, y1: -1e9 };
			for (const c of corners) {
				v.copy(c).project(camera);
				ndc.x0 = Math.min(ndc.x0, v.x);
				ndc.x1 = Math.max(ndc.x1, v.x);
				ndc.y0 = Math.min(ndc.y0, v.y);
				ndc.y1 = Math.max(ndc.y1, v.y);
			}
			const s = Math.max((ndc.x1 - ndc.x0) / (box.x1 - box.x0), (ndc.y1 - ndc.y0) / (box.y1 - box.y0));
			d *= s;
		}
		const cx = (ndc.x0 + ndc.x1) / 2;
		const cy = (ndc.y0 + ndc.y1) / 2;
		return { d, sx: (box.x0 + box.x1) / 2 - cx, sy: (box.y0 + box.y1) / 2 - cy };
	};

	/* ---------------- puntatore: coordinate e componente sotto il cursore */

	const ray = new Raycaster();
	const ndcPt = new Vector2();
	const hit = new Vector3();
	const surf = new Plane();
	let hovered = null;
	let pointerIn = false;

	const bboxes = data.components.map((c) => {
		const xs = c.body.map((p) => p[0]);
		const ys = c.body.map((p) => p[1]);
		const b = [Math.min(...xs), Math.min(...ys), Math.max(...xs), Math.max(...ys)];
		return { c, b, area: (b[2] - b[0]) * (b[3] - b[1]) };
	});

	const setHover = (i) => {
		if (i === hovered) return;
		hovered = i;
		hover.geometry.dispose();
		if (i === null) {
			hover.visible = false;
			if (pick) pick.textContent = '';
			return;
		}
		hover.geometry = new EdgesGeometry(bodyGeos[i], 30);
		hover.visible = true;
		const c = data.components[i];
		if (pick) pick.textContent = `${c.ref} · ${c.label} · h ${fmt.format(c.z)} mm`;
	};

	const onMove = (e) => {
		const r = canvas.getBoundingClientRect();
		const nx = ((e.clientX - r.left) / r.width) * 2 - 1;
		const ny = -((e.clientY - r.top) / r.height) * 2 + 1;
		state.mouseTarget.set(nx, ny);
		pointerIn = true;
		ndcPt.set(nx, ny);
	};
	const onLeave = () => {
		pointerIn = false;
		state.mouseTarget.set(0, 0);
		setHover(null);
		if (coords) coords.innerHTML = 'X <b>—</b> Y <b>—</b> mm';
	};

	const probe = () => {
		if (!pointerIn) return;
		ray.setFromCamera(ndcPt, camera);
		// piano della superficie top nella posizione attuale (anche a scheda esplosa)
		const y = layers.silk.position.y;
		surf.set(new Vector3(0, 1, 0), -y).applyMatrix4(root.matrixWorld);
		if (!ray.ray.intersectPlane(surf, hit)) return;
		root.worldToLocal(hit);
		const bx = hit.x + W / 2;
		const by = hit.z + H / 2;
		const inside = bx > -8 && bx < W + 8 && by > -8 && by < H + 8;
		if (coords) coords.innerHTML = inside ? `X <b>${fmt.format(bx)}</b> Y <b>${fmt.format(by)}</b> mm` : 'X <b>—</b> Y <b>—</b> mm';
		let best = null;
		if (layers.components.visible && state.explode < 0.5) {
			for (let i = 0; i < bboxes.length; i++) {
				const { b, area } = bboxes[i];
				if (bx >= b[0] && bx <= b[2] && by >= b[1] && by <= b[3] && (best === null || area < bboxes[best].area)) best = i;
			}
		}
		setHover(best);
	};

	host.addEventListener('pointermove', onMove);
	host.addEventListener('pointerleave', onLeave);

	/* ---------------- etichette dei layer */

	const placeLabels = (alpha) => {
		const r = size();
		for (const id of ORDER) {
			const el = labels?.get(id);
			if (!el) continue;
			const g = layers[id];
			const on = g.visible && alpha > 0.01;
			el.style.opacity = on ? String(alpha) : '0';
			el.classList.toggle('is-active', Boolean(state.active?.includes(id)));
			if (!on) continue;
			// angolo più a sinistra sullo schermo del piano del layer
			let best = null;
			for (const [x, z] of [[-W / 2, -H / 2], [-W / 2, H / 2], [W / 2, H / 2], [W / 2, -H / 2]]) {
				v.set(x, g.position.y, z).applyMatrix4(root.matrixWorld).project(camera);
				if (!best || v.x < best.x) best = v.clone();
			}
			const px = ((best.x + 1) / 2) * r.width;
			const py = ((1 - best.y) / 2) * r.height;
			el.style.transform = `translate(${px.toFixed(1)}px, ${py.toFixed(1)}px)`;
		}
	};

	const placeRulers = (alpha) => {
		if (!rulerMarks.length) return;
		const r = size();
		for (const { el, pos } of rulerMarks) {
			v.copy(pos).add(grid.position).applyMatrix4(root.matrixWorld).project(camera);
			el.style.transform = `translate(${(((v.x + 1) / 2) * r.width).toFixed(1)}px, ${(((1 - v.y) / 2) * r.height).toFixed(1)}px)`;
			el.style.opacity = String(alpha);
		}
	};

	/* ---------------- ciclo */

	let last = performance.now();
	const tick = (now) => {
		const t = (now - state.t0) / 1000;
		// smorzamenti indipendenti dal frame rate
		const dt = Math.min(0.25, (now - last) / 1000);
		last = now;
		const k = (r) => 1 - Math.pow(1 - r, dt * 60);
		state.explode = lerp(state.explode, state.explodeTarget, k(0.12));
		state.tilt = lerp(state.tilt, state.tiltTarget, k(0.1));
		state.mouse.lerp(state.mouseTarget, k(0.06));
		const p = state.explode;

		// posizione dei layer: dal basso verso l'alto, distanziati di GAP
		ORDER.forEach((id, i) => {
			const g = layers[id];
			g.position.y = g.userData.base + p * GAP * (ORDER.length - 1 - i);
			// in evidenza: i layer tenui (mask, dielettrico, rame bottom) diventano più leggibili
			g.userData.target = !state.active ? 1 : state.active.includes(id) ? 1.7 : 0.2;
			g.userData.emph = lerp(g.userData.emph, g.userData.target, k(0.1));
		});
		for (const { layer, mat, base, key } of mats) {
			const val = Math.min(1, base * layer.userData.emph);
			if (key === 'alpha') mat.uniforms.alpha.value = val;
			else mat.opacity = val;
		}

		// camera: oscillazione lenta ±10°, parallax del mouse, inclinazione con lo scroll
		const yaw = clamp(-14 * DEG + Math.sin(t * 0.16) * 7 * DEG + state.mouse.x * 3 * DEG, -24 * DEG, -4 * DEG);
		const pitch = lerp(62, 46, state.tilt) * DEG - p * 16 * DEG + state.mouse.y * 2 * DEG;
		const f = frame(pitch, yaw);
		state.dist = f.d;
		state.shiftX = lerp(state.shiftX, f.sx, k(0.2));
		state.shiftY = lerp(state.shiftY, f.sy, k(0.2));
		const r = size();
		camera.setViewOffset(r.width, r.height, (-state.shiftX * r.width) / 2, (state.shiftY * r.height) / 2, r.width, r.height);
		camera.updateMatrixWorld();

		renderer.render(scene, camera);
		probe();
		placeLabels(clamp((p - 0.35) / 0.4, 0, 1));
		placeRulers(clamp(1 - p * 2.5, 0, 1));
	};

	const loop = () => {
		const run = state.visible && !document.hidden;
		if (run === state.running) return;
		state.running = run;
		renderer.setAnimationLoop(run ? tick : null);
	};
	const io = new IntersectionObserver(([e]) => {
		state.visible = e.isIntersecting;
		loop();
	});
	io.observe(host);
	document.addEventListener('visibilitychange', loop);
	loop();
	tick(performance.now());

	return {
		canvas,
		/** 0 = scheda assemblata, 1 = layer separati */
		setExplode(p) {
			state.explodeTarget = clamp(p, 0, 1);
		},
		/** 0..1: inclinazione legata allo scroll dell'hero */
		setTilt(t) {
			state.tiltTarget = clamp(t, 0, 1);
		},
		/** layer in evidenza (array di id) o null per tutti */
		setActive(ids) {
			state.active = ids && ids.length ? ids : null;
		},
		setVisible(id, on) {
			if (layers[id]) layers[id].visible = on;
			if (id === 'components' && !on) setHover(null);
		},
		destroy() {
			renderer.setAnimationLoop(null);
			io.disconnect();
			ro.disconnect();
			document.removeEventListener('visibilitychange', loop);
			host.removeEventListener('pointermove', onMove);
			host.removeEventListener('pointerleave', onLeave);
			renderer.dispose();
			canvas.remove();
		},
	};
}
