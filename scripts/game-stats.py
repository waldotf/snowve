#!/usr/bin/env python3
"""Answer questions from raffyG's game log (docs/game-stats/games.csv): which setup, pantheon, founder,
follower, reformation or enhancer wins most, how civs and policy trees do, and some fun facts.

The log is a copy of raffyG's Google Sheet; scripts/game-stats.js refreshes it (Claude.md, "Game stats").
Answers from it are raffyG's view: present them as "raffyG thinks ...", with the numbers.

    python3 scripts/game-stats.py setup                   # the best pick for each slot (the "best setup")
    python3 scripts/game-stats.py setup --tree Lib        # ... in our Liberty games
    python3 scripts/game-stats.py pantheon                # ranked by win %; also founder, follower,
                                                          # reformation, enhancer, tree, civ, side, map, mod
    python3 scripts/game-stats.py civ --sort edge         # with drafter tier and rating, ranked by edge
    python3 scripts/game-stats.py combo tree pantheon     # pairs (our side): which pantheon with which tree
    python3 scripts/game-stats.py faced enhancer          # our record when the other team picked X
    python3 scripts/game-stats.py matchup founder         # our pick against theirs in the same slot
    python3 scripts/game-stats.py fun                     # streaks, upsets, longest games, nemeses ...
    python3 scripts/game-stats.py game 398                # one game
    python3 scripts/game-stats.py show Kotel              # one belief's win % (also civ or tree); any name:
    python3 scripts/game-stats.py winrate "hawks spirit"  # short or in-game, any case, or a unique part of it

Filters (any command): --recent N (last N games), --since-game N, --since-mod 8.0.0, --map Hoi,
--tree Lib, --civ Inca, --mine. Ranking: --sort winrate (default) | edge | games | name, --min N (decided
games needed to be listed; default 10 for beliefs, 3 for civs and combos), --top N.

How it counts:
- Results: W and WW are wins, L a loss, S a scrap. Scraps are listed but left out of Win % and Edge.
- Belief tables count both teams' picks, as the sheet's stats tabs do: our pick scores our result, the other
  team's pick scores theirs. A belief both teams took that game scores one win and one loss. --mine counts only
  our picks. --tree and --civ describe our side, so with them (and in combos) only our picks count.
- xW is the sheet's expected win chance for us before the game (1 - xW for the other team). Edge = Win % -
  average xW: how much better a pick did than the teams that took it were expected to. It is the fairer
  measure of a pick's strength; Win % also rewards picks that stronger teams happen to like.
- NA means no pick (the game ended first, or no religion). It is skipped in rankings and setups.
"""
import argparse
import csv
import datetime
import os
import re
import sys
from collections import Counter, defaultdict

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GAMES = os.path.join(ROOT, 'docs', 'game-stats', 'games.csv')
NOTES = os.path.join(ROOT, 'docs', 'game-stats', 'notes.csv')
DRAFT = os.path.join(ROOT, 'UI', 'SnowveDraftCivs.lua')

SLOTS = {	# section -> (our columns, their columns)
	'pantheon': (['pantheon'], ['o_pantheon']),
	'founder': (['founder'], ['o_founder']),
	'follower': (['follower1', 'follower2'], ['o_follower1', 'o_follower2']),
	'reformation': (['reformation'], ['o_reformation']),
	'enhancer': (['enhancer'], ['o_enhancer']),
}
RECENT = 100	# the window setup shows beside each pick
OURS = {'tree': 'tree', 'civ': 'civ', 'side': 'side', 'map': 'map', 'mod': 'mod', 'era': 'era',
	'weekday': 'weekday', 'month': 'month'}

