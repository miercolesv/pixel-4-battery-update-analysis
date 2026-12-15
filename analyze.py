"""Reproduce the exact sunfish battery diff and disassembly without a phone."""
import difflib
import hashlib
from pathlib import Path
import re
import struct
import subprocess

import capstone
import lz4.frame
import numpy as np

from fetch import BLOBS, FACTORY_HASHES, check, verify

OUT = Path("evidence")
WORK = Path("work")


def decode(tag, image):
    magic, total, header, stride, count, offset = struct.unpack_from(">6I", image)
    check(magic == 0xd7b7ab1e and total == len(image) and count == 8, tag)
    models = {}
    for i in range(count):
        size, start = struct.unpack_from(">II", image, offset + i * stride)
        result = subprocess.run(["dtc", "-qqq", "-I", "dtb", "-O", "dts"],
                                input=image[start:start + size], capture_output=True, check=True)
        text = result.stdout.decode()
        model = re.search(r'model = "Google Inc. MSM sm7150 Sunfish ([^"]+)"', text)[1]
        check(model not in models, model)
        models[model] = (i, text)
        (WORK / f"{tag}-{model}.dts").write_text(text)
    return models


def field(text, key):
    match = re.search(re.escape(key) + r" = <([^>]+)>", text)
    return [int(x, 0) for x in match[1].split()]


def inspect(text):
    values = []
    for vendor in ("ATL", "LSN"):
        node = text.split("_SWD_" + vendor + "_3080mAH_PM7150 {", 1)[1].split("};", 1)[0]
        for prop in ("max-voltage-uv", "fg-cc-cv-threshold-uv", "fastchg-current-ma"):
            values.extend(field(node, "qcom," + prop))
    normal, _, alternate = text.partition("google_debug_chg_profile {")
    values.extend(field(normal, "google,chg-battery-capacity"))
    values.append(int("google,enable-switch-chg-profile;" in text))
    values.extend(field(alternate, "google,chg-battery-capacity") if alternate else [""])
    return values


def compare(before, after):
    check(before.keys() == after.keys(), "board model mismatch")
    rows = ["board,version,index,atl_max_uv,atl_cccv_uv,atl_fast_ma,lsn_max_uv,lsn_cccv_uv,lsn_fast_ma,base_mah,switch,alternate_mah"]
    for board in sorted(before):
        for tag, trees in (("before", before), ("after", after)):
            index, text = trees[board]
            values = inspect(text)
            expected = [4450000, 4440000, 1500]
            expected += ([4450000, 4440000, 1500, 3080, 0, ""] if tag == "before"
                         else [3950000, 3950000, 1500, 3080, 1, 1540])
            check(values == expected, (board, tag, values))
            rows.append(",".join(map(str, [board, tag, index, *values])))
    (OUT / "boards.csv").write_text("\n".join(rows) + "\n")
    model = "MP1.0"
    old, new = before[model][1], after[model][1]
    diff = difflib.unified_diff(old.splitlines(True), new.splitlines(True),
                                "before-MP1.0.dts", "after-MP1.0.dts", n=4)
    (OUT / "MP1.0.diff").write_text("".join(diff))
    block = new.split("\n\t\t\tgoogle,battery {", 1)[1].split("\n\t\t\t};", 1)[0]
    (OUT / "battery.dtsi").write_text("\t\t\tgoogle,battery {" + block + "\n\t\t\t};\n")


