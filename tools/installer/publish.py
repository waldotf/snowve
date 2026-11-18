#!/usr/bin/env python3
"""Publishes a Malros Mod build from a git tag; GitLab CI runs it (.gitlab-ci.yml) when a tag is pushed.

  python3 tools/installer/publish.py --tag 8.5.3-B3.3             # what CI runs
  python3 tools/installer/publish.py --tag 8.5.3-B3.3 --dry-run   # zip locally, show info.json, upload nothing

It zips the tagged tree like the test builds (top folder "Malros Mod <tag>" with the Defiance maps in
Maps/, which the installer copies to Assets\\Maps, without tools/ and the git files, plus a TEST-BUILD.txt from the tag message and INSTALL.txt) and uploads the zip and its info.json (size, SHA-256,
longest path, notes) to the generic package registry of FevziVila/snowve-bingusslopification. It publishes the installer
too if its $InstallerVersion is not there yet, and creates a release of the tag with links to both (or updates the
release, if the tag was moved to a fixed commit and pushed again). The installer
(MalrosInstaller.ps1) offers the builds that have a release, so deleting a release takes its build out of the installer.
CI uploads with its job token; nobody needs a token of their own.
"""
import argparse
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
HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
# Left out of the build zips, like in the test builds made by hand.
EXCLUDED = ['tools', 'tests', '.gitignore', '.gitlab-ci.yml']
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
    """CI's job token. Only it may create releases."""
    if not os.environ.get('CI_JOB_TOKEN'):
        sys.exit('Only GitLab CI publishes (CI_JOB_TOKEN is not set). Push a tag, or use --dry-run.')
    return {'JOB-TOKEN': os.environ['CI_JOB_TOKEN']}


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


def create_release(info, installer_version, installer_url, auth):
    """A release of the tag with the notes and links to the zip and the installer. The links have fixed paths, so
    .../-/releases/permalink/latest/downloads/Malros-Mod-Installer.zip (and .../Malros-Mod.zip) always give the files of
    the newest release. The installer reads the newest installer version from the URL of the first link."""
    links = [
        {'name': 'Malros Mod Installer %s (recommended)' % installer_version, 'link_type': 'package', 'url': installer_url,
         'direct_asset_path': '/Malros-Mod-Installer.zip'},
        {'name': info['file'], 'link_type': 'package', 'url': package_url(MOD_PACKAGE, info['version'], info['file']),
         'direct_asset_path': '/Malros-Mod.zip'},
    ]
    release = {
        'tag_name': info['version'],
        'name': 'Malros Mod ' + info['version'],
        'description': info['notes'] or info['version'],
    }
    try:
        api('POST', '/releases', auth, dict(release, assets={'links': links}))
        print('Created the release ' + info['version'])
    except urllib.error.HTTPError as e:
        if e.code != 409:
            # Without a release the installer does not offer the build.
            sys.exit('No release created (%s %s): %s' % (e.code, e.reason, e.read().decode('utf-8', 'replace')[:300]))
        update_release(release, links, auth)


def api(method, path, auth, data=None):
    body = None if data is None else json.dumps(data).encode('utf-8')
    request = urllib.request.Request(PROJECT_API + path, data=body, method=method,
                                     headers=dict(auth, **{'Content-Type': 'application/json'}))
    with urllib.request.urlopen(request, timeout=60) as response:
        text = response.read().decode('utf-8')
    return json.loads(text) if text.strip() else None


def update_release(release, links, auth):
    """The tag was moved to a fixed commit and published again: the release keeps its tag, gets the new notes, and its
    links point to the files uploaded now (a newer installer, for example). The new zip and info.json have the same
    names as the first ones; the package registry then serves the newest upload."""
    tag = '/releases/' + urllib.parse.quote(release['tag_name'], safe='')
    try:
        api('PUT', tag, auth, {'name': release['name'], 'description': release['description']})
        existing = api('GET', tag + '/assets/links', auth) or []
        for link in links:
            # The API returns the path only inside direct_asset_url (.../-/releases/<tag>/downloads/Malros-Mod.zip).
            same = [l for l in existing if (l.get('direct_asset_url') or '').endswith('/downloads' + link['direct_asset_path'])
                    or l.get('direct_asset_path') == link['direct_asset_path'] or l.get('name') == link['name']]
            if same:
                api('PUT', '%s/assets/links/%s' % (tag, same[0]['id']), auth, link)
            else:
                api('POST', tag + '/assets/links', auth, link)
        print('Updated the existing release ' + release['tag_name'])
    except urllib.error.HTTPError as e:
        sys.exit('The release %s exists, but could not be updated (%s %s): %s. Edit its notes and links in GitLab '
                 '(Deploy > Releases).' % (release['tag_name'], e.code, e.reason, e.read().decode('utf-8', 'replace')[:300]))