# The sheet's short names -> in-game names (docs/Religion.md headings).
NAMES = {
	'pantheon': {'Ancestor': 'Ancestor Worship', 'Aurora': 'Dance of the Aurora', 'Craftsmen': 'God of Craftsmen',
		'Desert': 'Desert Folklore', 'EarthMother': 'Earth Mother', 'Fertility': 'Fertility Rites',
		'Festivals': 'Goddess of Festivals', 'Fields': 'Goddess of the Fields', 'GodKing': 'God-King',
		'Harvest': 'Harvest Festival', 'Hunt': 'Goddess of the Hunt', 'Idols': 'Religious Idols',
		'Love': 'Goddess of Love', 'Luck': 'God of Luck', 'Messenger': 'Messenger to the Gods',
		'OpenSky': 'God of the Open Sky', 'Plantations': 'Plantations', 'Protection': 'Goddess of Protection',
		'Ritual': 'Ritual Sacrifice', 'Seafood': 'Seafood Rituals', 'Settlements': 'Religious Settlements',
		'Spanimals': 'Spirit Animals', 'SpiritTrees': 'Spirit Trees', 'Spring': 'Rite of Spring',
		'Stone': 'Stone Circles', 'SunGod': 'Sun God', 'Tears': 'Tears of the Gods', 'Vision': 'Vision Quests'},
	'founder': {'Ceremonial': 'Ceremonial Burial', 'ChurchProp': 'Church Property', 'Sect': 'Underground Sect',
		'Tithe': 'Tithe', 'Unity': 'Unity of the Prophets', 'WorldChurch': 'World Church'},
	'follower': {'Barracks': 'Blessed Armaments', 'Cathedrals': 'Cathedrals', 'ChoralMusic': 'Choral Music',
		'Churches': 'Churches', 'DevotedElite': 'Devoted Elite', 'Devout': 'Devout Performers',
		'Feed': 'Feed the World', 'Fukujin': 'Fukujin', 'Gardens': 'Peace Gardens', 'Greed': 'Greed',
		'Hawks': "Hawk's Spirit", 'Hofs': 'Hofs', 'Huaca': 'Huaca', 'Kivas': 'Kivas',
		'Liturgical': 'Liturgical Drama', 'Mosques': 'Mosques', 'Pagodas': 'Pagodas', 'Refined': 'Refined Crafts',
		'RelCenter': 'Religious Center', 'Servants': 'Servants of God', 'Shinsen': 'Shinsen',
		'Stables': 'Creative Disciples', 'Stupas': 'Stupas', 'Synagogues': 'Synagogues', 'Viharas': 'Viharas',
		'Walls': 'Anointed Defenders', 'Waters': 'Sacred Waters', 'Wikala': 'Wikala', 'Zodiac': 'Zodiac'},
	'reformation': {'CityOfGod': 'City Of God', 'Covenant': 'Covenant', 'Houses': 'Houses of Worship',
		'Indulgences': 'Indulgences', 'Jesuit': 'Jesuit Education', 'Kabbalah': 'Kabbalah',
		'Relcom': 'Religious Community', 'Sites': 'Sacred Sites', 'Swords': 'Swords into Plowshares',
		'Walayah': 'Walayah'},
	'enhancer': {'Christmas': 'Christmas', 'Divine': 'Divine Inspiration', 'FaithSites': 'Faith Sites',
		'Jizya': 'Jizya', 'Kotel': 'Kotel', 'PrayerSites': 'Prayer Sites', 'Xian': 'Xian'},
	'tree': {'Lib': 'Liberty', 'Trad': 'Tradition', 'Honour': 'Honor', 'Piety': 'Piety'},
}
# The sheet's civ names -> the names in UI/SnowveDraftCivs.lua's comments, where they differ.
CIV_ALIASES = {'Golden': 'Golden Horde', 'NZ': 'New Zealand', 'Nabatea': 'Nabataea', 'Vegas': 'Las Vegas',
	'Anglican': 'Anglican England'}


def label(section, key):
	full = NAMES.get(section, {}).get(key)
	if not full or full == key:
		return key
	if section == 'tree' or norm(key) in norm(full):
		return full
	return '%s (%s)' % (full, key)


def mod_tuple(v):
	return tuple(int(x) for x in re.findall(r'\d+', v or '')) or (0,)