def trace(old, new):
    # The kernel is a flat, decompressed arm64 Image. Use file offsets as PCs.
    words = np.frombuffer(new, dtype="<u4", count=len(new) // 4)
    branches = np.where((words & 0x7c000000) == 0x14000000)[0]
    delta = (0xc0b2e8 // 4 - branches) & 0x3ffffff
    callers = branches[(words[branches] & 0x3ffffff) == delta] * 4
    check(callers.tolist() == [0xc04948, 0xc0b2a0], "unexpected direct branch sites")
    notes = ["Direct B/BL matches for 0xc0b2e8: " + ", ".join(map(hex, callers))]
    for marker in (b"chg_profile_switch", b"google_debug_chg_profile",
                   b"google,enable-switch-chg-profile", b"update debug_chg_profile"):
        check(marker not in old and marker in new, marker)
        notes.append(f"{marker.decode()}: absent before, first match at {new.index(marker):#x} after")
    # Resolve adjacent ADRP and ADD pairs. Check destination page, register and string.
    for pc, marker in [(0xbfa6e0, b"google,enable-switch-chg-profile"),
                       (0xc0b32c, b"google_debug_chg_profile"),
                       (0xc0b3a0, b"update debug_chg_profile")]:
        page, add = struct.unpack_from("<II", new, pc)
        check(page & 0x9f000000 == 0x90000000 and add & 0xffc00000 == 0x91000000, pc)
        check(page & 31 == (add >> 5) & 31, pc)
        imm = ((page >> 29) & 3) | (((page >> 5) & 0x7ffff) << 2)
        signed = (imm ^ 0x100000) - 0x100000
        target = (pc & ~4095) + signed * 4096 + ((add >> 10) & 4095)
        string = new[target:target + 128].split(b"\0")[0]
        check(marker in string, pc)
        notes.append(f"{pc:#x} -> {target:#x} {string!r}")
    (OUT / "references.txt").write_text("\n".join(notes) + "\n")
    decoder = capstone.Cs(capstone.CS_ARCH_ARM64, 0)
    ranges = [
        ("DT property lookup", 0xbfa6e0, 0xbfa708),
        ("Gate", 0xc047f4, 0xc04800),
        ("Automatic caller", 0xc04918, 0xc04958),
        ("Separate status branch", 0xc05c74, 0xc05c94),
        ("801 comparison", 0xc05fc4, 0xc05ff8),
        ("Other caller", 0xc0b244, 0xc0b2e8),
        ("Profile switch", 0xc0b2e8, 0xc0b4dc),
    ]
    with (OUT / "sunfish-S2.asm").open("w") as out:
        for label, lo, hi in ranges:
            print(f"// {label} [{lo:#x}, {hi:#x})", file=out)
            instructions = list(decoder.disasm(new[lo:hi], lo))
            check(len(instructions) * 4 == hi - lo, label)
            for x in instructions:
                print(f"{x.address:08x}  {x.bytes.hex()}  {x.mnemonic} {x.op_str}".rstrip(), file=out)
            print(file=out)


def main():
    OUT.mkdir(exist_ok=True)
    WORK.mkdir(exist_ok=True)
    data = {}
    for name in [*BLOBS, *("factory/" + n for n in FACTORY_HASHES)]:
        data[name] = Path("inputs", name).read_bytes()
        verify(name, data[name])
    boot = data["factory/boot.img"]
    check(boot.startswith(b"ANDROID!"), "boot magic")
    size = struct.unpack_from("<I", boot, 8)[0]
    page = struct.unpack_from("<I", boot, 36)[0]
    for tag in ("before", "after"):
        data[tag + "/Image"] = lz4.frame.decompress(data[tag + "/Image.lz4"])
    data["factory/Image"] = lz4.frame.decompress(boot[page:page + size])
    check(data["factory/Image"] == data["after/Image"], "factory kernel mismatch")
    check(data["factory/dtbo.img"].startswith(data["after/dtbo.img"]), "factory DTBO mismatch")
    compare(*(decode(tag, data[tag + "/dtbo.img"]) for tag in ("before", "after")))
    trace(data["before/Image"], data["factory/Image"])
    with (OUT / "SHA256SUMS").open("w") as out:
        for name, blob in sorted(data.items()):
            if name.endswith("/Image"):
                Path("inputs", name).write_bytes(blob)
            print(hashlib.sha256(blob).hexdigest(), " inputs/" + name, file=out)
    print("Verified factory kernel, DTBO payload, eight board pairs and ARM64 references.")


if __name__ == "__main__":
    main()
