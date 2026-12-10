#!/bin/bash
# Usage: mkdtb.sh <kernel source> <KERNEL_A52SXQ_OBJ> <out dir>
set -euo pipefail
KSRC=$1; KOUT=$2; O=$3
A5=$KSRC/vendor/a52sxq
W=$O/work; T=$W/dt
NAME=lineage
rm -rf "$W"; mkdir -p "$W/bin" "$T"
fail() { echo "mkdtb: $*" >&2; exit 1; }
for t in clang rustc bindgen dtc fdtget fdtput fdtoverlay mkdtboimg python3; do command -v $t >/dev/null || fail "tool $t missing"; done
[ -f "$KOUT/lahaina/.config" ] || fail "no $KOUT/lahaina/.config"

CLANG=$(dirname "$(command -v clang)")
TOOLS=(CLANG="$CLANG" RUSTBIN="$(dirname "$(command -v rustc)")" BINDGEN="$(command -v bindgen)")
CLEAN_ENV=(env -u MAKEFLAGS -u MFLAGS -u MAKEOVERRIDES -u MAKELEVEL)
cp "$KOUT/lahaina/.config" "$W/lahaina.config.before"

"${CLEAN_ENV[@]}" OUT="$KOUT" "${TOOLS[@]}" bash "$KSRC/build.sh" dtbs
cmp -s "$W/lahaina.config.before" "$KOUT/lahaina/.config" || fail "build.sh dtbs changed the lahaina config"
mkdir -p "$KOUT/dist/dtb"
cp "$KOUT/lahaina/arch/arm64/boot/dts/vendor/qcom/yupik.dtb" "$KOUT/dist/dtb/yupik.dtb"

printf '#!/bin/sh\nexec "%s/clang" -E "$@"\n' "$CLANG" > "$W/bin/cpp"; chmod +x "$W/bin/cpp"
"${CLEAN_ENV[@]}" PATH="$W/bin:$PATH" OUT="$KOUT" MODEM=0 bash "$A5/mkdt.sh"

H=$KOUT/dt/overlays; MERGED=$KOUT/dt/boarddt/merged-r02.dtb
OVS1="$H/gpu.dtbo $H/video.dtbo"
OVS2="$H/audio.dtbo $H/fastrpc.dtbo $H/camera.dtbo $H/fingerprint.dtbo $H/vibrator.dtbo $H/nfc.dtbo"
for f in $MERGED $OVS1 $OVS2; do [ -f "$f" ] || fail "missing dt input $f"; done
cp "$MERGED" "$T/base.dtb"
fdtoverlay -i "$T/base.dtb" -o "$T/gv.dtb" $OVS1
for n in qcom,secure_cdsp qcom,display; do fdtput -t s "$T/gv.dtb" /soc/qcom,dma-heaps/$n status disabled; done
fdtoverlay -i "$T/gv.dtb" -o "$T/rb.dtb" $OVS2
fdtput -t s "$T/rb.dtb" /soc/qcom,pmic_glink/qcom,battery_charger status disabled
B=/soc/qcom,msm-audio-apr/qcom,q6core-audio/bolero-cdc
for n in rx-macro@3200000/rx_swr_master tx-macro@3220000/tx_swr_master wsa-macro@3240000/wsa_swr_master; do
	fdtput -t x "$T/rb.dtb" $B/$n qcom,swr-master-version 0x01060000; done
