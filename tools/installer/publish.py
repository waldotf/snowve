#!/usr/bin/env python3
"""Publishes Malros Mod builds for the installer (MalrosInstaller.ps1).

Uploads a build zip to the generic package registry of the GitLab project FevziVila/snowve-bingusslopification, adds it
to versions.json (next to this script) and uploads that list too; the installer reads it from the registry. With
--installer it zips and uploads the installer itself and records its version, so older installers show a link to it.

  export GITLAB_TOKEN=glpat-...        # personal access token with the "api" scope
  python3 tools/installer/publish.py ~/Downloads/"Malros Mod 8.5.3-B3.zip"
  python3 tools/installer/publish.py --installer
  python3 tools/installer/publish.py ~/Downloads/"Malros Mod 8.5.3-B3.zip" --dry-run   # only shows the entry

The version comes from the zip's top folder ("Malros Mod 8.5.3-B3" -> "8.5.3-B3"), the notes from the start of its
TEST-BUILD.txt up to the "Install" section, unless --version or --notes-file are given. Commit versions.json afterwards.
"""
import argparse
import datetime
import hashlib
import io
import json
import os
import re
import sys
import urllib.error
import urllib.request
import zipfile

PROJECT_API = 'https://gitlab.com/api/v4/projects/87808505'
MOD_PACKAGE = 'malros-mod'
INDEX_PACKAGE = 'malros-mod-index'
INDEX_VERSION = 'index'
INSTALLER_PACKAGE = 'malros-installer'
HERE = os.path.dirname(os.path.abspath(__file__))
INDEX_FILE = os.path.join(HERE, 'versions.json')
INSTALLER_FILES = ['Install Malros Mod.cmd', 'MalrosInstaller.ps1', 'README.txt']
INSTALLER_FOLDER = 'Malros Mod Installer'


def package_url(package, version, file_name):
    return '%s/packages/generic/%s/%s/%s' % (PROJECT_API, package, version, file_name)


def registry_name(name):
    # Generic package file names allow letters, digits, dots, hyphens and underscores.
    return re.sub(r'[^A-Za-z0-9._-]+', '-', name).strip('-')


class Progress(io.RawIOBase):
    """File wrapper that prints the upload progress."""

    def __init__(self, data, label):
        self.data = data
        self.size = len(data) if isinstance(data, bytes) else os.fstat(data.fileno()).st_size
        self.pos = 0
        self.label = label
        self.last = -1

    def readable(self):
        return True

    def read(self, n=-1):
        if isinstance(self.data, bytes):
            chunk = self.data[self.pos:] if n < 0 else self.data[self.pos:self.pos + n]
        else:
            chunk = self.data.read(n)
        self.pos += len(chunk)
        percent = int(100 * self.pos / self.size) if self.size else 100
        if percent != self.last and (percent % 5 == 0 or percent == 100):
            self.last = percent
            sys.stdout.write('\r  %s: %d%%' % (self.label, percent))
            sys.stdout.flush()
            if percent == 100:
                sys.stdout.write('\n')
        return chunk


def upload(url, data, token, label):
    body = Progress(data, label)
    request = urllib.request.Request(url, data=body, method='PUT', headers={
        'PRIVATE-TOKEN': token,
        'Content-Type': 'application/octet-stream',
        'Content-Length': str(body.size),
    })
    try:
        with urllib.request.urlopen(request, timeout=600) as response:
            response.read()
    except urllib.error.HTTPError as e:
        sys.exit('Upload failed (%s %s): %s' % (e.code, e.reason, e.read().decode('utf-8', 'replace')[:500]))


def check_public(url):
    """The installer downloads without a token, so the registry must be readable anonymously."""
    try:
        with urllib.request.urlopen(urllib.request.Request(url, headers={'User-Agent': 'MalrosPublish'}), timeout=60) as r:
            r.read(1)
        return True
    except urllib.error.HTTPError as e:
        print('WARNING: %s cannot be downloaded without a token (%s). In GitLab, set Settings > General > Visibility > '
              'Package registry to "Everyone with access", or the installer cannot download.' % (url, e.code))
        return False


def load_index():
    if os.path.exists(INDEX_FILE):
        with open(INDEX_FILE, encoding='utf-8') as f:
            return json.load(f)
    return {'installer': None, 'versions': []}


def save_index(index):
    with open(INDEX_FILE, 'w', encoding='utf-8', newline='\n') as f:
        json.dump(index, f, indent=2, ensure_ascii=False)
        f.write('\n')


