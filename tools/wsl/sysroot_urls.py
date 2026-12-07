#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# Adapted from fetch-sysroot.py of ducvd89/Bloodborne-android-rebuild-tool (GPL-3.0-or-later): the same
# package resolution, but it only writes the .deb URLs that are not downloaded yet, one per line, to
# <dest>/.debs/urls.txt.
#
# Why: archive.ubuntu.com (behind Cloudflare) answers 403 to Python's default urllib client for pool
# files, while it serves the index files to it and serves the pool to curl. build_rebuild_tool.sh
# downloads the listed files with curl into the folder fetch-sysroot.py reads. fetch-sysroot.py skips
# a .deb that is already there, so it then only unpacks.
# Usage: python3 sysroot_urls.py <sysroot dest>
import gzip, os, re, sys, urllib.request

DEST = os.path.abspath(sys.argv[1])
MIRROR = 'https://archive.ubuntu.com/ubuntu'
SUITES = ['jammy-security', 'jammy-updates', 'jammy']
WANT = ['libc6-dev', 'libstdc++-12-dev', 'libgcc-12-dev', 'linux-libc-dev', 'libx11-dev', 'libxext-dev', 'libxcursor-dev', 'libxi-dev', 'libxfixes-dev',
        'libxrandr-dev', 'libxss-dev', 'libxtst-dev', 'libxkbcommon-dev', 'libwayland-dev', 'libdbus-1-dev', 'libxrender-dev', 'x11proto-dev', 'libgl-dev', 'libegl-dev', 'libgles-dev', 'libglx-dev', 'libopengl-dev', 'libfribidi-dev', 'libdecor-0-dev']
SKIP = {'debconf', 'dpkg', 'perl-base', 'libc-dev-bin', 'libc-bin', 'gcc-12', 'cpp-12'}


def fetch(url):
    with urllib.request.urlopen(url, timeout=60) as r:
        return r.read()


pk = {}
for suite in SUITES:
    for comp in ('main', 'universe'):
        data = gzip.decompress(fetch(f'{MIRROR}/dists/{suite}/{comp}/binary-amd64/Packages.gz')).decode()
        for block in data.split('\n\n'):
            f = dict(re.findall(r'^([A-Za-z-]+): (.*)$', block, re.M))
            if 'Package' in f and f['Package'] not in pk:
                pk[f['Package']] = f
provides = {}
for name, f in pk.items():
    for p in re.split(r',\s*', f.get('Provides', '')):
        if p:
            provides.setdefault(p.split(' ')[0], name)
need, todo = {}, list(WANT)
while todo:
    n = todo.pop()
    if n in need or n in SKIP:
        continue
    n = n if n in pk else provides.get(n)
    if not n or n in need or n in SKIP:
        continue
    need[n] = pk[n]
    for dep in re.split(r',\s*', pk[n].get('Depends', '')):
        alt = dep.split('|')[0].strip().split(' ')[0].split(':')[0]
        if alt:
            todo.append(alt)
dl = os.path.join(DEST, '.debs')
os.makedirs(dl, exist_ok=True)
have = set(os.listdir(dl))
urls = [MIRROR + '/' + f['Filename'] for _n, f in sorted(need.items()) if os.path.basename(f['Filename']) not in have]
with open(os.path.join(dl, 'urls.txt'), 'w') as out:
    out.write(''.join(u + '\n' for u in urls))
print(len(need), 'packages,', len(urls), 'to download')
