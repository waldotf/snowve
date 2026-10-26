#!/usr/bin/env python3
"""Publishes Malros Mod builds for the installer (MalrosInstaller.ps1).

Normally GitLab CI runs it (.gitlab-ci.yml) when a tag such as 8.5.3-B3.3 is pushed: --tag zips the tagged tree like
the test builds (without tools/, Map Pack/ and the git files, plus a TEST-BUILD.txt from the tag message and
INSTALL.txt), publishes it, creates a release and publishes the installer if its version is new. A tag such as
installer-1.1 publishes only the installer (its $InstallerVersion must match) with a release of its own. CI uploads with
its job token, so nobody needs a token of their own.

Uploads a build zip and its info.json (version, notes, size, SHA-256, longest path) to the generic package registry of
the GitLab project FevziVila/snowve-bingusslopification. The installer lists the packages through the GitLab API, so
there is no list of builds to keep: a build deleted in the registry is gone from the installer too. With --installer it
zips and uploads the installer itself; older installers then show a link to the newest one.

By hand, uploads use a deploy token of this project (Settings > Repository > Deploy tokens, scope
write_package_registry). It reaches nothing else of the account.

  export GITLAB_DEPLOY_USER=gitlab+deploy-token-...  GITLAB_DEPLOY_TOKEN=gldt-...
  python3 tools/installer/publish.py ~/Downloads/"Malros Mod 8.5.3-B3.zip"
  python3 tools/installer/publish.py --installer
  python3 tools/installer/publish.py ~/Downloads/"Malros Mod 8.5.3-B3.zip" --dry-run   # only shows info.json

The version comes from the zip's top folder ("Malros Mod 8.5.3-B3" -> "8.5.3-B3"), the notes from the start of its
TEST-BUILD.txt up to the "Install" section, unless --version or --notes-file are given.
"""
import argparse
import base64
import datetime
import hashlib
import io
import json
import os
import re
import subprocess
import sys
import tempfile
import urllib.error
import urllib.parse
import urllib.request
import zipfile

PROJECT_API = 'https://gitlab.com/api/v4/projects/87808505'
MOD_PACKAGE = 'malros-mod'
INSTALLER_PACKAGE = 'malros-installer'
INFO_FILE = 'info.json'
INSTALLER_TAG = 'installer-'
HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
# Left out of the build zips, like in the test builds made by hand.
EXCLUDED = ['tools', 'Map Pack', '.gitignore', '.gitlab-ci.yml']
INSTALLER_FILES = ['Install Malros Mod.cmd', 'MalrosInstaller.ps1', 'README.txt']
INSTALLER_FOLDER = 'Malros Mod Installer'


def package_url(package, version, file_name):
    return '%s/packages/generic/%s/%s/%s' % (PROJECT_API, package, urllib.parse.quote(version, safe=''),
                                            urllib.parse.quote(file_name, safe=''))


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


def auth_headers():
    """CI's job token, or a deploy token from the environment."""
    if os.environ.get('CI_JOB_TOKEN'):
        return {'JOB-TOKEN': os.environ['CI_JOB_TOKEN']}
    user = os.environ.get('GITLAB_DEPLOY_USER', '')
    token = os.environ.get('GITLAB_DEPLOY_TOKEN', '')
    if not (user and token):
        sys.exit('Set GITLAB_DEPLOY_USER and GITLAB_DEPLOY_TOKEN to a deploy token of the project with the '
                 '"write_package_registry" scope (Settings > Repository > Deploy tokens).')
    return {'Authorization': 'Basic ' + base64.b64encode(('%s:%s' % (user, token)).encode('utf-8')).decode('ascii')}


def upload(url, data, auth, label):
    body = Progress(data, label)
    request = urllib.request.Request(url, data=body, method='PUT', headers=dict(auth, **{
        'Content-Type': 'application/octet-stream',
        'Content-Length': str(body.size),
    }))
    try:
        with urllib.request.urlopen(request, timeout=600) as response:
            response.read()
    except urllib.error.HTTPError as e:
        sys.exit('Upload failed (%s %s): %s' % (e.code, e.reason, e.read().decode('utf-8', 'replace')[:500]))


def exists(url):
    try:
        with urllib.request.urlopen(urllib.request.Request(url, headers={'User-Agent': 'MalrosPublish'}), timeout=60) as r:
            r.read(1)
        return True
    except urllib.error.HTTPError as e:
        if e.code == 404:
            return False
        raise


