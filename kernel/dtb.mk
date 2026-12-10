include $(dir $(lastword $(MAKEFILE_LIST)))dt-rules.mk

$(INSTALLED_DTBIMAGE_TARGET): $(A52SXQ_DT_OUT)/dtb.img
	$(hide) cp $< $@
