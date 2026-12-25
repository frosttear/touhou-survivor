"""Publish a single-threaded Godot 4.7.2 Web export as content-addressed packs."""
import hashlib
import json
from pathlib import Path
import re
import shutil
import struct
import sys

from loading import loading_screen, TEMPLATES

ROOT = Path(__file__).resolve().parents[1]
# Imported source files used only after the opening stage. Shared assets stay in core.
STAGES = {"hall": ["assets/cavern.png"]}


def digest(data):
    return hashlib.sha256(data).hexdigest()[:24]


def unpack(raw):
    magic, version, major, minor, patch, flags, base, directory = struct.unpack_from("<4s5IQQ", raw)
    if (magic, version, major, flags) != (b"GDPC", 4, 4, 2) or not 104 <= base <= directory < len(raw):
        raise ValueError("Expected a plain Godot 4 PCK v4 with relative file offsets")
    count, = struct.unpack_from("<I", raw, directory)
    pos = directory + 4
    entries = {}
    for _ in range(count):
        start = pos
        length, = struct.unpack_from("<I", raw, pos)
        pos += 4
        name = raw[pos:pos+length].rstrip(b"\0").decode()
        pos += length
        offset, size, checksum, flags = struct.unpack_from("<QQ16sI", raw, pos)
        pos += 36
        if flags or name in entries or base + offset + size > directory:
            raise ValueError(f"Unsupported PCK entry {name}")
        entries[name] = raw[start:pos], raw[base+offset:base+offset+size]
    return raw[:base], entries


def partition(entries):
    groups = {"core": entries.copy()}
    for stage, sources in STAGES.items():
        groups[stage] = {}
        for source in sources:
            imported = (ROOT / (source + ".import")).read_text()
            paths = re.findall(r'^path(?:\.\w+)?="res://([^"]+)"', imported, re.M)
            matches = set(paths).intersection(entries)
            if not matches:
                raise ValueError(f"No imported data for {source}")
            for name in sorted(matches | {source + ".import"}):
                groups[stage][name] = groups["core"].pop(name)
    return groups


def pack(header, entries):
    # Keep Godot's original path, size, checksum and flags. Only offsets change.
    meta = bytearray(header)
    directory = bytearray(struct.pack("<I", len(entries)))
    media = []
    offset = 0
    for name in sorted(entries, key=lambda n: (n.startswith(".godot/imported/"), n)):
        record, data = entries[name]
        record = bytearray(record)
        struct.pack_into("<Q", record, len(record) - 36, offset)
        directory.extend(record)
        padded = data + bytes(-len(data) % 16)
        if name.startswith(".godot/imported/"):
            media.append(padded)
        else:
            meta.extend(padded)
        offset += len(padded)
    struct.pack_into("<Q", meta, 32, len(header) + offset)
    chunks = [bytes(meta), *media, bytes(directory)]
    _, check = unpack(b"".join(chunks))
    if check.keys() != entries.keys() or any(check[k][1] != v[1] for k, v in entries.items()):
        raise ValueError("Resource pack round trip failed")
    return chunks


def publish(src, out, revision):
    out.mkdir(parents=True, exist_ok=False)
    def emit(prefix, data, suffix="bin"):
        name = f"{prefix}-{digest(data)}.{suffix}"
        (out / name).write_bytes(data)
        return name

    header, entries = unpack((src / "index.pck").read_bytes())
    packs = {}
    for stage, group in partition(entries).items():
        chunks = pack(header, group)
        # A single deferred resource needs only one network request.
        if len(chunks) <= 3:
            chunks = [b"".join(chunks)]
        packs[stage] = [[emit(stage, data), len(data)] for data in chunks]
        print(stage, len(chunks), "chunks,", sum(map(len, chunks)), "bytes")
    engine = {}
    for ext in ["js", "wasm", "audio.worklet.js", "audio.position.worklet.js"]:
        engine[ext] = (src / ("index." + ext)).read_bytes()
    base = "engine-" + digest(b"".join(engine.values()))
    for ext, data in engine.items():
        (out / (base + "." + ext)).write_bytes(data)
    html = (src / "index.html").read_text().replace('lang="en"', 'lang="zh-CN"')
    config = json.loads(re.search(r"const GODOT_CONFIG = (.*?);", html)[1])
    config.update(executable=base, fileSizes={base + ".wasm": len(engine["wasm"])})
    icons = {}
    icons["lake.webp"] = emit("lake", (TEMPLATES / "lake.webp").read_bytes(), "webp")
    html = loading_screen(html, icons["lake.webp"])
    for ext in ["icon.png", "apple-touch-icon.png"]:
        original = "index." + ext
        icons[original] = emit("icon", (src / original).read_bytes(), "png")
        html = html.replace('"' + original + '"', '"' + icons[original] + '"')
    release = dict(config=config, packs=packs, extras=list(icons.values()) +
                   [base + "." + ext for ext in engine], revision=revision)
    html = html.split('<script src="index.js"></script>')[0]
    if "const GODOT_CONFIG" in html or 'id="status-progress"' not in html:
        raise ValueError("Unexpected Web export template")
    html += '<script>const release=' + json.dumps(release, separators=(",", ":")) + ';\n'
    html += (TEMPLATES / "boot.js").read_text() + "</script></body></html>"
    (out / "index.html").write_text(html)
    (out / "revision.txt").write_text(revision + "\n")
    shutil.copyfile(TEMPLATES / "sw.js", out / "sw.js")


if __name__ == "__main__":
    publish(Path(sys.argv[1]), Path(sys.argv[2]), sys.argv[3])
