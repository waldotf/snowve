import struct, sys, os, re
src, out, pat = sys.argv[1], sys.argv[2], re.compile(sys.argv[3], re.I)
d = open(src, 'rb').read()
n = struct.unpack_from('<I', d, 10)[0]; p = 14; os.makedirs(out, exist_ok=True); hits = 0
for _ in range(n):
    l = struct.unpack_from('<I', d, p)[0]; p += 4
    name = d[p:p+l].decode('latin1'); p += l + (-l % 4) + 8
    size, off = struct.unpack_from('<II', d, p); p += 8
    if pat.search(name):
        open(os.path.join(out, name), 'wb').write(d[off:off+size]); hits += 1
print(n, 'entries,', hits, 'extracted')