def load_games():
	with open(GAMES, newline='', encoding='utf-8') as f:
		games = list(csv.DictReader(f))
	for g in games:
		g['n'] = int(g['game'])
		g['res'] = 'W' if g['result'] in ('W', 'WW') else g['result']
		g['x'] = float(g['xw']) / 100 if g['xw'] else None
		g['turns_n'] = int(g['turns']) if g['turns'].isdigit() else None
		g['era'] = 'mod %s.x' % (mod_tuple(g['mod'])[0])
		try:
			d = datetime.date.fromisoformat(g['date'])
			g['weekday'] = d.strftime('%a')
			g['month'] = d.strftime('%Y-%m')
		except ValueError:
			g['weekday'] = g['month'] = '?'
	return games


def filter_games(games, a):
	out = games
	if a.since_game:
		out = [g for g in out if g['n'] >= a.since_game]
	if a.since_mod:
		out = [g for g in out if mod_tuple(g['mod']) >= mod_tuple(a.since_mod)]
	if a.map:
		out = [g for g in out if a.map.lower() in g['map'].lower()]
	if a.tree:
		want = resolve('tree', a.tree)
		out = [g for g in out if g['tree'] == want]
	if a.civ:
		out = [g for g in out if g['civ'].lower() == a.civ.lower() or CIV_ALIASES.get(g['civ'], '').lower() == a.civ.lower()]
	if a.recent:
		out = out[-a.recent:]
	return out


def norm(text):
	return re.sub(r'[^a-z0-9]', '', text.lower())


def resolve(section, text):
	"""A sheet key from a short or in-game name, any case or punctuation ("hawks spirit"), or a unique prefix or
	part of one ("plowshares")."""
	t = norm(text)
	keys = NAMES.get(section, {})
	for k, v in keys.items():
		if t in (norm(k), norm(v)):
			return k
	for test in (lambda n: n.startswith(t), lambda n: t in n):
		hits = [k for k, v in keys.items() if test(norm(k)) or test(norm(v))]
		if len(hits) == 1:
			return hits[0]
	return text


class Rec:
	__slots__ = ('W', 'L', 'S', 'xw', 'mine', 'theirs', 'turns', 'nturns')

	def __init__(self):
		self.W = self.L = self.S = self.mine = self.theirs = self.nturns = 0
		self.xw = 0.0
		self.turns = 0

	def add(self, g, ours=True):
		won = g['res'] == 'W'
		if ours:
			self.mine += 1
		else:
			self.theirs += 1
		if g['res'] == 'S':
			self.S += 1
		else:
			if won == ours:
				self.W += 1
			else:
				self.L += 1
			if g['x'] is not None:
				self.xw += g['x'] if ours else 1 - g['x']
		if g['turns_n']:
			self.turns += g['turns_n']
			self.nturns += 1

	@property
	def decided(self):
		return self.W + self.L

	@property
	def winrate(self):
		return self.W / self.decided if self.decided else 0.0

	@property
	def expected(self):
		return self.xw / self.decided if self.decided else 0.0

	@property
	def edge(self):
		return self.winrate - self.expected if self.decided else 0.0


def tally(games, section, mine_only=False):
	recs = defaultdict(Rec)
	for g in games:
		if section in SLOTS:
			ours, theirs = SLOTS[section]
			for c in ours:
				if g[c] and g[c] != 'NA':
					recs[g[c]].add(g, True)
			if not mine_only:
				for c in theirs:
					if g[c] and g[c] != 'NA':
						recs[g[c]].add(g, False)
		elif g[OURS[section]] != '?':
			recs[g[OURS[section]]].add(g, True)
	return recs


def sort_key(a):
	return {
		'winrate': lambda kv: (-kv[1].winrate, -kv[1].edge, -kv[1].decided),
		'edge': lambda kv: (-kv[1].edge, -kv[1].winrate, -kv[1].decided),
		'games': lambda kv: (-(kv[1].decided + kv[1].S), -kv[1].winrate),
		'name': lambda kv: kv[0].lower(),
	}[a.sort]


def pct(x):
	return '%5.1f%%' % (100 * x)


def signed(x):
	return '%+5.1f' % (100 * x)


def draft_tiers():
	tiers = {}
	try:
		with open(DRAFT, encoding='utf-8') as f:
			for line in f:
				m = re.search(r'Tier = "(\w)", Rating = ([\d.]+) },\s*-- (.+?)\s*$', line)
				if m:
					tiers[m.group(3)] = (m.group(1), float(m.group(2)))
				m = re.search(r'^\s*{ Type = "\w+" },\s*-- (.+?)\s*$', line)
				if m:
					tiers[m.group(1)] = ('-', None)
	except OSError:
		pass
	return tiers


