import json, struct, sys
def patch(path, tints=None):
    b = open(path, 'rb').read()
    jl = struct.unpack('<I', b[12:16])[0]
    j = json.loads(b[20:20 + jl])
    rest = b[20 + jl:]
    cutout = ("eyebrow", "eyelash", "short", "hair", "afro", "bob", "braid", "long", "ponytail", "fedora", "suit", "shoes")
    for m in j["materials"]:
        n = m["name"].lower()
        m.pop("extensions", None)
        if any(c in n for c in cutout):
            m["alphaMode"] = "MASK"; m["alphaCutoff"] = 0.15; m["doubleSided"] = True
        else:
            m["alphaMode"] = "OPAQUE"; m["doubleSided"] = False
            m.pop("alphaCutoff", None)
        for key, col in (tints or {}).items():
            if key in n:
                m["pbrMetallicRoughness"]["baseColorFactor"] = [col[0], col[1], col[2], 1.0]
        m["pbrMetallicRoughness"]["roughnessFactor"] = 0.8 if "body" not in n else 0.75
    j.pop("extensionsUsed", None); j.pop("extensionsRequired", None)
    nj = json.dumps(j, separators=(',', ':')).encode()
    nj += b' ' * ((4 - len(nj) % 4) % 4)
    total = 12 + 8 + len(nj) + len(rest)
    open(path, 'wb').write(b[:8] + struct.pack('<I', total) + struct.pack('<I', len(nj)) + b'JSON' + nj + rest)
if __name__ == "__main__":
    patch(sys.argv[1])
