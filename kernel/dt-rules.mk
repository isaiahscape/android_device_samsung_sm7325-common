ifndef A52SXQ_DT_RULES
A52SXQ_DT_RULES := true

A52SXQ_KERNEL_DIR := $(patsubst %/,%,$(dir $(lastword $(MAKEFILE_LIST))))
A52SXQ_EXT_OUT := $(abspath $(TARGET_OUT_INTERMEDIATES)/KERNEL_A52SXQ_OBJ)
A52SXQ_DT_OUT := $(TARGET_OUT_INTERMEDIATES)/A52SXQ_DT_OBJ
A52SXQ_MKDTBOIMG := $(HOST_OUT_EXECUTABLES)/mkdtboimg$(HOST_EXECUTABLE_SUFFIX)

ifeq ($(A52SXQ_FIRST_STAGE_MODULES),)
$(error $(A52SXQ_KERNEL_DIR)/modules.vendor_boot is missing or empty, run $(A52SXQ_KERNEL_DIR)/import-realboot.sh)
endif

$(A52SXQ_DT_OUT)/dtb.img: $(TARGET_PREBUILT_INT_KERNEL) $(DTC) $(A52SXQ_MKDTBOIMG) \
		$(HOST_OUT_EXECUTABLES)/fdtget $(HOST_OUT_EXECUTABLES)/fdtput $(HOST_OUT_EXECUTABLES)/fdtoverlay \
		$(A52SXQ_KERNEL_DIR)/mkdtb.sh
	@echo "Building a52sxq device trees"
	$(hide) rm -rf $(dir $@) && mkdir -p $(dir $@)
	$(PATH_OVERRIDE) PATH=$(abspath $(HOST_OUT_EXECUTABLES)):$$PATH \
		bash $(A52SXQ_KERNEL_DIR)/mkdtb.sh $(abspath $(KERNEL_SRC)) $(A52SXQ_EXT_OUT) $(abspath $(dir $@))

$(A52SXQ_DT_OUT)/dtbo.img: $(A52SXQ_DT_OUT)/dtb.img
	$(hide) test -f $@

endif
