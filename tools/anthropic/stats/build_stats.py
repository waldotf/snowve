"""Build UI/InGame/SkirmClaudeStats.lua from local replays and the skirmstats match archive.

The Claude terminal (Anthropic civ) reads the table for its autopilot pace, policy picks, status comparisons,
wonder warnings and joke lines. No player names go into the output.

Usage (from the repo root):
    python tools/anthropic/stats/build_stats.py [--replays DIR] [--archive FILE] [--out FILE]

--archive defaults to downloading https://skirmstats.netlify.app/api/snapshots (last 30 days only).
"""
import argparse
import collections
import datetime
import glob
import json
import os
import re
import statistics
import struct
import urllib.request

ROOT = os.path.normpath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
DEFAULT_REPLAYS = os.path.join(os.path.expanduser('~'), 'OneDrive', 'Dokumente', 'My Games',
                               "Sid Meier's Civilization 5", 'Replays')
ARCHIVE_URL = 'https://skirmstats.netlify.app/api/snapshots'
START_TURN = 33
PACE_TURNS = list(range(35, 111, 5))
PACE_SETS = {
    'Cities': 'CITYCOUNT', 'Pop': 'POPULATION', 'Workers': 'NUMBEROFWORKERS', 'Might': 'MILITARYMIGHT',
    'Science': 'SCIENCEPERTURN', 'Culture': 'CULTUREPERTURN', 'Production': 'PRODUCTIONPERTURN',
    'Gold': 'GOLDPERTURN', 'Faith': 'FAITHPERTURN', 'Policies': 'NUMBEROFPOLICIES', 'TrainedProd': 'NUMTRAINEDUNITS',
    'Killed': 'NUMKILLEDUNITS', 'Lost': 'NUMLOSTUNITS', 'Buys': 'GOLDSPENTBUYS', 'Upgrades': 'GOLDSPENTUPGRADES',
    'Chops': 'TOTALCHOPS', 'Wonders': 'NUMBUILTWONDERS',
}
SHORT_BRANCHES = {'Trad': 'TRADITION', 'Lib': 'LIBERTY', 'Piety': 'PIETY', 'Honor': 'HONOR', 'Comm': 'COMMERCE',
                  'Rati': 'RATIONALISM', 'Free': 'FREEDOM', 'Order': 'ORDER', 'Auto': 'AUTOCRACY'}


# ---------------------------------------------------------------------------------------------------------------
# Replays
# ---------------------------------------------------------------------------------------------------------------
def parse_replay(path):
    d = open(path, 'rb').read()
    k = d.find(b'REPLAYDATASET_')
    n = struct.unpack_from('<I', d, k - 8)[0]
    p = k - 4
    names = []
    for _ in range(n):
        size = struct.unpack_from('<I', d, p)[0]
        names.append(d[p + 4:p + 4 + size].decode()[len('REPLAYDATASET_'):])
        p += 4 + size
    players = struct.unpack_from('<I', d, p)[0]
    p += 4
    data = {}
    for pl in range(players):
        nd = struct.unpack_from('<I', d, p)[0]
        p += 4
        for ds in range(nd):
            c = struct.unpack_from('<I', d, p)[0]
            p += 4
            v = struct.unpack_from('<%di' % (2 * c), d, p)
            p += 8 * c
            # Dataset turns count from the start turn (33 in these games): key 1 = turn 34
            data[(pl, names[ds])] = {k + START_TURN: val for k, val in zip(v[0::2], v[1::2])}
    p += 4
    count = struct.unpack_from('<I', d, p)[0]
    p += 4
    msgs = []
    for _ in range(count):
        turn, typ, plots = struct.unpack_from('<3I', d, p)
        p += 12 + 4 * plots
        pl = struct.unpack_from('<i', d, p)[0]
        size = struct.unpack_from('<I', d, p + 4)[0]
        msgs.append((turn, typ, pl, d[p + 8:p + 8 + size].decode('utf-8', 'replace')))
        p += 8 + size
    return players, data, msgs