def check_public(url):
    """The installer downloads without a token, so the registry must be readable anonymously."""
    try:
        with urllib.request.urlopen(urllib.request.Request(url, headers={'User-Agent': 'MalrosPublish'}), timeout=60) as r:
            r.read(1)
    except urllib.error.HTTPError as e:
        print('WARNING: %s cannot be downloaded without a token (%s). In GitLab, set Settings > General > Visibility > '
              'Package registry to "Everyone with access", or the installer cannot download.' % (url, e.code))


def git(*args):
    return subprocess.run(['git'] + list(args), cwd=REPO, check=True, stdout=subprocess.PIPE).stdout.decode('utf-8')


def tag_zip(tag, out_dir):
    """Zips the tree of the tag like a test build; returns the zip's path and the notes (the tag message)."""
    version = tag[1:] if re.match(r'^v\d', tag) else tag
    folder = 'Malros Mod ' + version
    # In CI the tag may only exist as the checked-out commit.
    ref = os.environ['CI_COMMIT_SHA'] if os.environ.get('CI_COMMIT_TAG') == tag else tag
    notes = os.environ.get('CI_COMMIT_TAG_MESSAGE') if os.environ.get('CI_COMMIT_TAG') == tag else None
    if notes is None:
        notes = git('tag', '-l', '--format=%(contents)', tag)
    # Drop a signature, if the tag has one.
    notes = notes.split('-----BEGIN', 1)[0].strip()
    # Guards against a tag on the wrong commit: the version bump must be in it.
    package = git('show', ref + ':MPModsPack.Civ5Pkg')
    if 'Malros %s<' % version not in package:
        sys.exit('MPModsPack.Civ5Pkg of %s does not name version %s ("MP ModsPack - Malros %s"). Tag the commit with '
                 'the version bump.' % (tag, version, version))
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
        folder = names[0].split('/', 1)[0]
        if not any(n == folder + '/MPModsPack.Civ5Pkg' for n in names):
            sys.exit('%s/MPModsPack.Civ5Pkg is missing in the zip.' % folder)
        longest = max(len(n.rstrip('/').replace('/', '\\')) for n in names)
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


def installer_published(url):
    """Whether the installer zip at url has the same files as this checkout."""
    if not exists(url):
        return False
    with urllib.request.urlopen(urllib.request.Request(url, headers={'User-Agent': 'MalrosPublish'}), timeout=120) as r:
        published = zipfile.ZipFile(io.BytesIO(r.read()))
    for name in INSTALLER_FILES:
        with open(os.path.join(HERE, name), 'rb') as f:
            try:
                if published.read(INSTALLER_FOLDER + '/' + name) != f.read():
                    return False
            except KeyError:
                return False
    return True


def main():
    parser = argparse.ArgumentParser(description=__doc__.split('\n\n')[0])
    parser.add_argument('--tag', required=True, help='the git tag to publish, e.g. 8.5.3-B3.3')
    parser.add_argument('--dry-run', action='store_true', help='zip and show info.json, upload nothing')
    args = parser.parse_args()

    auth = {} if args.dry_run else auth_headers()
    temp = tempfile.TemporaryDirectory()
    zip_path, version, notes = tag_zip(args.tag, temp.name)
    info = build_info(zip_path, version, notes)
    shown = dict(info)
    shown['notes'] = (info['notes'][:300] + '...') if len(info['notes']) > 300 else info['notes']
    print(json.dumps(shown, indent=2, ensure_ascii=False))

    installer = installer_version()
    name = registry_name(INSTALLER_FOLDER) + '.zip'
    installer_url = package_url(INSTALLER_PACKAGE, installer, name)
    if args.dry_run:
        print('Dry run: nothing uploaded.')
        return

    with open(zip_path, 'rb') as f:
        upload(package_url(MOD_PACKAGE, info['version'], info['file']), f, auth, info['file'])
    info_url = package_url(MOD_PACKAGE, info['version'], INFO_FILE)
    upload(info_url, (json.dumps(info, indent=2, ensure_ascii=False) + '\n').encode('utf-8'), auth, INFO_FILE)
    check_public(info_url)
    if installer_published(installer_url):
        print('Installer %s is published already.' % installer)
    else:
        # A fix under the same version replaces the published zip: the registry serves the newest upload.
        upload(installer_url, installer_zip(), auth, name)
        check_public(installer_url)
    # Last: the installer offers a build once its release exists.
    create_release(info, installer, installer_url, auth)
    print('Done.')


if __name__ == '__main__':
    main()
