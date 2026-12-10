TOP := $(abspath $(CURDIR)/../../../../..)
abs = $(if $(filter /%,$(1)),$(1),$(TOP)/$(1))
KOUT := $(call abs,$(O))
KSRC := $(call abs,$(KERNEL_SRC))
EXT_OUT := $(abspath $(KOUT)/../KERNEL_A52SXQ_OBJ)

CLEAN_ENV := env -u MAKEFLAGS -u MFLAGS -u MAKEOVERRIDES -u MAKELEVEL -u M -u O -u KERNEL_SRC \
	-u KBUILD_EXTRA_SYMBOLS -u INSTALL_MOD_PATH -u INSTALL_MOD_STRIP -u LOCALVERSION
TOOLS := CLANG=$$(dirname $$(command -v clang)) RUSTBIN=$$(dirname $$(command -v rustc)) \
	BINDGEN=$$(command -v bindgen)
CHECK_TOOLS := for t in clang rustc bindgen rsync patch python3; do \
	command -v $$t >/dev/null || { echo "a52sxq: $$t not on PATH" >&2; exit 1; }; done

.PHONY: all modules modules_install

all: modules

modules:
	@test -f $(KOUT)/Module.symvers || { echo "a52sxq: no $(KOUT)/Module.symvers" >&2; exit 1; }
	@$(CHECK_TOOLS)
	mkdir -p $(EXT_OUT)
	ln -sfn $(KOUT) $(EXT_OUT)/gki
	$(CLEAN_ENV) OUT=$(EXT_OUT) $(TOOLS) bash $(KSRC)/build.sh config stage soc vendor

modules_install:
	set -e; \
	R=$$(cat $(KOUT)/include/config/kernel.release); \
	RL=$$(cat $(EXT_OUT)/lahaina/include/config/kernel.release); \
	if [ "$$R" != "$$RL" ]; then echo "a52sxq: release mismatch: GKI $$R, vendor modules $$RL" >&2; exit 1; fi; \
	D=$(call abs,$(INSTALL_MOD_PATH))/lib/modules/$$R; \
	STRIP=$$(dirname $$(command -v clang))/llvm-strip; \
	mkdir -p $$D/updates $$D/extra; \
	find $(EXT_OUT)/soc-repo-staging -name '*.ko' -not -path '*/.tmp*' | while read -r k; do \
		$$STRIP --strip-debug -o $$D/updates/$$(basename $$k) $$k; done; \
	find $(KSRC)/vendor/qcom/opensource $(KSRC)/vendor/a52sxq -name '*.ko' -not -path '*/.tmp*' | while read -r k; do \
		$$STRIP --strip-debug -o $$D/extra/$$(basename $$k) $$k; done; \
	python3 $(CURDIR)/dedupe.py $$D $(KSRC)/vendor/a52sxq/firststage/stages/MAP.txt