def load_games(folder):
    games, bad = {}, 0
    for path in glob.glob(os.path.join(folder, '*.Civ5Replay')):
        try:
            players, data, msgs = parse_replay(path)
        except Exception:
            bad += 1
            continue
        if b'Defiance' not in open(path, 'rb').read(4000):
            continue
        founded = tuple(sorted((m[0], m[3]) for m in msgs if m[1] == 1)[:3])
        if not founded:
            continue
        last = max(m[0] for m in msgs)
        old = games.get(founded)
        if old is None or last > old['last']:
            games[founded] = {'players': players, 'data': data, 'msgs': msgs, 'last': last}
    return list(games.values()), bad


def value_at(series, turn):
    """Last value at or before turn (datasets are written every turn the player is alive)."""
    best = None
    for t, v in series.items():
        if t <= turn and (best is None or t > best[0]):
            best = (t, v)
    return best[1] if best else None


def median(values):
    return round(statistics.median(values), 1) if values else None


def quantile(values, q):
    if not values:
        return None
    values = sorted(values)
    return values[min(len(values) - 1, int(q * len(values)))]


def replay_stats(games):
    pace_all = collections.defaultdict(lambda: collections.defaultdict(list))
    pace_win = collections.defaultdict(lambda: collections.defaultdict(list))
    city_turns = collections.defaultdict(list)
    first_kill, fight_turn, lengths, wonder_turns = [], [], [], collections.defaultdict(list)
    finals = collections.defaultdict(list)
    winners_total = 0
    for g in games:
        win = [m for m in g['msgs'] if m[1] == 0 and 'has won' in m[3]]
        if not win or g['last'] < 40:
            continue
        lengths.append(g['last'])
        winner = win[-1][2]
        winners_total += 1
        alive = [pl for pl in range(g['players']) if any(v > 0 for v in g['data'].get((pl, 'CITYCOUNT'), {}).values())]
        for pl in alive:
            cities = g['data'][(pl, 'CITYCOUNT')]
            for turn in PACE_TURNS:
                if turn > g['last'] or (value_at(cities, turn) or 0) <= 0:
                    continue
                for key, ds in PACE_SETS.items():
                    v = value_at(g['data'].get((pl, ds), {}), turn)
                    if v is None:
                        continue
                    pace_all[turn][key].append(v)
                    if pl == winner:
                        pace_win[turn][key].append(v)
            for key in ('Killed', 'Lost', 'Workers', 'TrainedProd', 'Buys'):
                series = g['data'].get((pl, PACE_SETS[key]), {})
                if series:
                    finals[key].append(max(series.values()))
            if pl == winner:
                for n in range(2, 8):
                    hit = [t for t, v in cities.items() if v >= n]
                    city_turns[n].append(min(hit) if hit else None)
                kills = g['data'].get((pl, 'NUMKILLEDUNITS'), {})
                hit = sorted(t for t, v in kills.items() if v > 0)
                if hit:
                    first_kill.append(hit[0])
                hit = sorted(t for t, v in kills.items() if v >= 5)
                if hit:
                    fight_turn.append(hit[0])
        seen = set()
        for m in g['msgs']:
            w = re.match(r'.+ completes (.+)!$', m[3])
            if m[1] == 0 and w and w.group(1) not in seen:
                seen.add(w.group(1))
                wonder_turns[w.group(1)].append(m[0])

    def pace(src):
        return {t: {k: median(v) for k, v in src[t].items()} for t in PACE_TURNS if src[t]}

    cities = {}
    for n, turns in city_turns.items():
        reached = [t for t in turns if t is not None]
        cities[n] = {'Turn': median(reached), 'Share': round(len(reached) / len(turns), 2) if turns else 0}
    wonders = {}
    for name, turns in wonder_turns.items():
        if len(turns) >= 3:
            wonders[name] = {'Games': len(turns), 'Median': median(turns), 'Early': quantile(turns, 0.25)}
    return {
        'Games': winners_total, 'Length': median(lengths), 'FirstKill': median(first_kill),
        'Fighting': median(fight_turn), 'PaceAll': pace(pace_all), 'PaceWin': pace(pace_win),
        'CityTurns': cities, 'Wonders': wonders,
        'Typical': {k: median(v) for k, v in finals.items()},
    }


