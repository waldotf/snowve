"""Summarise the Anthropic terminal's per-turn pace lines from Lua.log.

Each turn the terminal writes "SkirmClaude pace: turn N | cities a/b | ..." (actual/winners' median). This prints one
row per turn and, at the end, how far behind or ahead the player was on average per value from turn 40 on.

Usage: python tools/anthropic/stats/pace_report.py [path/to/Lua.log]
"""
import os
import re
import sys

DEFAULT_LOG = os.path.join(os.path.expanduser('~'), 'OneDrive', 'Dokumente', 'My Games',
                           "Sid Meier's Civilization 5", 'Logs', 'Lua.log')
KEYS = ['cities', 'pop', 'workers', 'science', 'culture', 'production', 'gold', 'faith', 'policies', 'might']


def main():
    path = sys.argv[1] if len(sys.argv) > 1 else DEFAULT_LOG
    rows = {}
    for line in open(path, encoding='utf-8', errors='replace'):
        if 'SkirmClaude pace:' not in line:
            continue
        parts = [p.strip() for p in line.split('SkirmClaude pace:', 1)[1].split('|')]
        turn = int(parts[0].split()[1])
        row = {}
        for p in parts[1:]:
            m = re.match(r'(\w+) (\S+?)(?:/(\S+))?$', p)
            if m:
                row[m.group(1)] = (m.group(2), m.group(3))
        rows[turn] = row  # a reload repeats turns: keep the last line
    if not rows:
        print('no pace lines in', path)
        return
    print('turn ' + ' '.join('%12s' % k for k in KEYS) + '  happy  mode')
    ratios = {k: [] for k in KEYS}
    for turn in sorted(rows):
        row = rows[turn]
        cells = []
        for k in KEYS:
            actual, target = row.get(k, ('?', '-'))
            cells.append('%12s' % ('%s/%s' % (actual, target)))
            try:
                if turn >= 40 and float(target) > 0:
                    ratios[k].append(float(actual) / float(target))
            except (TypeError, ValueError):
                pass
        print('%4d ' % turn + ' '.join(cells) + '  %5s  %s' % (row.get('happiness', ('?',))[0], row.get('mode', ('?',))[0]))
    print('\naverage actual/winners from turn 40:')
    for k in KEYS:
        if ratios[k]:
            print('  %-10s %4.0f%%' % (k, 100 * sum(ratios[k]) / len(ratios[k])))


if __name__ == '__main__':
    main()
