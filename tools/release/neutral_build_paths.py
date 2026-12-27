#!/usr/bin/env python3
"""The build machine's user name out of a finished APK: /home/<user> in the native libraries (source paths in log and assert
texts) becomes a neutral name of the same length, so nothing moves and no code changes. The runtime archive's checksum is
made again. Called by neutral_build_paths.sh, which aligns and signs the result. Usage: <in.apk> <out-unsigned.apk> <home>
It stops when the name is left anywhere, or when a file changes in more than that text."""
import gzip, hashlib, io, sys, tarfile, zipfile

src, dst, home = sys.argv[1], sys.argv[2], sys.argv[3].encode()
prefix, user = home.rsplit(b'/', 1)
neutral = (b'build' + b'_' * len(user))[:len(user)]
new_home = prefix + b'/' + neutral
total = 0


def clean(name, data):
    global total
    n = data.count(home)
    out = data.replace(home, new_home)
    if len(out) != len(data) or user in out:
        sys.exit(f'{name}: the name is left or the length changed')
    if n:
        print(f'{name}: {n} paths')
    total += n
    return out


zin = zipfile.ZipFile(src)
files = {}
for info in zin.infolist():
    if info.filename.startswith('META-INF/'):
        continue
    data = zin.read(info)
    if info.filename == 'assets/runtime.payload':
        tar = clean(info.filename, gzip.decompress(data))
        old = {m.name: m for m in tarfile.open(fileobj=io.BytesIO(gzip.decompress(data)))}
        new = {m.name: m for m in tarfile.open(fileobj=io.BytesIO(tar))}
        if old.keys() != new.keys():
            sys.exit('the archive has other files')
        data = gzip.compress(tar, 9, mtime=0)
        digest = hashlib.sha256(data).hexdigest()
    elif info.filename != 'assets/runtime.sha256':
        data = clean(info.filename, data)
    files[info.filename] = (info, data)
files['assets/runtime.sha256'] = (files['assets/runtime.sha256'][0], (digest + '\n').encode())
with zipfile.ZipFile(dst, 'w') as zout:
    for name, (info, data) in files.items():
        zout.writestr(zipfile.ZipInfo(name, info.date_time), data, compress_type=info.compress_type,
                      compresslevel=9 if info.compress_type else None)
print(f'{total} paths made neutral ({new_home.decode()})')
