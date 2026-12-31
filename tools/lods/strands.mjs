// Levels for fur and grass: far off, blades are thinner than a pixel and simplifying them makes
// the plant go bald. Here a level keeps one blade in n and makes it n times as wide, so the same
// share of the ground stays covered, by triangles large enough to be drawn cleanly.
// A kept blade needs points of its own: {from: the point it copies, at: where it goes}.

const STOUT = 4;

// The separate pieces of a model: one number for each point.
function pieces(m) {
	const own = new Int32Array(m.points).map((_, i) => i), spot = new Map();
	const top = i => { while (own[i] !== i) i = own[i] = own[own[i]]; return i; };
	for (let i = 0; i < m.points; i++) {
		const key = m.P.subarray(i * 3, i * 3 + 3).join();
		if (spot.has(key)) own[top(i)] = top(spot.get(key)); else spot.set(key, i);
	}
	for (let t = 0; t < m.I.length; t += 3) {
		own[top(m.I[t])] = top(m.I[t + 1]);
		own[top(m.I[t + 1])] = top(m.I[t + 2]);
	}
	return own.map((_, i) => top(i));
}

const gap = (P, a, b) => Math.hypot(P[a * 3] - P[b * 3], P[a * 3 + 1] - P[b * 3 + 1], P[a * 3 + 2] - P[b * 3 + 2]);

// Of each blade: its triangles, and how each point lies across from the blade's own middle line.
export function blades(m, list) {
	const piece = pieces(m), out = new Map();
	for (let t = 0; t < list.length; t += 3) {
		const p = piece[list[t]];
		if (!out.has(p)) out.set(p, []);
		out.get(p).push(list[t], list[t + 1], list[t + 2]);
	}
	return [...out.values()].map(corners => {
		const points = [...new Set(corners)], across = new Map(), nearest = [];
		for (const a of points) {
			let best = -1, d = Infinity;
			for (const b of points) {
				const g = gap(m.P, a, b);
				if (g > 1e-7 && g < d) { d = g; best = b; }
			}
			nearest.push([a, best, d]);
		}
		const wide = nearest.map(n => n[2]).sort((x, y) => x - y)[Math.floor(points.length / 3)];
		for (const [a, b, d] of nearest)
			across.set(a, d < wide * 2 ? [0, 1, 2].map(k => (m.P[a * 3 + k] - m.P[b * 3 + k]) / 2) : [0, 0, 0]);
		return {corners, across, wide};
	});
}

// One blade in n, n times as wide. `extra` collects the new points.
export function sparse(m, all, n, extra) {
	const list = [], usual = width(all);
	all.forEach((blade, k) => {
		if (blade.wide > usual * STOUT) return void list.push(...blade.corners);      // a stem, a seed
		// Evenly mixed, whatever order the model was built in.
		if ((k * 0.6180339887) % 1 >= 1 / n) return;
		const place = new Map();
		for (const c of blade.corners) {
			if (!place.has(c)) {
				place.set(c, m.points + extra.from.length);
				extra.from.push(c);
				extra.at.push(...blade.across.get(c).map((w, i) => m.P[c * 3 + i] + w * (n - 1)));
			}
			list.push(place.get(c));
		}
	});
	return new Uint32Array(list);
}

export const width = all => all.map(b => b.wide).sort((x, y) => x - y)[all.length >> 1];