def newest_version(package):
    """The version of the package uploaded last, or None."""
    url = '%s/packages?package_type=generic&package_name=%s&status=default&order_by=created_at&sort=desc&per_page=100' % (
        PROJECT_API, package)
    with urllib.request.urlopen(urllib.request.Request(url, headers={'User-Agent': 'MalrosPublish'}), timeout=60) as r:
        packages = json.load(r)
    # The name filter also matches longer names.
    return next((p['version'] for p in packages if p['name'] == package), None)


def release_links(installer_version, build_version):
    """Links to the installer and the build. Every release, of a build or of the installer, has both with fixed paths,
    so .../-/releases/permalink/latest/downloads/Malros-Mod-Installer.zip and .../Malros-Mod.zip always give the
    files of the newest release."""
    links = []
    if installer_version:
        name = registry_name(INSTALLER_FOLDER) + '.zip'
        links.append({'name': 'Malros Mod Installer %s (recommended)' % installer_version, 'link_type': 'package',
                      'url': package_url(INSTALLER_PACKAGE, installer_version, name),
                      'direct_asset_path': '/Malros-Mod-Installer.zip'})
    if build_version:
        try:
            with urllib.request.urlopen(package_url(MOD_PACKAGE, build_version, INFO_FILE), timeout=60) as r:
                file_name = json.load(r)['file']
        except urllib.error.HTTPError:
            file_name = None
        if file_name:
            links.append({'name': file_name, 'link_type': 'package',
                          'url': package_url(MOD_PACKAGE, build_version, file_name),
                          'direct_asset_path': '/Malros-Mod.zip'})
    return links


def create_release(tag, name, notes, links, auth):
    """A release of the tag. Only CI's job token may create it."""
    body = json.dumps({
        'tag_name': tag,
        'name': name,
        'description': notes or name,
        'assets': {'links': links},
    }).encode('utf-8')
    request = urllib.request.Request(PROJECT_API + '/releases', data=body, method='POST',
                                     headers=dict(auth, **{'Content-Type': 'application/json'}))
    try:
        with urllib.request.urlopen(request, timeout=60) as response:
            response.read()
        print('Created the release ' + name)
    except urllib.error.HTTPError as e:
        # The files are published either way; a release that exists already (a re-run job) is fine.
        print('WARNING: no release created (%s %s): %s' % (e.code, e.reason, e.read().decode('utf-8', 'replace')[:300]))


def check_public(url):
    """The installer downloads without a token, so the registry must be readable anonymously."""
    try:
        with urllib.request.urlopen(urllib.request.Request(url, headers={'User-Agent': 'MalrosPublish'}), timeout=60) as r:
            r.read(1)
    except urllib.error.HTTPError as e:
        print('WARNING: %s cannot be downloaded without a token (%s). In GitLab, set Settings > General > Visibility > '
              'Package registry to "Everyone with access", or the installer cannot download.' % (url, e.code))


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


def git(*args):
    return subprocess.run(['git'] + list(args), cwd=REPO, check=True, stdout=subprocess.PIPE).stdout.decode('utf-8')


def tag_notes(tag):
    """The tag message (CI passes it in the environment, where the tag may only exist as the checked-out commit)."""
    notes = os.environ.get('CI_COMMIT_TAG_MESSAGE') if os.environ.get('CI_COMMIT_TAG') == tag else None
    if notes is None:
        notes = git('tag', '-l', '--format=%(contents)', tag)
    # Drop a signature, if the tag has one.
    return notes.split('-----BEGIN', 1)[0].strip()


def tag_zip(tag, out_dir):
    """Zips the tree of the tag like a test build; returns the zip's path and the notes (the tag message)."""
    version = tag[1:] if re.match(r'^v\d', tag) else tag
    folder = 'Malros Mod ' + version
    # In CI the tag may only exist as the checked-out commit.
    ref = os.environ['CI_COMMIT_SHA'] if os.environ.get('CI_COMMIT_TAG') == tag else tag
    notes = tag_notes(tag)
    zip_path = os.path.join(out_dir, folder + '.zip')
    print('Zipping %s as "%s"...' % (tag, folder))
    git('archive', '--format=zip', '-9', '--prefix=' + folder + '/', '-o', zip_path, ref, '--', '.',
        *[':(exclude)' + e for e in EXCLUDED])
    with open(os.path.join(HERE, 'INSTALL.txt'), encoding='utf-8') as f:
        install = f.read().strip()
    title = folder
    text = '%s\n%s\n\n%s\n\n%s\n' % (title, '=' * len(title), notes, install.replace('{folder}', folder))
    with zipfile.ZipFile(zip_path, 'a', zipfile.ZIP_DEFLATED) as archive:
        archive.writestr(folder + '/TEST-BUILD.txt', text.replace('\n', '\r\n'))
    return zip_path, version, notes


