A52SXQ_GEN_MODULES := $(patsubst %/,%,$(dir $(lastword $(MAKEFILE_LIST))))/gen-modules.sh

$(INSTALLED_DTBIMAGE_TARGET): $(TARGET_PREBUILT_INT_KERNEL)
ifeq ($(A52SXQ_FIRST_STAGE_MODULES),)
	@echo "error: no first-stage module list, run $(A52SXQ_GEN_MODULES) and build again" >&2; exit 1
endif
	$(hide) cp $(KERNEL_OUT)/arch/$(KERNEL_ARCH)/boot/dts/vendor/qcom/yupik-a52sxq.dtb $@
