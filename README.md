# Google cut the charging limit on some Pixel 4a phones. Its own firmware shows how.

*December 15, 2026 · Firmware investigation · [Technical appendix](TECHNICAL.md) · [Reproduce the analysis](TECHNICAL.md#reproduce)*

When Google pushed an automatic update to the Pixel 4a on January 8, 2025, two owners could install the same software and get very different battery life. The clearest explanation is in two lines of code that changed for one battery supplier and stayed exactly the same for another.

In Google's January factory image, the battery profile marked **LSN** has a charging ceiling of **3.95 volts**, down from **4.45 volts** in the preceding Google kernel package. The profile marked **ATL** kept its 4.45-volt ceiling. The difference appears in [all eight hardware variants examined](https://github.com/miercolesv/pixel-4-battery-update-analysis/blob/ca6079246198adb06cefbdc9debd2d92857eef23/evidence/boards.csv).

Google also added a second set of charging instructions with a capacity setting of **1,540 milliamp-hours**, exactly half the original 3,080. The phone's software can select that second profile automatically. How much time an owner actually lost between charges is a separate question.

## What Google told owners

In its [Pixel 4a Battery Performance Program](https://support.google.com/pixelphone/answer/15701861?hl=en), Google said the update would “improve the stability of their battery’s performance.” It warned that affected phones could run for less time between charges, charge differently and show changes in the battery indicator. The notice did not identify the two battery profiles or quantify the voltage cut.

An [Australian product safety recall](https://www.productsafety.gov.au/system/files/recall/Updated%20recall%20advertisement%20-%201%20April%202025_0.pdf) put the stakes more plainly. It warned that an overheating battery could cause fires or burns. The notice attributed to Google the assessment that the January firmware reduced that risk.

Those statements explain why a company might trade runtime for a lower charging ceiling. The files show exactly how Google made that trade.

## The two lines that changed

The Pixel 4a stores battery-specific settings in a file called `dtbo.img`. Android uses its hardware descriptions to configure the phone. On the production board, the LSN entry is numbered `4255777`. Here is the [change in that entry](https://github.com/miercolesv/pixel-4-battery-update-analysis/blob/ca6079246198adb06cefbdc9debd2d92857eef23/evidence/MP1.0.diff), with spacing simplified.

```diff
- qcom,max-voltage-uv = <0x43e6d0>;
- qcom,fg-cc-cv-threshold-uv = <0x43bfc0>;
+ qcom,max-voltage-uv = <0x3c45b0>;
+ qcom,fg-cc-cv-threshold-uv = <0x3c45b0>;
```

The numbers are hexadecimal, in millionths of a volt. The first line sets the maximum voltage. The second gives the battery gauge a threshold for the transition between two charging stages. That distinction explains why accounts of the old limit cite both 4.44 and 4.45 volts.

| Production Pixel 4a | Previous Google package | January factory image |
|---|---:|---:|
| LSN maximum | 4.45 V | **3.95 V** |
| LSN gauge threshold | 4.44 V | **3.95 V** |
| ATL maximum | 4.45 V | 4.45 V |
| ATL gauge threshold | 4.44 V | 4.44 V |

A lower ceiling ends charging earlier. That leaves less energy available when the owner unplugs the phone. Both profiles retained a 1,500 mA fast-charge setting, but the driver also consults tables that vary the current with battery temperature and voltage.

## Where the 50% figure comes from

The [January configuration](https://github.com/miercolesv/pixel-4-battery-update-analysis/blob/ca6079246198adb06cefbdc9debd2d92857eef23/evidence/battery.dtsi#L4-L8) still contains the original capacity value, `0xc08`, or 3,080 mAh. Farther down, Google [enabled profile switching and added a second table](https://github.com/miercolesv/pixel-4-battery-update-analysis/blob/ca6079246198adb06cefbdc9debd2d92857eef23/evidence/battery.dtsi#L50-L59) called `google_debug_chg_profile`.

| Charging setting | Original table | Added table |
|---|---:|---:|
| Capacity parameter | 3,080 mAh | 1,540 mAh |
| Number of voltage tiers | 6 | 3 |
| Highest tier | 4.45 V | 3.95 V |

The word “debug” raises an obvious question. Could a retail phone actually use this table?

The [processor instructions in the shipped kernel](https://github.com/miercolesv/pixel-4-battery-update-analysis/blob/ca6079246198adb06cefbdc9debd2d92857eef23/evidence/sunfish-S2.asm#L13-L34) show an automatic path. After checking several flags, the code compares a value with 3. When the checks pass, it calls a routine that [looks up the second table by name](https://github.com/miercolesv/pixel-4-battery-update-analysis/blob/ca6079246198adb06cefbdc9debd2d92857eef23/evidence/sunfish-S2.asm#L104-L156), loads the charging settings and records the change. The [string references](https://github.com/miercolesv/pixel-4-battery-update-analysis/blob/ca6079246198adb06cefbdc9debd2d92857eef23/evidence/references.txt) tie those instructions to the exact name in the configuration.

That proves the production kernel contains a way to activate the profile. The analysis did not recover every step linking a physical battery identifier to the value 3, or observe the switch on a live handset. The LSN voltage cut is independently visible in the hardware settings.

**The 50% figure describes a software parameter.** No discharge test was performed for this investigation. The evidence cannot establish that every affected owner lost half their runtime, that the cells suffered permanent damage or that the phone simply displayed a lower percentage.

## A public record dating back to November

Google's [kernel package change](https://android.googlesource.com/device/google/sunfish-kernel/+/f0e5311ad616d4c3c7a7d4580d330bb33a958cd4) was authored on November 12, 2024 and committed two days later, nearly eight weeks before the rollout. Its description mentions a charging profile and internal bug `376505184`. The public record does not include that bug's discussion.

An [earlier investigation by Hector Martin, reported by Android Authority](https://www.androidauthority.com/pixel-4a-battery-downgrade-investigation-3521524/), identified the voltage reduction and the distinction between LSN and ATL. [The bmaupin research archive](https://github.com/bmaupin/pixel4a-battery-research) documented how to compare the device trees. This investigation repeated the comparison across every board variant and checked the code against the software Google distributed.

The distinction matters because a public development file can differ from what reaches customers. Here, the decompressed kernel from [Google's January S2 factory archive](https://dl.google.com/dl/android/aosp/sunfish-tq3a.230805.001.s2-factory-aafe4e24.zip) matched the published updated kernel byte for byte. So did all 2,006,776 bytes of the published device-tree image at the start of the larger factory partition. The [verification hashes](https://github.com/miercolesv/pixel-4-battery-update-analysis/blob/ca6079246198adb06cefbdc9debd2d92857eef23/evidence/SHA256SUMS) and [analysis code](analyze.py) are public.

There is one gap on the earlier side. Google's previous S1 factory download returned HTTP 404. The baseline comes from [the parent of Google's update commit](https://android.googlesource.com/device/google/sunfish-kernel/+/afb2cc54d346c75a5532ad1a8690a5249e45504b). Its exact match to the older retail image remains unverified.

## What owners could reverse

A factory reset leaves the installed kernel and charging tables in place. Some owners [reported recovering runtime after software changes](https://www.reddit.com/r/Pixel4a/comments/1i4hgr5/). This analysis found no evidence of an irreversible hardware flag, but it did not test a rollback or inspect a battery gauge before and after the update. Restoring a higher charging limit would also remove a protection against overheating.

Google's free replacement and compensation program [ended on January 8, 2026](https://support.google.com/pixelphone/answer/15701861?hl=en). Google directs owners with safety concerns to customer support. The program covered the LTE Pixel 4a, excluding the Pixel 4a 5G and other Pixel models.

The firmware establishes that Google deliberately restricted charging on a subset of phones. It also shows a distinction based on battery hardware. Nothing in the examined code links the restriction to [unlimited Google Photos backups](https://support.google.com/photos/answer/6220791?hl=en), account activity or an effort to force owners to upgrade. The documented risk was overheating. The cost to affected owners was a phone that could hold less charge.

---

[Technical appendix and limitations](TECHNICAL.md) · [Download script](fetch.py) · [Exact ARM64 bytes and disassembly](evidence/sunfish-S2.asm) · [Production diff](evidence/MP1.0.diff)
