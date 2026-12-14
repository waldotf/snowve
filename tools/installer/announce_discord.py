#!/usr/bin/env python3
"""Announces a published Malros Mod build in Discord; GitLab CI runs it (.gitlab-ci.yml) after publish.py.

  python3 tools/installer/announce_discord.py --tag 8.5.3-B3.3             # what CI runs
  python3 tools/installer/announce_discord.py --tag 8.5.3-B3.3 --dry-run   # print the messages, send nothing

It posts the tag message (the build's notes, the same text as the release) to the Discord webhook in the CI/CD
variable DISCORD_RELEASE_WEBHOOK: one embed titled "Malros Mod <tag>" that links to the release, first a direct
download link to this version's zip (with its size from the build's info.json; a click starts the download, no GitLab
page in between), how to install it by hand and a link to the installer as the other way, then the notes (### headings
become bold lines). Long notes are split into several embeds, and into several messages if they pass Discord's limits. Nobody is pinged. If the release was created more than an hour
before (the tag was moved to a fixed commit and pushed again), the title says "updated" instead.
"""
import argparse
import datetime
import json
import os
import re
import subprocess
import sys
import urllib.error
import urllib.parse
import urllib.request

PROJECT_URL = 'https://gitlab.com/FevziVila/snowve-bingusslopification'
PROJECT_API = 'https://gitlab.com/api/v4/projects/87808505'
INSTALLER_URL = PROJECT_URL + '/-/releases/permalink/latest/downloads/Malros-Mod-Installer.zip'
HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
# Discord's limits: 4096 characters in an embed's description, 6000 in all embeds of a message, 10 embeds a message.
# Kept a little below them.
EMBED_TEXT = 4000
MESSAGE_TEXT = 5800
MESSAGE_EMBEDS = 10
COLOR = 0xC9A227
# A moved tag publishes again; a release older than this is announced as updated.
UPDATED_AFTER = datetime.timedelta(hours=1)
USER_AGENT = 'MalrosReleaseAnnounce (gitlab-ci, 1.0)'


def tag_notes(tag):
    """The tag message, like publish.py reads it."""
    notes = os.environ.get('CI_COMMIT_TAG_MESSAGE') if os.environ.get('CI_COMMIT_TAG') == tag else None
    if notes is None:
        notes = subprocess.run(['git', 'tag', '-l', '--format=%(contents)', tag], cwd=REPO, check=True,
                               stdout=subprocess.PIPE).stdout.decode('utf-8')
    return notes.split('-----BEGIN', 1)[0].strip()


def discord_markdown(notes):
    """Headings as bold lines: Discord shows # headings in messages, but not everywhere in embeds."""
    lines = []
    for line in notes.splitlines():
        heading = re.match(r'^#{1,6}\s+(.*?)\s*#*\s*$', line)
        lines.append('**%s**' % heading.group(1) if heading else line.rstrip())
    return re.sub(r'\n{3,}', '\n\n', '\n'.join(lines)).strip()


def chunks(text, limit):
    """Splits the text into parts of at most limit characters: at blank lines (between sections and paragraphs),
    else at line ends, else anywhere."""
    parts = []
    current = ''
    for block in text.split('\n\n'):
        candidate = current + '\n\n' + block if current else block
        if len(candidate) <= limit:
            current = candidate
            continue
        if current:
            parts.append(current)
        current = ''
        for line in block.split('\n'):
            while len(line) > limit:
                if current:
                    parts.append(current)
                    current = ''
                parts.append(line[:limit])
                line = line[limit:]
            candidate = current + '\n' + line if current else line
            if len(candidate) <= limit:
                current = candidate
            else:
                parts.append(current)
                current = line
    if current:
        parts.append(current)
    return parts


def release_created(tag):
    """When the release of the tag was created, or None if that cannot be read."""
    try:
        request = urllib.request.Request(PROJECT_API + '/releases/' + urllib.parse.quote(tag, safe=''),
                                         headers={'User-Agent': USER_AGENT})
        with urllib.request.urlopen(request, timeout=60) as response:
            created = json.loads(response.read().decode('utf-8'))['created_at']
        return datetime.datetime.fromisoformat(created.replace('Z', '+00:00'))
    except Exception as e:  # The announcement still goes out, as a new build.
        print('Could not read the release (%s); announcing it as new.' % e)
        return None