def print_table(title, section, recs, a, min_decided):
	rows = [(k, r) for k, r in recs.items() if k != 'NA' and r.decided >= min_decided]
	rows.sort(key=sort_key(a))
	if a.top:
		rows = rows[:a.top]
	hidden = sum(1 for k, r in recs.items() if k != 'NA' and r.decided < min_decided)
	tiers = draft_tiers() if section == 'civ' else {}
	print(title)
	both = section in SLOTS and not a.mine_only
	head = '  %-34s %6s %11s %7s %7s %6s' % ('', 'Games', 'W-L-S', 'Win %', 'xW', 'Edge')
	if both:
		head += '  %9s' % 'Us/Them'
	if section == 'civ':
		head += '  %-11s' % 'Tier/Rating'
	if a.turns:
		head += '  %5s' % 'Turns'
	print(head)
	for k, r in rows:
		line = '  %-34s %6d %11s %7s %7s %6s' % (label(section, k)[:34], r.decided + r.S,
			'%d-%d-%d' % (r.W, r.L, r.S), pct(r.winrate), pct(r.expected), signed(r.edge))
		if both:
			line += '  %9s' % ('%d/%d' % (r.mine, r.theirs))
		if section == 'civ':
			t = tiers.get(CIV_ALIASES.get(k, k))
			line += '  %-11s' % ('?' if not t else ('not drafted' if t[1] is None else '%s %.2f' % t))
		if a.turns:
			line += '  %5s' % ('%.0f' % (r.turns / r.nturns) if r.nturns else '')
		print(line)
	if hidden:
		print('  (%d more with fewer than %d decided games; --min to show them)' % (hidden, min_decided))
	print()


def describe(games, a):
	if not games:
		sys.exit('No games match the filters.')
	first, last = games[0], games[-1]
	extra = []
	for k in ('tree', 'civ', 'map', 'since_mod', 'since_game', 'recent'):
		if getattr(a, k):
			extra.append('%s=%s' % (k.replace('_', '-'), getattr(a, k)))
	if a.mine_only:
		extra.append('our picks only')
	print("raffyG's games: %d, #%d (%s, mod %s) to #%d (%s, mod %s)%s\n" % (len(games), first['n'], first['date'] or '?',
		first['mod'], last['n'], last['date'] or '?', last['mod'], ('; ' + ', '.join(extra)) if extra else ''))


def default_min(section, a):
	if a.min is not None:
		return a.min
	return 3 if section in ('civ', 'combo', 'mod', 'month') else (1 if section in ('tree', 'side', 'era', 'weekday') else 10)


def cmd_rank(games, a, section):
	describe(games, a)
	title = {'tree': 'Policy trees (our side)', 'civ': 'Civilizations (ours)', 'side': 'Start side',
		'map': 'Map version', 'mod': 'Mod version', 'era': 'Mod major version', 'weekday': 'Day of the week',
		'month': 'Month'}.get(section, section.capitalize() + ' beliefs' + (' (our picks)' if a.mine_only else ' (both teams)'))
	print_table(title + ', by ' + a.sort, section, tally(games, section, a.mine_only), a, default_min(section, a))


def best(recs, a, min_decided, n=1, exclude=()):
	rows = [(k, r) for k, r in recs.items() if k != 'NA' and k not in exclude and r.decided >= min_decided]
	rows.sort(key=sort_key(a))
	return rows[:n]


