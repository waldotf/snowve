// Snowve game stats export: copies raffyG's game log (a published Google Sheet) into
// docs/game-stats/games.csv and notes.csv, which scripts/game-stats.py reads (Claude.md, "Game stats").
//
// The shell (cloud or the user's machine) can't reach Google, so this runs in a browser: open SHEET_URL
// (the pubhtml page) and run this whole file in the page (the built-in browser's javascript tool, or the
// devtools console). Set SINCE to the last game number already in games.csv to get only the new rows.
// Result: window.__snowveStats = { games: [csv lines], notes: [csv lines], sha256: {...} }, and the last
// expression is a summary. Copy the lines out in chunks (e.g. __snowveStats.games.slice(0, 150).join('\n')),
// then compare `sha256sum` of the written files with __snowveStats.sha256.
//
// Kept per game: number, date, our tree and civ, result (W, WW, L, S), xW (our expected win chance, %), side,
// turns, mod and map version, our six religion picks and the other team's. Left out: teammate and opponent
// names, the time and the free-text notes (only "Notes for civ" from the Civ stats tab goes to notes.csv).
const SHEET_URL = 'https://docs.google.com/spreadsheets/d/e/2PACX-1vTOBPqOL0PXAXtmUvuqsVW21FZZ4JX9nPGk-Wz_dRErknvnv8_F8_PplqHt2dm3OXw7XHZpBYuQ8ypq/pubhtml';
const GAMES_GID = '1789172174';	// "My games"
const CIVS_GID = '1623805337';	// "Civ stats"
const SINCE = 0;	// only games with a higher number

window.__snowveStats = await (async () => {
	const base = SHEET_URL.replace(/pubhtml.*$/, 'pub?single=true&output=csv&gid=');
	const parseCSV = (t) => {
		const rows = []; let row = [], f = '', q = false;
		for (let i = 0; i < t.length; i++) {
			const c = t[i];
			if (q) { if (c === '"') { if (t[i + 1] === '"') { f += '"'; i++; } else q = false; } else f += c; }
			else if (c === '"') q = true;
			else if (c === ',') { row.push(f); f = ''; }
			else if (c === '\n') { row.push(f.replace(/\r$/, '')); rows.push(row); row = []; f = ''; }
			else f += c;
		}
		if (f || row.length) { row.push(f.replace(/\r$/, '')); rows.push(row); }
		return rows;
	};
	const table = async (gid) => {
		const rows = parseCSV(await (await fetch(base + gid)).text());
		return rows.slice(1).filter(r => r.some(x => x)).map(r => Object.fromEntries(rows[0].map((k, i) => [k.trim(), (r[i] || '').trim()])));
	};
	// No quoting in the output: commas and line breaks inside a field become spaces or semicolons.
	const field = (s) => (s || '').replace(/[\r\n\t]+/g, ' ').replace(/,/g, ';').trim();
	const isoDate = (d) => { const m = /^(\d+)\/(\d+)\/(\d+)$/.exec(d); return m ? `${m[3]}-${m[2].padStart(2, '0')}-${m[1].padStart(2, '0')}` : field(d); };

	const header = 'game,date,tree,civ,result,xw,side,turns,mod,map,pantheon,founder,follower1,reformation,follower2,enhancer,o_pantheon,o_founder,o_follower1,o_reformation,o_follower2,o_enhancer';
	const rows = (await table(GAMES_GID)).filter(g => +g['Game #'] > SINCE && g.Result);
	rows.sort((a, b) => +a['Game #'] - +b['Game #']);
	const games = rows.map(g => [g['Game #'], isoDate(g['Column 1']), g.Tree, g.Civ, g.Result.toUpperCase(),
		String(parseFloat(g.xW)), g.Side, g.Turns, g['Mod version'], g['Map version'],
		g.Panth, g.Founder, g.Follower1, g.Refo, g.Follower2, g.Enhancer,
		g.OPanth, g.OFounder, g.OFollower1, g.ORefo, g.OFollower2, g.OEnhancer].map(field).join(','));
	const notes = (await table(CIVS_GID)).filter(c => c.civ && c['Notes for civ'])
		.map(c => [field(c.civ), field(c['Notes for civ'])].join(','));

	const sha = async (lines) => [...new Uint8Array(await crypto.subtle.digest('SHA-256', new TextEncoder().encode(lines.join('\n') + '\n')))]
		.map(b => b.toString(16).padStart(2, '0')).join('');
	const gamesFile = SINCE ? games : [header, ...games];
	const notesFile = ['civ,note', ...notes];
	return { games: gamesFile, notes: notesFile,
		sha256: { 'games.csv (this export)': await sha(gamesFile), 'notes.csv': await sha(notesFile) } };
})();
({ gameLines: __snowveStats.games.length, noteLines: __snowveStats.notes.length, sha256: __snowveStats.sha256 });