def build_info(version):
    """The build's info.json from the package registry (publish.py uploaded it), or None."""
    url = '%s/packages/generic/malros-mod/%s/info.json' % (PROJECT_API, urllib.parse.quote(version, safe=''))
    try:
        with urllib.request.urlopen(urllib.request.Request(url, headers={'User-Agent': USER_AGENT}), timeout=60) as r:
            return json.loads(r.read().decode('utf-8'))
    except Exception as e:  # The link still works without the size.
        print('Could not read info.json (%s); announcing the download without its size.' % e)
        return None


def download_block(tag, info):
    """Direct link to this version's zip (the release link redirects to the file, so the browser just saves it),
    the steps by hand and the installer as the other way."""
    url = PROJECT_URL + '/-/releases/' + urllib.parse.quote(tag, safe='') + '/downloads/Malros-Mod.zip'
    name = (info or {}).get('file') or 'Malros-Mod.zip'
    size = (info or {}).get('size')
    return '\n'.join([
        '**Download:** [%s](%s)%s' % (name, url, ' (%d MB)' % round(size / 2 ** 20) if size else ''),
        "**Install by hand:** remove your old Malros Mod folder from `...\\Sid Meier's Civilization V\\Assets\\DLC`, "
        "copy the folder from the zip there, then delete the contents of "
        "`Documents\\My Games\\Sid Meier's Civilization 5\\cache`.",
        '**Or** let the [Malros Mod Installer](%s) do it.' % INSTALLER_URL,
    ])


def messages(tag, notes, updated, info=None):
    version = tag[1:] if re.match(r'^v\d', tag) else tag
    title = 'Malros Mod %s%s' % (version, ' updated' if updated else '')
    download = download_block(tag, info)
    body = discord_markdown(notes)
    parts = chunks(download + '\n\n' + body if body else download, EMBED_TEXT - len(title))
    embeds = [{'description': part, 'color': COLOR} for part in parts]
    embeds[0]['title'] = title
    embeds[0]['url'] = PROJECT_URL + '/-/releases/' + urllib.parse.quote(tag, safe='')
    result = []
    for embed in embeds:
        size = len(embed.get('title', '')) + len(embed['description'])
        if (not result or len(result[-1]['embeds']) >= MESSAGE_EMBEDS
                or sum(len(e.get('title', '')) + len(e['description']) for e in result[-1]['embeds']) + size
                > MESSAGE_TEXT):
            result.append({'embeds': [], 'allowed_mentions': {'parse': []}})
        result[-1]['embeds'].append(embed)
    return result


def post(webhook, message):
    url = webhook + ('&' if '?' in webhook else '?') + 'wait=true'
    request = urllib.request.Request(url, data=json.dumps(message).encode('utf-8'), method='POST', headers={
        'Content-Type': 'application/json',
        'User-Agent': USER_AGENT,
    })
    try:
        with urllib.request.urlopen(request, timeout=60) as response:
            response.read()
    except urllib.error.HTTPError as e:
        # The webhook URL is a secret: it is never printed.
        sys.exit('Discord refused the message (%s %s): %s' % (e.code, e.reason, e.read().decode('utf-8', 'replace')[:500]))


def main():
    parser = argparse.ArgumentParser(description=__doc__.split('\n\n')[0])
    parser.add_argument('--tag', required=True, help='the published tag, e.g. 8.5.3-B3.3')
    parser.add_argument('--dry-run', action='store_true', help='print the messages instead of sending them')
    args = parser.parse_args()

    created = None if args.dry_run else release_created(args.tag)
    updated = created is not None and datetime.datetime.now(datetime.timezone.utc) - created > UPDATED_AFTER
    version = args.tag[1:] if re.match(r'^v\d', args.tag) else args.tag
    result = messages(args.tag, tag_notes(args.tag), updated, build_info(version))
    if args.dry_run:
        sys.stdout.reconfigure(encoding='utf-8')
        print(json.dumps(result, indent=2, ensure_ascii=False))
        return
    webhook = os.environ.get('DISCORD_RELEASE_WEBHOOK', '').strip()
    if not webhook:
        sys.exit('DISCORD_RELEASE_WEBHOOK is not set (Settings > CI/CD > Variables).')
    for message in result:
        post(webhook, message)
    print('Announced %s in Discord (%d message%s).' % (args.tag, len(result), '' if len(result) == 1 else 's'))


if __name__ == '__main__':
    main()
