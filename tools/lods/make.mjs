// Detail levels for every model: node make.mjs <dump folder> <out folder>. See make.sh.
// Each level is the least that stays within a given distance (cm) of the full model, where a
// change of shading, colour or picture counts as distance too. The error stored for Godot is
// SAFE times that, so a level is only used where it is off by well under a pixel or so.
import {MeshoptSimplifier as S} from 'meshoptimizer';
import fs from 'fs';
import path from 'path';
import {blades, sparse, width} from './strands.mjs';
await S.ready;
const ERRORS = [.0015, .003, .006, .0125, .025, .05, .1, .2, .4, .8, 1.6];
const SAFE = 2;
const KEEP = .88;        // a level may not lose more of the surface than this leaves: lawns would thin
const LEAST = 400;       // triangles: lighter pieces keep Godot's levels
const BASE = {environment__foliage: .001, environment__rocks: .003};   // laid by the thousand, right under the camera
// Fur and grass: how many blades each kept one stands for (strands.mjs). One is a pixel wide where its level begins.
const FUR = [2, 3, 5, 8], GRASS = [2, 3, 4];
const STRANDS = {'environment__foliage/moss_mat_a.1': FUR, 'environment__foliage/moss_mat_b.1': FUR, 'environment__foliage/dandelion_puff.0': FUR,
	'environment__foliage/grass_far.0': GRASS, 'environment__meadow/meadow_far.0': GRASS, 'environment__meadow/tall_far.0': GRASS};
const WEIGHT = {normal: .012, colour: .025, place: .025};              // cm for a whole step of each

function* read(file) {
	const b = fs.readFileSync(file);
	let o = 0;
	const take = (T, n) => { const r = new T(b.buffer.slice(b.byteOffset + o, b.byteOffset + o + n * 4)); o += n * 4; return r; };
	while (o < b.length) {
		const n = b.readUInt32LE(o), name = b.toString('utf8', o + 4, o + 4 + n);
		o += 4 + n;
		const points = b.readUInt32LE(o), corners = b.readUInt32LE(o + 4);
		o += 8;
		yield {name, points, P: take(Float32Array, points * 3), N: take(Float32Array, points * 3), C: take(Float32Array, points * 4), U: take(Float32Array, points * 2), I: take(Uint32Array, corners)};
	}
}

function thin(m, error) {
	const A = new Float32Array(m.points * 9);
	for (let i = 0; i < m.points; i++) {
		A.set(m.N.subarray(i * 3, i * 3 + 3), i * 9);
		A.set(m.C.subarray(i * 4, i * 4 + 4), i * 9 + 3);
		A.set(m.U.subarray(i * 2, i * 2 + 2), i * 9 + 7);
	}
	const w = WEIGHT;
	return S.simplifyWithAttributes(m.I, m.P, 3, A, 9, [w.normal, w.normal, w.normal, w.colour, w.colour, w.colour, w.colour, w.place, w.place], null, 3, error, ['ErrorAbsolute', 'Permissive']);
}

// How much of the model is seen from the three sides, summed.
function cover(m, list) {
	let sum = 0;
	for (let t = 0; t < list.length; t += 3) {
		const [a, b, c] = [list[t] * 3, list[t + 1] * 3, list[t + 2] * 3], P = m.P;
		const u = [P[b] - P[a], P[b + 1] - P[a + 1], P[b + 2] - P[a + 2]], v = [P[c] - P[a], P[c + 1] - P[a + 1], P[c + 2] - P[a + 2]];
		sum += Math.abs(u[1] * v[2] - u[2] * v[1]) + Math.abs(u[2] * v[0] - u[0] * v[2]) + Math.abs(u[0] * v[1] - u[1] * v[0]);
	}
	return sum;
}

const [from, to] = process.argv.slice(2);
for (const file of fs.readdirSync(from).filter(f => f.endsWith('.bin')).sort()) {
	const title = path.basename(file, '.bin'), parts = [], out = {};
	for (const m of read(path.join(from, file))) {
		const strands = STRANDS[`${title}/${m.name}`];
		if (m.I.length / 3 < LEAST && !strands) continue;
		const made = {points: m.points, errors: [], lists: []};
		if (BASE[title]) made.base = thin(m, BASE[title])[0];
		let last = made.base ?? m.I;
		const whole = cover(m, m.I);
		for (const e of ERRORS) {
			const list = thin(m, e)[0];
			if (list.length < 6 || cover(m, list) < whole * KEEP) break;
			if (list.length > last.length * .75) continue;
			made.errors.push(e * SAFE);
			made.lists.push(list);
			last = list;
		}
		if (strands) {
			made.base ??= m.I;
			const all = blades(m, made.base), extra = {from: [], at: []};
			const first = strands[0] * width(all) * SAFE;
			while (made.errors.length && made.errors.at(-1) >= first) { made.errors.pop(); made.lists.pop(); }
			for (const n of strands) {
				made.errors.push(n * width(all) * SAFE);
				made.lists.push(sparse(m, all, n, extra));
			}
			made.extra = extra;
		}
		if (!made.lists.length && !made.base) continue;
		out[m.name] = made;
		parts.push(`${m.name} ${m.I.length / 3}: ${made.base ? '[' + made.base.length / 3 + '] ' : ''}${made.lists.map((l, k) => `${l.length / 3}@${made.errors[k]}`).join(' ')}`);
	}
	if (!parts.length) continue;
	fs.writeFileSync(path.join(to, title + '.json'), JSON.stringify(out, (k, v) => ArrayBuffer.isView(v) ? Array.from(v) : v));
	console.log(title + '\n  ' + parts.join('\n  '));
}
