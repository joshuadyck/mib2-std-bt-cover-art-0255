#!/bin/sh
# Receiver for EU PQ 0255 (MST2_EU_VW_PQ_P0255T): same source as the project's build_eu.sh, own addresses. Output only in outlog/ (logging build).
set -e
cd "$(dirname "$0")"
INC=$(clang -print-resource-dir)/include
CF="--target=armv7a-unknown-linux-gnueabi -march=armv7-a -mfloat-abi=soft -marm -fno-pic -O2 -ffreestanding
 -fno-builtin -fno-stack-protector -fno-unwind-tables -fno-asynchronous-unwind-tables -fno-exceptions -fno-common
 -ffunction-sections -fdata-sections -mno-unaligned-access -Wall -Wextra -Werror -nostdinc -isystem $INC -Isrc"
B=base/wirelessadapter.eu0255.stock
python3 -I mk_wa.py --gen-imports $B wa_imports_eu0255.ld
clang $CF -DCOVER_LOG -DWA_PARSE=0x1737e4 -c src/cover.c -o outlog/cover_eu0255.o
ld.lld --fatal-warnings -static -nostdlib --no-undefined -z max-page-size=0x1000 -z norelro --build-id=none -T wablob_eu0255.ld -e 0 -o outlog/cover_eu0255.elf outlog/cover_eu0255.o
python3 -I mk_wa.py --imports wa_imports_eu0255.ld $B outlog/cover_eu0255.elf outlog/wirelessadapter.eu0255_cover
python3 -I mk_patchfile.py delta $B outlog/wirelessadapter.eu0255_cover outlog/adapter_eu0255nav_log.btp