sh "$A5/busdcvs/dt-fix.sh" "$T/rb.dtb"
fdtput -t s "$T/rb.dtb" "$(fdtget "$T/rb.dtb" /__symbols__ modem_pas)" status disabled
SC="python3 -I $A5/boarddt/tools/sysfscompat.py"
cp "$T/rb.dtb" "$T/rb-wrapperlayout.dtb"
$SC apply "$T/rb-wrapperlayout.dtb" "$T/rb.dtb" > "$W/sysfscompat.txt" || { cat "$W/sysfscompat.txt"; fail "sysfscompat apply"; }
$SC verify "$T/rb-wrapperlayout.dtb" "$T/rb.dtb" >> "$W/sysfscompat.txt" || { cat "$W/sysfscompat.txt"; fail "sysfscompat verify"; }
SND=/soc/qcom,msm-audio-apr/qcom,q6core-audio/sound
fdtget "$T/rb.dtb" $SND qcom,model > /dev/null || fail "no $SND"
[ "$(fdtget "$T/rb.dtb" /soc/slim@3ac0000/ngd@1/btfmslim-driver compatible)" = slim217,221 ] || fail "no btfmslim child under slim@3ac0000/ngd@1"
fdtput -t u "$T/rb.dtb" $SND qcom,wcn-btfm 1
fdtput -c "$T/rb.dtb" /soc/a52sxq-dsp-boot
fdtput -t s "$T/rb.dtb" /soc/a52sxq-dsp-boot compatible "a52sxq,dsp-boot"
fdtput -t x "$T/rb.dtb" /soc/a52sxq-dsp-boot qcom,adsp-rproc "$(fdtget -t x "$T/rb.dtb" "$(fdtget "$T/rb.dtb" /__symbols__ adsp_pas)" phandle)"
fdtput -t x "$T/rb.dtb" /soc/a52sxq-dsp-boot qcom,cdsp-rproc "$(fdtget -t x "$T/rb.dtb" "$(fdtget "$T/rb.dtb" /__symbols__ cdsp_pas)" phandle)"
DT_BOOTARGS="android_arch_task_struct_size=512 rcupdate.rcu_expedited=1 rcu_nocbs=0-7 kpti=0 arm64.nosme sysctl.kernel.sched_pelt_multiplier=4 no-steal-acc irqaffinity=0-1 kasan=off cgroup_disable=pressure restrict_cma_redirect=false fw_devlink.sync_state=timeout deferred_probe_timeout=30"
fdtput -t s "$T/rb.dtb" /chosen bootargs "$DT_BOOTARGS"
fdtput -t s "$T/rb.dtb" /soc a52sxq,realboot-base "$NAME"
dtc -q -I dtb -O dtb -o "$W/vendor_boot.dtb" "$T/rb.dtb"
D=$W/vendor_boot.dtb

fdtget -l "$D" / | grep -qx __symbols__ || fail "base dtb has no __symbols__"
for p in /soc/qcom,wdt@17c10000 /soc/timer /chosen /reserved-memory /firmware/android; do
	fdtget -l "$D" $p >/dev/null 2>&1 || fail "$p missing"; done
for l in soc intc reserved_memory aliases firmware wdog arch_timer qcom_tzlog; do
	fdtget "$D" /__symbols__ $l >/dev/null 2>&1 || fail "label $l lost"; done
[ "$(fdtget "$D" / qcom,msm-id)" = "475 65536 515 65536" ] && [ "$(fdtget "$D" / qcom,board-id)" = "0 0" ] \
	|| fail "root msm-id/board-id are not the stock values"
fdtget -l "$D" /reserved-memory | grep -qi '^kaslr_region@a0001000$' || fail "no kaslr_region@A0001000"
fdtget -l "$D" /reserved-memory | grep -qi '^ramoops@f0b00000$' || fail "no ramoops@F0B00000"
if fdtget -l "$D" /reserved-memory | grep -qi 'rmtfs\|^a52ram\|^kexec-live\|^uh_guest_region\|^uh_heap_region'; then
	fail "unexpected reserved-memory node"; fi
if fdtget -l "$D" / | grep -qx hypervisor; then fail "/hypervisor in the tree"; fi
[ "$(fdtget "$D" /soc/ssusb@a600000 extcon | wc -w)" = 2 ] || fail "ssusb extcon is not <&eud>, <&a52sxq_usb_extcon>"

# -p 65536: the ABL hangs without free space in the dtbo entry
sed "s|@MARKER@|$NAME|" "$A5/realboot/dts/a52sxq-realboot-dtbo.dts" > "$W/dtbo.dts"
dtc -q -@ -p 65536 -I dts -O dtb -o "$W/realboot.dtbo" "$W/dtbo.dts"
fdtget -l "$W/realboot.dtbo" / | grep -qx __fixups__ || fail "dtbo has no __fixups__"
fdtoverlay -i "$D" -o "$W/merged-by-abl.dtb" "$W/realboot.dtbo" || fail "dtbo does not apply on the base"
[ "$(stat -c %s "$W/merged-by-abl.dtb")" -lt $((0x201000)) ] || fail "merged dtb >= 0x201000"
[ "$(fdtget "$W/merged-by-abl.dtb" /soc a52sxq,realboot)" = "$NAME" ] || fail "dtbo marker not applied"
mkdtboimg create "$O/dtbo.img" --page_size=4096 "$W/realboot.dtbo"

cp "$D" "$O/dtb.img"
