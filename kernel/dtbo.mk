include $(dir $(lastword $(MAKEFILE_LIST)))dt-rules.mk

$(BOARD_PREBUILT_DTBOIMAGE): $(A52SXQ_DT_OUT)/dtbo.img
	$(hide) mkdir -p $(dir $@) && cp $< $@
