"""Read-only download of sunfish prebuilts and two S2 factory partitions."""
import base64
import hashlib
from pathlib import Path
import struct
import subprocess
import zlib

GIT = "https://android.googlesource.com/device/google/sunfish-kernel/+/"
FACTORY = "https://dl.google.com/dl/android/aosp/sunfish-tq3a.230805.001.s2-factory-aafe4e24.zip"
REVS = {
    "before": "afb2cc54d346c75a5532ad1a8690a5249e45504b",
    "after": "f0e5311ad616d4c3c7a7d4580d330bb33a958cd4",
}
BLOBS = {
    "before/Image.lz4": "b9c0b96ac387c236963e2afe8755480203816cf8",
    "before/dtbo.img": "e6a54ae228e7540c424c85061cb72a3e4e9e7ed7",
    "after/Image.lz4": "6f7ba1d7d4490e56c6bb7bf6959f35dc38b264ac",
    "after/dtbo.img": "b53921727acacf3514b4284868ecbd6b21390e65",
}
FACTORY_HASHES = {
    "boot.img": "f89505134236fdf703bb11d23347ccd99ae87a769b8ea78ba83344831cde5c34",
    "dtbo.img": "80e65dcea9c4655a7c1ee12b5c1485fa8ddb01e59c7f70cf118ffa7053ba6324",
}


def check(condition, message):
    if not condition:
        raise ValueError(message)


def verify(name, data):
    if name in BLOBS:
        blob = b"blob %d\0" % len(data) + data
        check(hashlib.sha1(blob).hexdigest() == BLOBS[name], name)
    else:
        check(hashlib.sha256(data).hexdigest() == FACTORY_HASHES[Path(name).name], name)


def download(url, *args):
    return subprocess.check_output(["curl", "-fsSL", "--retry", "3", *args, url])


def read_range(start, length):
    data = download(FACTORY, "--max-filesize", str(length), "-r",
                    f"{start}-{start + length - 1}")
    check(len(data) == length, "Incomplete HTTP range")
    return data


def partitions():
    # The uncompressed inner ZIP in this specific factory archive starts
    # with a local header in the outer file at offset 45235585.
    start, size = 45235585, 2224552547
    tail = read_range(start + size - 131072, 132097)
    end = tail.rindex(b"PK\x05\x06")
    base = start - 131072 + end + 22
    pos = end - struct.unpack_from("<I", tail, end + 12)[0]
    while tail[pos:pos + 4] == b"PK\x01\x02":
        method = struct.unpack_from("<H", tail, pos + 10)[0]
        crc, compressed, length, n, extra, comment = struct.unpack_from("<IIIHHH", tail, pos + 16)
        offset = base + struct.unpack_from("<I", tail, pos + 42)[0]
        name = tail[pos + 46:pos + 46 + n].decode()
        pos += 46 + n + extra + comment
        if name not in FACTORY_HASHES:
            continue
        block = read_range(offset, compressed + 513)
        check(block.startswith(b"PK\x03\x04") and method in (0, 8), name)
        header = 30 + sum(struct.unpack_from("<HH", block, 26))
        raw = block[header:header + compressed]
        data = zlib.decompress(raw, -15) if method == 8 else raw
        check(len(data) == length and zlib.crc32(data) == crc, name)
        yield "factory/" + name, data


def save(name, data):
    verify(name, data)
    path = Path("inputs", name)
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(data)
    print("verified", name, flush=True)


if __name__ == "__main__":
    for key in BLOBS:
        tag, filename = key.split("/")
        url = GIT + REVS[tag] + "/" + filename + "?format=TEXT"
        save(key, base64.b64decode(download(url)))
    found = set()
    for key, data in partitions():
        save(key, data)
        found.add(Path(key).name)
    check(found == set(FACTORY_HASHES), "Incomplete partition set")