def pantheon_counts(games):
    counts = collections.Counter()
    for g in games:
        for m in g['msgs']:
            hit = re.search(r'belief:?\s*([^(]+?)\s*\(', m[3]) if m[1] == 6 else None
            if hit:
                counts[hit.group(1).strip()] += 1
    return counts


# ---------------------------------------------------------------------------------------------------------------
# Archive
# ---------------------------------------------------------------------------------------------------------------
def mod_texts():
    texts = {}
    for path in glob.glob(os.path.join(ROOT, 'Override', '*.xml')):
        s = open(path, encoding='utf-8', errors='replace').read()
        for tag, txt in re.findall(r'<(?:Row|Replace) Tag="(TXT_KEY_[^"]+)"[^>]*>\s*<Text>(.*?)</Text>', s, re.S):
            texts[tag] = txt.strip()
    return texts


def table_rows(name):
    rows = []
    for path in glob.glob(os.path.join(ROOT, 'Override', '*.xml')):
        s = open(path, encoding='utf-8', errors='replace').read()
        for block in re.findall(r'<%s>(.*?)</%s>' % (name, name), s, re.S):
            rows += re.findall(r'<Row>(.*?)</Row>', block, re.S)
    return rows


def field(row, key):
    m = re.search(r'<%s>(.*?)</%s>' % (key, key), row, re.S)
    return m.group(1) if m else None


def norm(text):
    return re.sub(r'\s+', ' ', re.sub(r'\[[^\]]*\]', '', text)).strip().lower()


def archive_stats(matches, texts):
    branch_by_label = {'POLICY_BRANCH_' + v: 'POLICY_BRANCH_' + v for v in SHORT_BRANCHES.values()}
    for short, typ in SHORT_BRANCHES.items():
        branch_by_label[short] = 'POLICY_BRANCH_' + typ
    for row in table_rows('PolicyBranchTypes'):
        typ, desc = field(row, 'Type'), field(row, 'Description')
        if typ and desc and desc in texts:
            branch_by_label.setdefault(texts[desc], typ)

    beliefs = {}
    for row in table_rows('Beliefs'):
        slot = next((k for k in ('Pantheon', 'Founder', 'Follower', 'Enhancer', 'Reformation')
                     if field(row, k) == 'true'), None)
        desc, short = field(row, 'Description'), field(row, 'ShortDescription')
        if slot and desc in texts:
            beliefs[norm(texts[desc])] = (slot, texts.get(short, short))

    openers = collections.defaultdict(lambda: [0, 0])
    seconds = collections.defaultdict(lambda: [0, 0])
    belief_counts = collections.Counter()
    seen_religions = set()
    used = 0
    for m in matches:
        if m.get('turn', 0) < 34 or m.get('winnerTeam') is None:
            continue
        used += 1
        for p in m['snapshot']['players']:
            if not p.get('isHuman', True):
                continue
            won = 1 if p.get('team') == m['winnerTeam'] else 0
            order = [branch_by_label.get(x) for x in (p.get('policyBranchOrder') or [])]
            if order and order[0]:
                openers[order[0]][0] += 1
                openers[order[0]][1] += won
                if len(order) > 1 and order[1]:
                    seconds[(order[0], order[1])][0] += 1
                    seconds[(order[0], order[1])][1] += won
            religion = p.get('religion') or {}
            key = (m.get('id'), religion.get('name'))
            if religion.get('name') and key not in seen_religions:
                seen_religions.add(key)
                for text in religion.get('beliefs', []):
                    n = norm(text)
                    hit = beliefs.get(n)
                    if not hit:
                        cand = [v for k, v in beliefs.items() if k and (k in n or n in k)]
                        hit = cand[0] if len(cand) == 1 else None
                    if hit:
                        belief_counts[hit] += 1
    return used, openers, seconds, belief_counts


