#!/bin/bash
# Usage: gen-modules.sh [kernel out dir, default $OUT/obj/KERNEL_OBJ]
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
TOP=${ANDROID_BUILD_TOP:-$(cd "$HERE/../../../.." && pwd)}
KOUT=$(cd "${1:-${OUT:?run lunch first or pass the kernel out dir}/obj/KERNEL_OBJ}" && pwd)
KSRC=$TOP/kernel/samsung/sm7325
DEPMOD=$(command -v depmod || echo "$TOP/out/host/linux-x86/bin/depmod")

R=$(cat "$KOUT/include/config/kernel.release")
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
M=$W/lib/modules/$R; mkdir -p "$M"

find "$KOUT" -name '*.ko' -not -path '*/.tmp*' > "$W/kos"
dup=$(xargs -n1 basename < "$W/kos" | sort | uniq -d)
[ -z "$dup" ] || { echo "duplicate module names: $dup" >&2; exit 1; }
xargs -a "$W/kos" cp -t "$M"
"$DEPMOD" -b "$W" "$R"

python3 "$KSRC/scripts/gen_vendor_boot_modules.py" --dir "$M" --out "$W/vb" \
	--builtin "$KOUT/modules.builtin" --config "$KOUT/.config"
cp "$W/vb/modules.load" "$HERE/modules.load.vendor_boot"
find "$W/vb" -maxdepth 1 -name '*.ko' -printf '%f\n' | sort > "$HERE/modules.vendor_boot"
echo "$(wc -l < "$HERE/modules.load.vendor_boot") modules in $HERE/modules.load.vendor_boot"
