A52SXQ_DTBO := $(KERNEL_OUT)/arch/$(KERNEL_ARCH)/boot/dts/vendor/qcom/a52sxq-sm7325-overlay.dtbo

$(BOARD_PREBUILT_DTBOIMAGE): $(TARGET_PREBUILT_INT_KERNEL) $(DTC) $(HOST_OUT_EXECUTABLES)/mkdtboimg$(HOST_EXECUTABLE_SUFFIX)
	$(hide) mkdir -p $(dir $@)
	$(hide) $(DTC) -q -I dtb -O dtb -p 65536 -o $(dir $@)a52sxq.dtbo $(A52SXQ_DTBO)
	$(HOST_OUT_EXECUTABLES)/mkdtboimg$(HOST_EXECUTABLE_SUFFIX) create $@ --page_size=$(BOARD_KERNEL_PAGESIZE) $(dir $@)a52sxq.dtbo
