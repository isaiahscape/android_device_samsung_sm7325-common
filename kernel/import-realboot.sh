#!/bin/bash
# Usage: import-realboot.sh <kernel tree>/out/realboot/<name>
set -euo pipefail
RB=$(cd "$1" && pwd)
HERE=$(cd "$(dirname "$0")" && pwd)
LM=$RB/work/vr/lib/modules
[ -s "$LM/modules.load" ] || { echo "no $LM/modules.load" >&2; exit 1; }

cp "$LM/modules.load" "$HERE/modules.load.vendor_boot"
find "$LM" -maxdepth 1 -name '*.ko' -printf '%f\n' | sort > "$HERE/modules.vendor_boot"
for f in modules.options modules.blocklist; do
	if [ -f "$LM/$f" ]; then cp "$LM/$f" "$HERE/$f"; else : > "$HERE/$f"; fi
done

while read -r m; do
	grep -qx "$m" "$HERE/modules.vendor_boot" || { echo "$m in modules.load but not shipped" >&2; exit 1; }
done < "$HERE/modules.load.vendor_boot"

if [ -f "$RB/vendor-cmdline.txt" ]; then
	want=$(tr ' ' '\n' < "$RB/vendor-cmdline.txt" | grep -v '^androidboot\.a52sxq\.k6[0-9]*vb=' | grep . | sort)
	have=$(sed -n 's/^BOARD_KERNEL_CMDLINE += //p' "$HERE/../BoardConfigCommon.mk" | tr ' ' '\n' | grep . | sort)
	[ "$want" = "$have" ] || { echo "BOARD_KERNEL_CMDLINE differs from $RB/vendor-cmdline.txt:"; diff <(echo "$have") <(echo "$want") || true; }
fi

echo "imported $(wc -l < "$HERE/modules.load.vendor_boot") modules ($(wc -l < "$HERE/modules.vendor_boot") files) from $RB"
