# Technical appendix · Pixel 4a battery update

[Read the investigation](README.md)

**Google lowered the LSN battery profile's maximum voltage from 4.45 V to 3.95 V and added a second charging profile configured for 1,540 mAh.** The default 3,080 mAh profile remains in the image. All eight matched board variants show the LSN change. The ATL voltage settings stayed the same.

This investigation covers the LTE Pixel 4a (`sunfish`). The Pixel 4, 4 XL and 4a 5G use different images. Google [announced the automatic Android 13 rollout](https://support.google.com/pixelphone/answer/15701861?hl=en) for January 8, 2025 and confirmed reduced available capacity and charging performance on affected devices.

[Production device-tree diff](evidence/MP1.0.diff) · [Both charging profiles](evidence/battery.dtsi) · [ARM64 instructions and bytes](evidence/sunfish-S2.asm) · [All boards](evidence/boards.csv) · [Hashes](evidence/SHA256SUMS)

## What changed

The production board is `Google Inc. MSM sm7150 Sunfish MP1.0`. It moved from overlay index 5 to 7, so the script pairs overlays by model. Comparing equal indexes would mix different hardware revisions.

| Battery node | Property | Before | January update |
|---|---|---:|---:|
| LSN 4255777 | `qcom,max-voltage-uv` | 4,450,000 | 3,950,000 |
| LSN 4255777 | `qcom,fg-cc-cv-threshold-uv` | 4,440,000 | 3,950,000 |
| ATL 4197910 | `qcom,max-voltage-uv` | 4,450,000 | 4,450,000 |
| ATL 4197910 | `qcom,fg-cc-cv-threshold-uv` | 4,440,000 | 4,440,000 |
| Both | `qcom,fastchg-current-ma` | 1,500 | 1,500 |

The distinction between 4.44 V and 4.45 V explains two different figures quoted for the old limit. The fuel gauge's constant-current/constant-voltage threshold fell by 490 mV. The maximum fell by 500 mV. An unchanged fast-charge property alone cannot predict charging speed because the Google driver also uses temperature and voltage tables.

```diff
 qcom,4255777_Google_S5_SWD_LSN_3080mAH_PM7150 {
-    qcom,max-voltage-uv = <0x43e6d0>;
-    qcom,fg-cc-cv-threshold-uv = <0x43bfc0>;
+    qcom,max-voltage-uv = <0x3c45b0>;
+    qcom,fg-cc-cv-threshold-uv = <0x3c45b0>;
     qcom,fastchg-current-ma = <0x5dc>;
```

The same update adds `google,enable-switch-chg-profile` and the child node `google_debug_chg_profile` to `google,battery`. The [complete decompiled node](evidence/battery.dtsi) includes both current matrices, temperature limits, top-off limits and termination settings.

| Parameter | Default profile | Additional profile |
|---|---|---|
| `google,chg-battery-capacity` | `0xc08` = 3,080 mAh | `0x604` = 1,540 mAh |
| `google,chg-cv-limits` in V | 4.20, 4.30, 4.42, 4.43, 4.44, 4.45 | 3.70, 3.80, 3.95 |
| `google,chg-cc-limits` | 6 temperature bands × 6 tiers | 6 temperature bands × 3 tiers |

The alternate capacity **parameter** is exactly 50% of the default. Lowering the voltage ceiling means charging stops earlier. Measuring the resulting usable energy or runtime requires a real discharge test. The binary comparison cannot establish that every affected owner lost exactly half their runtime.

## How the kernel switches profiles

The [annotated disassembly](evidence/sunfish-S2.asm) contains the original little-endian bytes and Capstone output. Addresses are offsets in the decompressed S2 ARM64 Image. The labels and the following pseudocode are interpretations. Google's original C source was unavailable for this comparison.

1. At `0xbfa6e0` the kernel references `google,enable-switch-chg-profile`. The code tests the property lookup result and stores a Boolean.
2. At `0xc047f4` and `0xc04918` the automatic path checks state flags. At `0xc04934` it compares a byte with 3. The matching branch requests profile 1 at `0xc04948`.
3. The routine at `0xc0b2e8` checks the current state. When enabling, it resolves the child name `google_debug_chg_profile` at `0xc0b32c`. It loads profile data, takes the last voltage tier and passes it to a power-supply setter. The successful path logs the transition and updates the state byte at offset `0x7ac`.
4. The other direct caller at `0xc0b2a0` converts a parsed integer to a Boolean. Both branch destinations and three string references are [checked by the analysis script](evidence/references.txt).

```c
// Partial reconstruction of the automatic caller. Offsets are relative to x20.
// read8, switch_profile and write8 are descriptive names.
if (!read8(ctx, 0x7ae) && read8(ctx, 0x3340) &&
    !read8(ctx, 0x7ac) && read8(ctx, 0x3337) == 3) {
    if (switch_profile(ctx, 1) == 0)
        write8(ctx, 0x7ae, 1);
}
```

The LSN-specific voltage change is directly visible in the device tree. The selector value 3 is consistent with the affected battery class described in [independent reverse engineering](https://www.androidauthority.com/pixel-4a-battery-downgrade-investigation-3521524/). The full path from the physical battery identifier to this byte remains unverified. Both nodes declare the same 10 kΩ ID, so that field alone cannot distinguish them.

A **separate** status path compares a value with `0x321` (801) at `0xc05fc8` after a selector comparison with 1. This is consistent with [reports of an ATL health indication above 800 cycles](https://github.com/bmaupin/pixel4a-battery-research). We did not independently establish the full field mapping. That branch provides no evidence of an 801-cycle trigger for the 1,540 mAh profile.

## Persistence, safety and scope

The profile and switching logic reside in the device tree and kernel. A factory reset leaves the installed software in place. [Owners have reported restored runtime after software changes](https://www.reddit.com/r/Pixel4a/comments/1i4hgr5/). We did not perform a rollback, measure recovered capacity or test for persistent changes inside the fuel gauge. The comparison found no evidence of an irreversible hardware flag. It cannot rule out every persistent write.

Australia's [official recall notice](https://www.productsafety.gov.au/system/files/recall/Updated%20recall%20advertisement%20-%201%20April%202025_0.pdf) describes overheating, fire and burn hazards. Removing a charging restriction cannot repair an unsafe or degraded cell. Keep the safety update installed and seek qualified battery service for an affected phone. The scripts only read public files and run locally without a phone.

The code demonstrates deliberate charging restrictions. The examined paths contain no evidence tying activation to Google Photos usage, unlimited backup eligibility or a plan to force upgrades. [Google Photos documents the separate Storage Saver benefit](https://support.google.com/photos/answer/6220791?hl=en). No CPU slowdown was demonstrated by this battery analysis.

## Inputs and provenance

| Build context | Compared artifact | Kernel version |
|---|---|---|
| Earlier Android 13, TQ3A.230805.001.S1 baseline | [Parent prebuilt afb2cc54](https://android.googlesource.com/device/google/sunfish-kernel/+/afb2cc54d346c75a5532ad1a8690a5249e45504b) | `4.14.302-g6ff6ddc33f7d-ab10092322` |
| January 2025, TQ3A.230805.001.S2 | [Updated prebuilt f0e5311a](https://android.googlesource.com/device/google/sunfish-kernel/+/f0e5311ad616d4c3c7a7d4580d330bb33a958cd4) and [factory archive](https://dl.google.com/dl/android/aosp/sunfish-tq3a.230805.001.s2-factory-aafe4e24.zip) | `4.14.302-g92e0d94b6cba` |

Google authored the prebuilt change on November 12, 2024 and committed it November 14. Its message identifies `s5_chg_profile` and bug `376505184`. The public record does not expose the internal bug discussion.

The S1 factory URL returned HTTP 404. The earlier baseline is the parent prebuilt, so the S1 factory match remains unverified. For S2, the decompressed factory kernel matches the updated prebuilt byte for byte. The first 2,006,776 bytes of the 8 MiB factory DTBO partition match the entire updated prebuilt. The full partition has a different hash. The comparison covers these artifacts, not every partition or Android service.

## Reproduce

Tested on Linux with Python 3.12, curl and device-tree-compiler 1.7.2. Use Python 3.11 or newer. Install the system packages for `curl`, `dtc` and Python virtual environments first.

```sh
python3 -m venv .venv
. .venv/bin/activate
python -m pip install -r requirements.txt
python fetch.py
python analyze.py
sha256sum -c evidence/SHA256SUMS
git diff -- evidence/
```

[fetch.py](fetch.py) downloads four pinned Gitiles blobs and reads only the needed ranges of the specific S2 ZIP. It verifies Git blob IDs, ZIP CRCs and partition SHA-256 values. The offsets are specific to this archive. The full ZIP was never downloaded or authenticated as a whole.

[analyze.py](analyze.py) verifies local inputs, decompresses the kernels, decodes all overlays, checks the recorded values and regenerates the evidence. It leaves full decompiled trees under `work/` for local inspection. Different dtc versions can change text formatting. The raw firmware stays out of Git.