def build_info(zip_path, version, notes):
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
    if not re.match(r'^[\w+.-]+$', version) or '..' in version:
        sys.exit('The version "%s" may only have letters, digits, ".", "+", "-" and "_".' % version)
    sha = hashlib.sha256()
    with open(zip_path, 'rb') as f:
        for chunk in iter(lambda: f.read(1 << 20), b''):
            sha.update(chunk)
    return {
        'version': version,
        'date': datetime.date.today().isoformat(),
        'folder': folder,
        'file': registry_name(os.path.basename(zip_path)),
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
    parser.add_argument('--tag', help='zip and publish the tree of this git tag, create a release and publish the '
                                      'installer if its version is new (what CI runs); with a tag such as '
                                      'installer-1.1 only the installer')
    parser.add_argument('--version', help='version shown in the installer (default: from the top folder)')
    parser.add_argument('--notes-file', help='text file with the notes shown for this build')
    parser.add_argument('--installer', action='store_true', help='also upload the installer itself')
    parser.add_argument('--dry-run', action='store_true', help='show what would be published, upload nothing')
    args = parser.parse_args()
    if not args.zip and not args.installer and not args.tag:
        parser.error('give a build zip, --tag, --installer, or a combination')
    if args.zip and args.tag:
        parser.error('give a build zip or --tag, not both')

    installer_tag = args.tag if args.tag and args.tag.startswith(INSTALLER_TAG) else None
    if installer_tag:
        if installer_tag[len(INSTALLER_TAG):] != installer_version():
            sys.exit('The tag %s does not match $InstallerVersion = %s in MalrosInstaller.ps1.' % (
                installer_tag, installer_version()))
        args.tag = None
        args.installer = True

    auth = {} if args.dry_run else auth_headers()
    temp = tempfile.TemporaryDirectory()
    zip_path = os.path.expanduser(args.zip) if args.zip else None
    version = args.version
    notes = None
    if args.notes_file:
        with open(args.notes_file, encoding='utf-8') as f:
            notes = f.read().strip()
    if args.tag:
        zip_path, tag_version, zip_notes = tag_zip(args.tag, temp.name)
        version = version or tag_version
        if notes is None:
            notes = zip_notes

    if zip_path:
        info = build_info(zip_path, version, notes)
        shown = dict(info)
        shown['notes'] = (info['notes'][:300] + '...') if len(info['notes']) > 300 else info['notes']
        print(json.dumps(shown, indent=2, ensure_ascii=False))
        if not args.dry_run:
            with open(zip_path, 'rb') as f:
                upload(package_url(MOD_PACKAGE, info['version'], info['file']), f, auth, info['file'])
            # info.json last: the installer skips a build without it, so a half-finished upload is not offered.
            info_url = package_url(MOD_PACKAGE, info['version'], INFO_FILE)
            upload(info_url, (json.dumps(info, indent=2, ensure_ascii=False) + '\n').encode('utf-8'), auth, INFO_FILE)
            check_public(info_url)

    if args.installer or args.tag:
        version = installer_version()
        name = registry_name(INSTALLER_FOLDER) + '.zip'
        url = package_url(INSTALLER_PACKAGE, version, name)
        if (not args.installer or installer_tag) and not args.dry_run and exists(url):
            print('Installer %s is published already.' % version)
        else:
            print('Installer %s -> %s' % (version, url))
            if not args.dry_run:
                upload(url, installer_zip(), auth, name)
                check_public(url)
        # After the installer, which the release links to. Both kinds of release link the newest build and the newest
        # installer, so the permalinks of the latest release give both.
        if 'JOB-TOKEN' in auth and (args.tag or installer_tag):
            if installer_tag:
                create_release(installer_tag, 'Malros Mod Installer ' + version, tag_notes(installer_tag),
                               release_links(version, newest_version(MOD_PACKAGE)), auth)
            else:
                create_release(info['version'], 'Malros Mod ' + info['version'], info['notes'],
                               release_links(newest_version(INSTALLER_PACKAGE), info['version']), auth)

    print('Dry run: nothing uploaded.' if args.dry_run else 'Done.')


if __name__ == '__main__':
    main()