def default_notes(archive, folder):
    try:
        text = archive.read(folder + '/TEST-BUILD.txt').decode('utf-8', 'replace')
    except KeyError:
        return ''
    lines = text.splitlines()
    # Skip the title and its underline, stop at the install steps.
    out = []
    for line in lines[2:]:
        if line.strip() == 'Install':
            break
        out.append(line)
    return '\n'.join(out).strip()


def build_entry(zip_path, version, notes):
    with zipfile.ZipFile(zip_path) as archive:
        names = [i.filename for i in archive.infolist()]
        tops = {n.split('/', 1)[0] for n in names if n}
        if len(tops) != 1:
            sys.exit('The zip must have exactly one top folder, found: %s' % ', '.join(sorted(tops)))
        folder = tops.pop()
        if not any(n == folder + '/MPModsPack.Civ5Pkg' for n in names):
            sys.exit('%s/MPModsPack.Civ5Pkg is missing in the zip.' % folder)
        longest = max(len(n.rstrip('/').replace('/', '\\')) for n in names)
        if notes is None:
            notes = default_notes(archive, folder)
    if not version:
        m = re.match(r'Malros Mod (\S+)$', folder)
        if not m:
            sys.exit('Cannot read the version from the top folder "%s"; give --version.' % folder)
        version = m.group(1)
    sha = hashlib.sha256()
    with open(zip_path, 'rb') as f:
        for chunk in iter(lambda: f.read(1 << 20), b''):
            sha.update(chunk)
    file_name = registry_name(os.path.basename(zip_path))
    return {
        'version': version,
        'date': datetime.date.today().isoformat(),
        'folder': folder,
        'file': file_name,
        'url': package_url(MOD_PACKAGE, version, file_name),
        'size': os.path.getsize(zip_path),
        'sha256': sha.hexdigest(),
        'longest_path': longest,
        'notes': notes,
    }


def installer_version():
    with open(os.path.join(HERE, 'MalrosInstaller.ps1'), encoding='ascii') as f:
        m = re.search(r"^\$InstallerVersion = '([^']+)'", f.read(), re.M)
    return m.group(1)


def installer_zip():
    buffer = io.BytesIO()
    with zipfile.ZipFile(buffer, 'w', zipfile.ZIP_DEFLATED) as archive:
        for name in INSTALLER_FILES:
            archive.write(os.path.join(HERE, name), INSTALLER_FOLDER + '/' + name)
    return buffer.getvalue()


def main():
    parser = argparse.ArgumentParser(description=__doc__.split('\n\n')[0])
    parser.add_argument('zip', nargs='?', help='build zip, e.g. "Malros Mod 8.5.3-B3.zip"')
    parser.add_argument('--version', help='version shown in the installer (default: from the top folder)')
    parser.add_argument('--notes-file', help='text file with the notes shown for this build')
    parser.add_argument('--installer', action='store_true', help='also upload the installer itself')
    parser.add_argument('--dry-run', action='store_true', help='show what would be published, upload nothing')
    args = parser.parse_args()
    if not args.zip and not args.installer:
        parser.error('give a build zip, --installer, or both')

    index = load_index()
    token = os.environ.get('GITLAB_TOKEN', '')
    if not args.dry_run and not token:
        sys.exit('Set GITLAB_TOKEN to a GitLab personal access token with the "api" scope.')

    if args.zip:
        notes = None
        if args.notes_file:
            with open(args.notes_file, encoding='utf-8') as f:
                notes = f.read().strip()
        entry = build_entry(os.path.expanduser(args.zip), args.version, notes)
        shown = dict(entry)
        shown['notes'] = (entry['notes'][:300] + '...') if len(entry['notes']) > 300 else entry['notes']
        print(json.dumps(shown, indent=2, ensure_ascii=False))
        if not args.dry_run:
            with open(os.path.expanduser(args.zip), 'rb') as f:
                upload(entry['url'], f, token, entry['file'])
            index['versions'] = [entry] + [v for v in index.get('versions', []) if v['version'] != entry['version']]

    if args.installer:
        version = installer_version()
        name = registry_name(INSTALLER_FOLDER) + '.zip'
        url = package_url(INSTALLER_PACKAGE, version, name)
        print('Installer %s -> %s' % (version, url))
        if not args.dry_run:
            upload(url, installer_zip(), token, name)
            index['installer'] = {'version': version, 'url': url}

    if args.dry_run:
        print('Dry run: nothing uploaded, versions.json unchanged.')
        return
    save_index(index)
    data = (json.dumps(index, indent=2, ensure_ascii=False) + '\n').encode('utf-8')
    index_url = package_url(INDEX_PACKAGE, INDEX_VERSION, 'versions.json')
    upload(index_url, data, token, 'versions.json')
    check_public(index_url)
    print('Done. Commit tools/installer/versions.json.')


if __name__ == '__main__':
    main()