# ---------------------------------------------------------------------------------------------------------------
# Output
# ---------------------------------------------------------------------------------------------------------------
def lua(value, indent=1):
    pad = '\t' * indent
    if isinstance(value, dict):
        if not value:
            return '{}'
        items = []
        for k, v in sorted(value.items(), key=lambda kv: (str(type(kv[0])), kv[0])):
            key = ('[%d]' % k) if isinstance(k, int) else (k if re.match(r'^[A-Za-z_]\w*$', k) else '[%s]' % lua(k))
            items.append('%s%s = %s,' % (pad, key, lua(v, indent + 1)))
        return '{\n' + '\n'.join(items) + '\n' + '\t' * (indent - 1) + '}'
    if isinstance(value, list):
        if all(not isinstance(v, (dict, list)) for v in value):
            return '{ ' + ', '.join(lua(v) for v in value) + ' }'
        return '{\n' + '\n'.join('%s%s,' % (pad, lua(v, indent + 1)) for v in value) + '\n' + '\t' * (indent - 1) + '}'
    if value is None:
        return 'nil'
    if isinstance(value, bool):
        return 'true' if value else 'false'
    if isinstance(value, float):
        return ('%d' % value) if value == int(value) else ('%.3g' % value)
    if isinstance(value, int):
        return str(value)
    return '"' + str(value).replace('\\', '\\\\').replace('"', '\\"') + '"'


def rated(counter, min_picks):
    """Win rate smoothed towards 50% (5 virtual games), most picked first for ties."""
    out = []
    for key, (picks, wins) in counter.items():
        if picks >= min_picks:
            out.append({'Picks': picks, 'Wins': wins, 'Rate': round((wins + 2.5) / (picks + 5), 3), 'Key': key})
    return sorted(out, key=lambda e: (-e['Rate'], -e['Picks']))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--replays', default=DEFAULT_REPLAYS)
    ap.add_argument('--archive')
    ap.add_argument('--out', default=os.path.join(ROOT, 'UI', 'InGame', 'SkirmClaudeStats.lua'))
    args = ap.parse_args()

    games, bad = load_games(args.replays)
    rs = replay_stats(games)
    pantheons = pantheon_counts(games)
    if args.archive:
        matches = json.load(open(args.archive, encoding='utf-8'))['matches']
    else:
        req = urllib.request.Request(ARCHIVE_URL, headers={'User-Agent': 'skirm-stats-script'})
        matches = json.load(urllib.request.urlopen(req, timeout=60))['matches']
    used, openers, seconds, belief_counts = archive_stats(matches, mod_texts())

    slots = collections.defaultdict(list)
    for (slot, name), n in belief_counts.most_common():
        slots[slot.lower()].append({'Name': name, 'Picks': n})
    slots['pantheon'] = [{'Name': n, 'Picks': c} for n, c in pantheons.most_common()]

    opener_list = []
    for e in rated(openers, 10):
        follow = [{'Branch': s['Key'][1], 'Picks': s['Picks'], 'Rate': s['Rate']}
                  for s in rated({k: v for k, v in seconds.items() if k[0] == e['Key']}, 5)]
        opener_list.append({'Branch': e['Key'], 'Picks': e['Picks'], 'Rate': e['Rate'], 'Then': follow})

    stats = {
        'Built': datetime.date.today().isoformat(),
        'Games': rs['Games'], 'Matches': used, 'Length': rs['Length'],
        'FirstKill': rs['FirstKill'], 'Fighting': rs['Fighting'],
        'PaceWin': rs['PaceWin'], 'PaceAll': rs['PaceAll'], 'CityTurns': rs['CityTurns'],
        'Wonders': rs['Wonders'], 'Typical': rs['Typical'],
        'Policies': opener_list, 'Beliefs': dict(slots),
    }
    header = ('-- Generated by tools/anthropic/stats/build_stats.py on %s: do not edit by hand.\n'
              '-- %d finished games from local replays (pace, wonders, pantheons; "win" = the player named in the\n'
              '-- victory message), %d archive matches from the last 30 days (policy win rates, beliefs).\n'
              '-- Pace tables are medians per turn of living players.\n' % (stats['Built'], rs['Games'], used))
    text = header + 'SkirmClaudeStats = ' + lua(stats) + ';\n'
    with open(args.out, 'w', encoding='utf-8', newline='\r\n') as f:
        f.write(text)
    print('replay files unreadable: %d, games: %d, archive matches: %d -> %s' % (bad, rs['Games'], used, args.out))


if __name__ == '__main__':
    main()
