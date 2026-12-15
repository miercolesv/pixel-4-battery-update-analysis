// DT property lookup [0xbfa6e0, 0xbfa708)
00bfa6e0  a15200b0  adrp x1, #0x164f000
00bfa6e4  21440991  add x1, x1, #0x251
00bfa6e8  e00314aa  mov x0, x20
00bfa6ec  e2031faa  mov x2, xzr
00bfa6f0  46c60294  bl #0xcac008
00bfa6f4  1f0000f1  cmp x0, #0
00bfa6f8  f5031f2a  mov w21, wzr
00bfa6fc  e8079f1a  cset w8, ne
00bfa700  68760339  strb w8, [x19, #0xdd]
00bfa704  e003152a  mov w0, w21

// Gate [0xc047f4, 0xc04800)
00c047f4  88ba5e39  ldrb w8, [x20, #0x7ae]
00c047f8  08090034  cbz w8, #0xc04918
00c047fc  e00317aa  mov x0, x23

// Automatic caller [0xc04918, 0xc04958)
00c04918  08688652  mov w8, #0x3340
00c0491c  886a6838  ldrb w8, [x20, x8]
00c04920  e8f6ff34  cbz w8, #0xc047fc
00c04924  88b25e39  ldrb w8, [x20, #0x7ac]
00c04928  a8f6ff35  cbnz w8, #0xc047fc
00c0492c  e8668652  mov w8, #0x3337
00c04930  886a6838  ldrb w8, [x20, x8]
00c04934  1f0d0071  cmp w8, #3
00c04938  21f6ff54  b.ne #0xc047fc
00c0493c  21008052  mov w1, #1
00c04940  e00314aa  mov x0, x20
00c04944  3a008052  mov w26, #1
00c04948  681a0094  bl #0xc0b2e8
00c0494c  80f5ff35  cbnz w0, #0xc047fc
00c04950  9aba1e39  strb w26, [x20, #0x7ae]
00c04954  aaffff17  b #0xc047fc

// Separate status branch [0xc05c74, 0xc05c94)
00c05c74  a87e46b9  ldr w8, [x21, #0x67c]
00c05c78  88170035  cbnz w8, #0xc05f68
00c05c7c  e89e4239  ldrb w8, [x23, #0xa7]
00c05c80  1f050071  cmp w8, #1
00c05c84  001a0054  b.eq #0xc05fc4
00c05c88  1f0d0071  cmp w8, #3
00c05c8c  e0160054  b.eq #0xc05f68
00c05c90  d2000014  b #0xc05fd8

// 801 comparison [0xc05fc4, 0xc05ff8)
00c05fc4  a87246b9  ldr w8, [x21, #0x670]
00c05fc8  1f850c71  cmp w8, #0x321
00c05fcc  6b000054  b.lt #0xc05fd8
00c05fd0  a8008052  mov w8, #5
00c05fd4  e5ffff17  b #0xc05f68
00c05fd8  a00e40f9  ldr x0, [x21, #0x18]
00c05fdc  c0deffb4  cbz x0, #0xc05bb4
00c05fe0  41008052  mov w1, #2
00c05fe4  e20313aa  mov x2, x19
00c05fe8  d10dff97  bl #0xbc972c
00c05fec  a004f837  tbnz w0, #0x1f, #0xc06080
00c05ff0  680240b9  ldr w8, [x19]
00c05ff4  25000014  b #0xc06088

// Other caller [0xc0b244, 0xc0b2e8)
00c0b244  ff0301d1  sub sp, sp, #0x40
00c0b248  5e8600f8  str x30, [x18], #8
00c0b24c  fd7b01a9  stp x29, x30, [sp, #0x10]
00c0b250  f51300f9  str x21, [sp, #0x20]
00c0b254  f44f03a9  stp x20, x19, [sp, #0x30]
00c0b258  fd430091  add x29, sp, #0x10
00c0b25c  c86100f0  adrp x8, #0x1846000
00c0b260  082144f9  ldr x8, [x8, #0x840]
00c0b264  00e000d1  sub x0, x0, #0x38
00c0b268  f30303aa  mov x19, x3
00c0b26c  f50302aa  mov x21, x2
00c0b270  e80700f9  str x8, [sp, #8]
00c0b274  40fbfe97  bl #0xbc9f74
00c0b278  f40300aa  mov x20, x0
00c0b27c  e2130091  add x2, sp, #4
00c0b280  e00315aa  mov x0, x21
00c0b284  e1031f2a  mov w1, wzr
00c0b288  4e84e097  bl #0x42c3c0
00c0b28c  4001f837  tbnz w0, #0x1f, #0xc0b2b4
00c0b290  e80740b9  ldr w8, [sp, #4]
00c0b294  e00314aa  mov x0, x20
00c0b298  1f010071  cmp w8, #0
00c0b29c  e1079f1a  cset w1, ne
00c0b2a0  12000094  bl #0xc0b2e8
00c0b2a4  087c4093  sxtw x8, w0
00c0b2a8  1f000071  cmp w0, #0
00c0b2ac  6002889a  csel x0, x19, x8, eq
00c0b2b0  02000014  b #0xc0b2b8
00c0b2b4  007c4093  sxtw x0, w0
00c0b2b8  c96100f0  adrp x9, #0x1846000
00c0b2bc  e80740f9  ldr x8, [sp, #8]
00c0b2c0  292144f9  ldr x9, [x9, #0x840]
00c0b2c4  3f0108eb  cmp x9, x8
00c0b2c8  e1000054  b.ne #0xc0b2e4
00c0b2cc  fd7b41a9  ldp x29, x30, [sp, #0x10]
00c0b2d0  f44f43a9  ldp x20, x19, [sp, #0x30]
00c0b2d4  f51340f9  ldr x21, [sp, #0x20]
00c0b2d8  5e8e5ff8  ldr x30, [x18, #-8]!
00c0b2dc  ff030191  add sp, sp, #0x40
00c0b2e0  c0035fd6  ret
00c0b2e4  ddabd097  bl #0x36258

// Profile switch [0xc0b2e8, 0xc0b4dc)
00c0b2e8  ff0301d1  sub sp, sp, #0x40
00c0b2ec  5e8600f8  str x30, [x18], #8
00c0b2f0  fd7b01a9  stp x29, x30, [sp, #0x10]
00c0b2f4  f65702a9  stp x22, x21, [sp, #0x20]
00c0b2f8  f44f03a9  stp x20, x19, [sp, #0x30]
00c0b2fc  fd430091  add x29, sp, #0x10
00c0b300  c86100f0  adrp x8, #0x1846000
00c0b304  082144f9  ldr x8, [x8, #0x840]
00c0b308  34000012  and w20, w1, #1
00c0b30c  e80700f9  str x8, [sp, #8]
00c0b310  08b05e39  ldrb w8, [x0, #0x7ac]
00c0b314  1f01146b  cmp w8, w20
00c0b318  60080054  b.eq #0xc0b424
00c0b31c  080040f9  ldr x8, [x0]
00c0b320  f30300aa  mov x19, x0
00c0b324  084141f9  ldr x8, [x8, #0x280]
00c0b328  c1000036  tbz w1, #0, #0xc0b340
00c0b32c  21520090  adrp x1, #0x164f000
00c0b330  21b40391  add x1, x1, #0xed
00c0b334  e00308aa  mov x0, x8
00c0b338  46870294  bl #0xcad050
00c0b33c  e80300aa  mov x8, x0
00c0b340  280700b4  cbz x8, #0xc0b424
00c0b344  e00313aa  mov x0, x19
00c0b348  e10308aa  mov x1, x8
00c0b34c  7f9203f9  str xzr, [x19, #0x720]
00c0b350  dbf7ff97  bl #0xc092bc
00c0b354  2008f837  tbnz w0, #0x1f, #0xc0b458
00c0b358  680647b9  ldr w8, [x19, #0x704]
00c0b35c  08050051  sub w8, w8, #1
00c0b360  1f190071  cmp w8, #6
00c0b364  a20b0054  b.hs #0xc0b4d8
00c0b368  684a288b  add x8, x19, w8, uxtw #2
00c0b36c  760e40f9  ldr x22, [x19, #0x18]
00c0b370  040947b9  ldr w4, [x8, #0x708]
00c0b374  e40300f9  str x4, [sp]
00c0b378  560700b4  cbz x22, #0xc0b460
00c0b37c  c89e0090  adrp x8, #0x1fe3000
00c0b380  08a94439  ldrb w8, [x8, #0x12a]
00c0b384  48091037  tbnz w8, #2, #0xc0b4ac
00c0b388  e2030091  mov x2, sp
00c0b38c  01018052  mov w1, #8
00c0b390  e00316aa  mov x0, x22
00c0b394  f8f8fe97  bl #0xbc9774
00c0b398  8006f837  tbnz w0, #0x1f, #0xc0b468
00c0b39c  61b25e39  ldrb w1, [x19, #0x7ac]
00c0b3a0  205e00d0  adrp x0, #0x17d1000
00c0b3a4  00b82b91  add x0, x0, #0xaee
00c0b3a8  e203142a  mov w2, w20
00c0b3ac  cb65d297  bl #0xa4ad8
00c0b3b0  68625039  ldrb w8, [x19, #0x418]
00c0b3b4  74b21e39  strb w20, [x19, #0x7ac]
00c0b3b8  88000034  cbz w8, #0xc0b3c8
00c0b3bc  60220a91  add x0, x19, #0x288
00c0b3c0  7f621039  strb wzr, [x19, #0x418]
00c0b3c4  d3a3ef97  bl #0x7f4310
00c0b3c8  08528652  mov w8, #0x3290
00c0b3cc  29008052  mov w9, #1
00c0b3d0  6a861591  add x10, x19, #0x561
00c0b3d4  696a2838  strb w9, [x19, x8]
00c0b3d8  7f3202f9  str xzr, [x19, #0x460]
00c0b3dc  7f221a39  strb wzr, [x19, #0x688]
00c0b3e0  5f010079  strh wzr, [x10]
00c0b3e4  e87f60b2  mov x8, #-0x100000000
00c0b3e8  68e603f9  str x8, [x19, #0x7c8]
00c0b3ec  685243f9  ldr x8, [x19, #0x6a0]
00c0b3f0  09008092  mov x9, #-1
00c0b3f4  0b008012  mov w11, #-1
00c0b3f8  69de03f9  str x9, [x19, #0x7b8]
00c0b3fc  69ea03f9  str x9, [x19, #0x7d0]
00c0b400  6b8e06b9  str w11, [x19, #0x68c]
00c0b404  7fe203f9  str xzr, [x19, #0x7c0]
00c0b408  6bfa07b9  str w11, [x19, #0x7f8]
00c0b40c  695e03f9  str x9, [x19, #0x6b8]
00c0b410  0804f8b6  tbz x8, #0x3f, #0xc0b490
00c0b414  1f0d00b1  cmn x8, #3
00c0b418  c0030054  b.eq #0xc0b490
00c0b41c  48008012  mov w8, #-3
00c0b420  1e000014  b #0xc0b498
00c0b424  f5031f2a  mov w21, wzr
00c0b428  c96100f0  adrp x9, #0x1846000
00c0b42c  e80740f9  ldr x8, [sp, #8]
00c0b430  292144f9  ldr x9, [x9, #0x840]
00c0b434  3f0108eb  cmp x9, x8
00c0b438  e1040054  b.ne #0xc0b4d4
00c0b43c  fd7b41a9  ldp x29, x30, [sp, #0x10]
00c0b440  e003152a  mov w0, w21
00c0b444  f44f43a9  ldp x20, x19, [sp, #0x30]
00c0b448  f65742a9  ldp x22, x21, [sp, #0x20]
00c0b44c  5e8e5ff8  ldr x30, [x18, #-8]!
00c0b450  ff030191  add sp, sp, #0x40
00c0b454  c0035fd6  ret
00c0b458  f503002a  mov w21, w0
00c0b45c  f3ffff17  b #0xc0b428
00c0b460  b5028012  mov w21, #-0x16
00c0b464  f1ffff17  b #0xc0b428
00c0b468  c80240f9  ldr x8, [x22]
00c0b46c  f503002a  mov w21, w0
00c0b470  c05b0090  adrp x0, #0x1783000
00c0b474  c15300d0  adrp x1, #0x1685000
00c0b478  020140f9  ldr x2, [x8]
00c0b47c  00201791  add x0, x0, #0x5c8
00c0b480  21341c91  add x1, x1, #0x70d
00c0b484  e303152a  mov w3, w21
00c0b488  9465d297  bl #0xa4ad8
00c0b48c  e7ffff17  b #0xc0b428
00c0b490  e8031f2a  mov w8, wzr
00c0b494  7f5203f9  str xzr, [x19, #0x6a0]
00c0b498  f5031f2a  mov w21, wzr
00c0b49c  68b606b9  str w8, [x19, #0x6b4]
00c0b4a0  7f5603f9  str xzr, [x19, #0x6a8]
00c0b4a4  7f6203f9  str xzr, [x19, #0x6c0]
00c0b4a8  e0ffff17  b #0xc0b428
00c0b4ac  c80240f9  ldr x8, [x22]
00c0b4b0  c09e0090  adrp x0, #0x1fe3000
00c0b4b4  815a00b0  adrp x1, #0x175c000
00c0b4b8  c25300d0  adrp x2, #0x1685000
00c0b4bc  030140f9  ldr x3, [x8]
00c0b4c0  00200491  add x0, x0, #0x108
00c0b4c4  21b83c91  add x1, x1, #0xf2e
00c0b4c8  42341c91  add x2, x2, #0x70d
00c0b4cc  afb4e197  bl #0x478788
00c0b4d0  aeffff17  b #0xc0b388
00c0b4d4  61abd097  bl #0x36258
00c0b4d8  40a22ad4  brk #0x5512