def cmd_setup(games, a):
	describe(games, a)
	mn = a.min if a.min is not None else (5 if (a.tree or a.civ or a.recent) else 10)
	print('raffyG thinks the best setup is (by %s, at least %d decided games per pick):' % (a.sort, mn))
	print('  (a pick with a weak record over the last %d games may have been rebalanced since: check --recent %d)' % (RECENT, RECENT))
	if not a.tree:
		for k, r in best(tally(games, 'tree'), a, 1):
			print('  %-12s %-34s %s, edge %s, %d games' % ('Tree', label('tree', k), pct(r.winrate).strip(),
				signed(r.edge).strip(), r.decided + r.S))
	for section in SLOTS:
		recs = tally(games, section, a.mine_only)
		picks = best(recs, a, mn, 2 if section == 'follower' else 1)
		recent = tally(games[-RECENT:], section, a.mine_only)
		for k, r in picks:
			rr = recent.get(k)
			print('  %-12s %-34s %s, edge %s, %d-%d-%d%s' % (section.capitalize(), label(section, k), pct(r.winrate).strip(),
				signed(r.edge).strip(), r.W, r.L, r.S,
				'; last %d games %d-%d' % (RECENT, rr.W, rr.L) if rr and len(games) > RECENT else ''))
		if not picks:
			print('  %-12s (nothing with %d decided games)' % (section.capitalize(), mn))
	# The full six-belief setups we actually played, most successful first.
	full = defaultdict(Rec)
	for g in games:
		key = tuple(g[c] for c in ('pantheon', 'founder', 'follower1', 'follower2', 'reformation', 'enhancer'))
		if 'NA' not in key:
			full[(key[0], key[1]) + tuple(sorted(key[2:4])) + key[4:]].add(g, True)
	rep = [(k, r) for k, r in full.items() if r.decided >= 2]
	rep.sort(key=lambda kv: (-kv[1].winrate, -kv[1].decided))
	if rep:
		print('\nWhole setups we played more than once (our side):')
		for k, r in rep[:a.top or 8]:
			print('  %-78s %d-%d-%d' % (' / '.join(k), r.W, r.L, r.S))
	print()


def pair_values(g, section):
	if section in SLOTS:
		return [(g[c], True) for c in SLOTS[section][0] if g[c] and g[c] != 'NA']
	return [(g[OURS[section]], True)]


def cmd_combo(games, a, s1, s2):
	describe(games, a)
	recs = defaultdict(Rec)
	for g in games:
		for v1, _ in pair_values(g, s1):
			for v2, _ in pair_values(g, s2):
				if s1 == s2 and v1 >= v2:
					continue
				recs[(v1, v2)].add(g, True)
	mn = default_min('combo', a)
	rows = [(k, r) for k, r in recs.items() if r.decided >= mn]
	rows.sort(key=sort_key(a) if a.sort != 'name' else (lambda kv: kv[0]))
	if a.top:
		rows = rows[:a.top]
	print('%s + %s (our side), by %s, at least %d decided games:' % (s1.capitalize(), s2, a.sort, mn))
	print('  %-50s %6s %11s %7s %7s %6s' % ('', 'Games', 'W-L-S', 'Win %', 'xW', 'Edge'))
	for (v1, v2), r in rows:
		print('  %-50s %6d %11s %7s %7s %6s' % (('%s + %s' % (label(s1, v1), label(s2, v2)))[:50], r.decided + r.S,
			'%d-%d-%d' % (r.W, r.L, r.S), pct(r.winrate), pct(r.expected), signed(r.edge)))
	print()


def cmd_faced(games, a, section):
	"""Our record when the other team picked X: what we struggle against."""
	describe(games, a)
	recs = defaultdict(Rec)
	cols = SLOTS[section][1] if section in SLOTS else None
	if not cols:
		sys.exit('faced works on pantheon, founder, follower, reformation, enhancer')
	for g in games:
		for c in cols:
			if g[c] and g[c] != 'NA':
				recs[g[c]].add(g, True)
	mn = default_min(section, a)
	a2 = argparse.Namespace(**vars(a))
	a2.mine_only = True
	print_table('Our record when the other team picked this %s (lowest = our nemesis), by %s' % (section, a.sort),
		section, recs, a2, mn)


