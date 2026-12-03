# C128 MMU GAL relocation test for issue #1

Native C128 BASIC PRG using the 8502. Copy `mmu-gal-test.prg` to a C128 disk/device and run:

```basic
DLOAD "MMU-GAL-TEST.PRG"
RUN
```

The BASIC stub executes SYS 7184. Output uses the selected KERNAL screen. The test saves/restores its test bytes, RAM workspace, CR, RCR, and page pointers, then returns to BASIC. Run from an ordinary native BASIC session: the program disables CIA2 NMI masks and leaves those masks disabled, as in idle BASIC.

It detects two or four RAM banks, checks P0/P1 read/write relocation to pages $30/$40/$60/$80/$A0, and probes the possible false reverse-page match at $C05A with page $80 relocated and top 16 KiB common RAM enabled. OK means all checks for that pointer/page/bank passed; FF means a failed check; -- means the bank was absent. The first failing case includes expected/observed data.

## Hardware result

The owner tested both the original and modified GAL firmware. Both detected four banks and reported **PASS - ALL FOUR BANKS**. This test therefore provides successful-access results for both firmware versions; a harmful hardware effect of the P0L/P1L remapping remains unverified by these cases. An earlier simulator predicted FAIL using an unverified priority assumption for the secondary MMU and common RAM. That prediction was contradicted by the hardware result.

BASIC autostart, execution, and return to READY were also checked in stock VICE with 128 and 256 KiB RAM. Stock VICE models an expanded MMU rather than this physical two-MMU/GAL circuit.

## Assemble

Use the ACME 6502 assembler from this directory:

```sh
mkdir -p build
acme --symbollist build/test.sym test.asm
```

The output is `build/mmu-gal-test.prg`.

SHA-256 of the supplied PRG:

```text
49f0cad66a222213ea81ed5a0061fadcb60408f67b117b9c8d34b9d7365f044a
```