def cmd_matchup(games, a, section):
	describe(games, a)
	if section not in SLOTS or section == 'follower':
		sys.exit('matchup works on pantheon, founder, reformation, enhancer')
	ours, theirs = SLOTS[section][0][0], SLOTS[section][1][0]
	recs = defaultdict(Rec)
	for g in games:
		if g[ours] not in ('', 'NA') and g[theirs] not in ('', 'NA'):
			recs[(g[ours], g[theirs])].add(g, True)
	mn = a.min if a.min is not None else 3
	rows = [(k, r) for k, r in recs.items() if r.decided >= mn]
	rows.sort(key=sort_key(a) if a.sort != 'name' else (lambda kv: kv[0]))
	print('Our %s against theirs, by %s, at least %d decided games:' % (section, a.sort, mn))
	for (u, t), r in rows[:a.top or len(rows)]:
		print('  %-58s %11s %7s  edge %s' % (('%s vs %s' % (label(section, u), label(section, t)))[:58],
			'%d-%d-%d' % (r.W, r.L, r.S), pct(r.winrate), signed(r.edge)))
	print()


def streaks(games):
	best_w = best_l = cur = 0
	best_w_end = best_l_end = None
	run_kind = None
	for g in games:
		if g['res'] == 'S':
			continue
		if g['res'] == run_kind:
			cur += 1
		else:
			run_kind, cur = g['res'], 1
		if run_kind == 'W' and cur > best_w:
			best_w, best_w_end = cur, g['n']
		if run_kind == 'L' and cur > best_l:
			best_l, best_l_end = cur, g['n']
	return best_w, best_w_end, best_l, best_l_end, run_kind, cur


def cmd_fun(games, a):
	describe(games, a)
	total = Rec()
	for g in games:
		total.add(g)
	print("raffyG's record: %d-%d with %d scraps: %s of decided games, expected %s from xW, so %+.1f wins over expectation (%s)."
		% (total.W, total.L, total.S, pct(total.winrate).strip(), pct(total.expected).strip(), total.W - total.xw,
		'lucky or underrated' if total.W > total.xw else 'unlucky or overrated'))
	ww = sum(1 for g in games if g['result'] == 'WW')
	print('WW results: %d of %d wins.' % (ww, total.W))
	bw, bwe, bl, ble, kind, cur = streaks(games)
	print('Longest win streak: %d (ending game #%s). Longest losing streak: %d (ending #%s). Now: %d %s in a row.'
		% (bw, bwe, bl, ble, cur, 'win' + ('s' if cur != 1 else '') if kind == 'W' else 'loss' + ('es' if cur != 1 else '')))
	dec = [g for g in games if g['res'] != 'S' and g['x'] is not None]
	if dec:
		up = min((g for g in dec if g['res'] == 'W'), key=lambda g: g['x'], default=None)
		ow = max((g for g in dec if g['res'] == 'L'), key=lambda g: g['x'], default=None)
		if up:
			print('Biggest upset win: #%d %s %s %s at xW %d%% (%s turns).' % (up['n'], up['date'], up['tree'], up['civ'], round(up['x'] * 100), up['turns']))
		if ow:
			print('Most painful loss: #%d %s %s %s at xW %d%% (%s turns).' % (ow['n'], ow['date'], ow['tree'], ow['civ'], round(ow['x'] * 100), ow['turns']))
	played = [g for g in games if g['turns_n']]
	if played:
		lg = max(played, key=lambda g: g['turns_n'])
		print('Longest game: #%d, %d turns (%s %s, %s).' % (lg['n'], lg['turns_n'], lg['tree'], lg['civ'], lg['result']))
		for res, name in (('W', 'wins'), ('L', 'losses')):
			t = [g['turns_n'] for g in played if g['res'] == res and g['turns_n'] >= 50]
			if t:
				print('Average length of %s (50+ turns): %.0f turns.' % (name, sum(t) / len(t)))
		quick = [g for g in played if g['res'] != 'S' and g['turns_n'] < 50]
		if quick:
			q = Rec()
			for g in quick:
				q.add(g)
			print('Games decided before turn 50: %d (%d-%d), mostly early quits.' % (len(quick), q.W, q.L))
	civs = Counter(g['civ'] for g in games)
	top = civs.most_common(3)
	print('Most played civs: %s.' % ', '.join('%s %d' % c for c in top))
	crec = tally(games, 'civ')
	good = [(k, r) for k, r in crec.items() if r.decided >= 5]
	if good:
		b = max(good, key=lambda kv: (kv[1].edge, kv[1].decided))
		w = min(good, key=lambda kv: (kv[1].edge, -kv[1].decided))
		print('Best civ for raffyG (5+ decided): %s %d-%d (edge %s). Worst: %s %d-%d (edge %s).' % (b[0], b[1].W, b[1].L,
			signed(b[1].edge).strip(), w[0], w[1].W, w[1].L, signed(w[1].edge).strip()))
	full = Counter()
	for g in games:
		if g['founder'] != 'NA':
			full[(g['pantheon'], g['founder'], g['reformation'], g['enhancer'])] += 1
	if full:
		(p, f, r, e), n = full.most_common(1)[0]
		print('Favourite core (pantheon/founder/reformation/enhancer): %s / %s / %s / %s, %d games.' % (
			label('pantheon', p), label('founder', f), label('reformation', r), label('enhancer', e), n))
	mirror = Rec()
	for g in games:
		if g['founder'] not in ('', 'NA') and g['founder'] == g['o_founder']:
			mirror.add(g)
	if mirror.decided:
		print('Same founder as the other team: %d-%d-%d.' % (mirror.W, mirror.L, mirror.S))
	print("\nraffyG's nemeses: the other team's picks raffyG's team did worst against (8+ decided games):")
	for section in SLOTS:
		recs = defaultdict(Rec)
		for g in games:
			for c in SLOTS[section][1]:
				if g[c] and g[c] != 'NA':
					recs[g[c]].add(g, True)
		rows = [(k, r) for k, r in recs.items() if r.decided >= 8]
		if rows:
			k, r = min(rows, key=lambda kv: (kv[1].edge, kv[1].winrate))
			print('  %-12s %-34s we went %d-%d (%s, edge %s)' % (section.capitalize(), label(section, k), r.W, r.L,
				pct(r.winrate).strip(), signed(r.edge).strip()))
	print()
	for section, title in (('side', 'Start side'), ('weekday', 'Day of the week'), ('era', 'Mod major version')):
		a2 = argparse.Namespace(**vars(a))
		a2.sort, a2.top = 'name' if section != 'weekday' else 'winrate', None
		print_table(title, section, tally(games, section), a2, 1)
	notes = []
	try:
		with open(NOTES, newline='', encoding='utf-8') as f:
			notes = list(csv.DictReader(f))
	except OSError:
		pass
	if notes:
		print('raffyG thinks (civ notes from the sheet):')
		for n in notes:
			print('  %-10s %s' % (n['civ'], n['note']))


def cmd_game(games, a, number):
	for g in games:
		if g['n'] == number:
			print('Game #%d, %s: %s %s, %s at xW %s%%, %s side, %s turns, mod %s, map %s' % (g['n'], g['date'], g['tree'],
				g['civ'], g['result'], g['xw'], g['side'], g['turns'], g['mod'], g['map']))
			for section in SLOTS:
				o, t = SLOTS[section]
				print('  %-12s us: %-40s them: %s' % (section.capitalize(), ', '.join(label(section, g[c]) for c in o),
					', '.join(label(section, g[c]) for c in t)))
			return
	sys.exit('No game #%d' % number)


def cmd_show(games, a, text):
	print("raffyG's games: %d, #%d to #%d" % (len(games), games[0]['n'], games[-1]['n']))
	found = False
	for section in list(SLOTS) + ['tree']:
		k = resolve(section, text)
		recs = tally(games, section, a.mine_only)
		if k in recs:
			found = True
			r = recs[k]
			rank = sorted(((kk, rr) for kk, rr in recs.items() if kk != 'NA' and rr.decided >= 10), key=sort_key(a))
			pos = next((i + 1 for i, (kk, _) in enumerate(rank) if kk == k), None)
			rr = tally(games[-RECENT:], section, a.mine_only).get(k)
			print('raffyG thinks %s (%s) wins %s: %d-%d with %d scraps, expected %s from xW, edge %s%s%s.' % (
				label(section, k), section, pct(r.winrate).strip(), r.W, r.L, r.S, pct(r.expected).strip(),
				signed(r.edge).strip(), '; #%d of %d by %s' % (pos, len(rank), a.sort) if pos else '',
				'; last %d games %d-%d' % (RECENT, rr.W, rr.L) if rr and len(games) > RECENT else ''))
			if section in SLOTS:
				print('  picked by us %d times, by the other team %d times' % (r.mine, r.theirs))
				for other in SLOTS:
					if other == section:
						continue
					pr = defaultdict(Rec)
					for g in games:
						if any(g[c] == k for c in SLOTS[section][0]):
							for v, _ in pair_values(g, other):
								pr[v].add(g, True)
					top = [(kk, rr) for kk, rr in pr.items() if rr.decided >= 2]
					top.sort(key=lambda kv: (-kv[1].winrate, -kv[1].decided))
					if top:
						print('  with %-12s %s' % (other + ':', ', '.join('%s %d-%d' % (label(other, kk), rr.W, rr.L) for kk, rr in top[:4])))
	civ = [g for g in games if g['civ'].lower() == text.lower() or CIV_ALIASES.get(g['civ'], '').lower() == text.lower()]
	if civ:
		found = True
		r = Rec()
		for g in civ:
			r.add(g)
		t = draft_tiers().get(CIV_ALIASES.get(civ[0]['civ'], civ[0]['civ']))
		print('raffyG thinks %s (civ) wins %s: %d-%d with %d scraps, expected %s from xW, edge %s; drafter %s.' % (
			civ[0]['civ'], pct(r.winrate).strip(), r.W, r.L, r.S,
			pct(r.expected).strip(), signed(r.edge).strip(),
			'?' if not t else ('not drafted' if t[1] is None else 'tier %s, rating %.2f' % t)))
		for g in civ:
			print('  #%d %s %s %s xW %s%%' % (g['n'], g['date'], g['tree'], g['result'], g['xw']))
	if not found:
		sys.exit('Nothing called %r in the log.' % text)


def main():
	p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
	p.add_argument('command', nargs='?', default='setup')
	p.add_argument('args', nargs='*')
	p.add_argument('--sort', choices=['winrate', 'edge', 'games', 'name'], default='winrate')
	p.add_argument('--min', type=int, help='decided games needed to be listed')
	p.add_argument('--top', type=int)
	p.add_argument('--recent', type=int, help='only the last N games')
	p.add_argument('--since-game', type=int)
	p.add_argument('--since-mod', help='e.g. 8.0.0')
	p.add_argument('--map', help='substring of the map version, e.g. Hoi')
	p.add_argument('--tree')
	p.add_argument('--civ')
	p.add_argument('--mine', dest='mine_only', action='store_true', help='count only our own picks')
	p.add_argument('--turns', action='store_true', help='add an average game length column')
	a = p.parse_args()
	if a.tree or a.civ:
		a.mine_only = True
	games = filter_games(load_games(), a)
	c = a.command.lower()
	aliases = {'pantheons': 'pantheon', 'founders': 'founder', 'followers': 'follower', 'reformations': 'reformation',
		'enhancers': 'enhancer', 'trees': 'tree', 'civs': 'civ', 'sides': 'side', 'maps': 'map', 'refo': 'reformation'}
	c = aliases.get(c, c)
	if c == 'setup':
		cmd_setup(games, a)
	elif c in SLOTS or c in OURS:
		cmd_rank(games, a, c)
	elif c == 'combo' and len(a.args) == 2:
		cmd_combo(games, a, aliases.get(a.args[0], a.args[0]), aliases.get(a.args[1], a.args[1]))
	elif c == 'faced' and a.args:
		cmd_faced(games, a, aliases.get(a.args[0], a.args[0]))
	elif c == 'matchup' and a.args:
		cmd_matchup(games, a, aliases.get(a.args[0], a.args[0]))
	elif c == 'fun':
		cmd_fun(games, a)
	elif c == 'game' and a.args:
		cmd_game(load_games(), a, int(a.args[0]))
	elif c in ('show', 'winrate', 'belief', 'win') and a.args:
		cmd_show(games, a, ' '.join(a.args))
	else:
		p.print_help()
		sys.exit(2)


if __name__ == '__main__':
	main()
