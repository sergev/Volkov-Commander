# Volkov Commander 4.99.10: build and tests.
#
#   make                       # VC.COM, VC.OVL and VC.HLP in build/4.99.10
#   make test-kvikdos-4.99.10     # test suite in the kvikdos emulator
#   make test-lfn              # long file names, under MS-DOS 7.1 in neo-dos
#   make test                  # both
#   make package               # the ZIP file of a release, build/vc49910.zip
#   make clean
#
# The kvikdos suite is a set of C programs that link against the kvikdos
# 8086 emulator (third_party/kvikdos), start VC.COM, press keys and read
# the text screen. A single group:
#
#   make check-test_viewer     # or 4.05: make check-test_viewer VERSION=4.05
#
# Everything generated goes to build/: the programs to build/<version>, the
# tests to build/tests, their coverage dumps to build/coverage.
#
# The historical 4.05 is the reference for the editor. It is built with TASM
# in QEMU (./build.sh 4.05) and tested with make test-kvikdos-4.05.

.PHONY: all package build-tests clean test test-kvikdos-4.05 test-kvikdos-4.99.10 \
        test-qemu-4.05 test-qemu-4.99.10 test-lfn

SRC  = versions/4.99.10
OUT  = build/4.99.10

ifeq ($(shell uname -s),Darwin)
JWASM ?= $(CURDIR)/third_party/jwasm/bin/jwasm-macos-arm64
else
JWASM ?= $(CURDIR)/third_party/jwasm/bin/jwasm-linux-x86_64
endif

all: $(OUT)/VC.COM $(OUT)/VC.OVL $(OUT)/VC.HLP

# HelpVer in VCDATA.INC, which VC compares with the header of the file
HELPVER = $(shell sed -n "s/^HelpVer.*'\(.*\)'.*/\1/p" $(SRC)/VCDATA.INC)

$(OUT)/VC.HLP: $(SRC)/VCHELP.TXT $(SRC)/VCDATA.INC tools/vchelp.py
	@mkdir -p $(OUT)
	python3 tools/vchelp.py make $(SRC)/VCHELP.TXT "$(HELPVER)" $@

$(OUT)/VC.COM: $(SRC)/VC.ASM $(SRC)/VCDATA.INC
	@mkdir -p $(OUT)
	cd $(SRC) && $(JWASM) -q -Zg -Zne -DOFFICIAL -bin -Fo$(CURDIR)/$@ VC.ASM

$(OUT)/VC.OVL: $(SRC)/VCOVL.ASM $(wildcard $(SRC)/*.INC) tools/check_segments.py
	@mkdir -p $(OUT)
	cd $(SRC) && $(JWASM) -q -Zne -DOFFICIAL -DTASMIDENT -Fl$(CURDIR)/$(OUT)/VCOVL.LST \
	    -Fo$(CURDIR)/$@ -mz VCOVL.ASM
	@python3 tools/check_segments.py $(OUT)/VCOVL.LST || { rm -f $@; exit 1; }

PACKAGE = build/vc49910.zip

package: $(PACKAGE)

$(PACKAGE): $(OUT)/VC.COM $(OUT)/VC.OVL $(OUT)/VC.HLP $(SRC)/VCDATA.INC $(wildcard package/*) $(SRC)/LICENSE.TXT tools/package.py
	python3 tools/package.py $(OUT) $@

KVIKDOS_DIR = third_party/kvikdos

# Tests that work against original VC.COM for both 4.05 and 4.99.
TEST_GROUPS_BASE = \
    test_basic test_viewer test_viewer_hex \
    test_fileops_copy test_fileops_adv test_fileops_sel test_fileops_nav \
    test_menu test_menu_features test_menu_nav \
    test_dialogs test_event_loop test_event_keys \
    test_panel_adv test_panel_keys \
    test_coverage_deep test_coverage_gaps test_coverage_gaps2 \
    test_error_inject test_error_access \
    test_render_panel test_cmdline_edit \
    test_nav_edges test_recovery

TEST_GROUPS_EDITOR = test_editor test_deep_editors test_gaps_editors

# Selection/filter key routing and dialogs differ in the overlay-based 4.99
# alpha. Keep the source-build behavior oracle with the 4.05 suite.
TEST_GROUPS_BEHAVIOR_4_05 = test_select_filter

# Exact source-build UI contract. 4.99.10 has a different implementation and
# is deliberately not covered by the 4.05-specific character/attribute oracle.
TEST_GROUPS_CONTRACT_4_05 = test_screen_contract test_viewer_contract \
                            test_selection_contract test_copy_contract \
                            test_mutation_contract test_menu_contract \
                            test_panel_metadata_contract \
                            test_help_contract test_user_menu_contract \
                            test_find_contract

TEST_GROUPS_4_05    = $(TEST_GROUPS_BASE) $(TEST_GROUPS_EDITOR) \
                      $(TEST_GROUPS_BEHAVIOR_4_05) \
                      $(TEST_GROUPS_CONTRACT_4_05)
TEST_GROUPS_4_99_10    = $(TEST_GROUPS_BASE) $(TEST_GROUPS_EDITOR)

TEST_BINS_4_05    = $(addprefix build/tests/, $(TEST_GROUPS_4_05))
TEST_BINS_4_99_10 = $(addprefix build/tests/, $(TEST_GROUPS_4_99_10))

# All test binaries (union — same C files, build once)
TEST_BINS_ALL = $(addprefix build/tests/, $(sort $(TEST_GROUPS_4_05) $(TEST_GROUPS_4_99_10)))

KVIKDOS_CPU_DEPS = $(KVIKDOS_DIR)/cpu8086.c $(KVIKDOS_DIR)/cpu8086.h \
                   $(KVIKDOS_DIR)/cpu8086_xt.h $(KVIKDOS_DIR)/mini_kvm.h \
                   $(KVIKDOS_DIR)/XTulator/XTulator/cpu/cpu.c
KVIKDOS_SRC_DEPS = $(KVIKDOS_DIR)/kvikdos.c $(KVIKDOS_DIR)/mini_kvm.h

CFLAGS     = -O2 -W -Wall -Wextra -Werror=implicit-function-declaration \
             -fno-strict-aliasing -Wno-overlength-strings
CPU_CFLAGS = -O2 -W -Wall -Wextra -Werror=implicit-function-declaration \
             -fno-strict-aliasing

# The emulator is built from a copy with our corrections: DOS clears the carry
# flag when AH=47h succeeds, kvikdos leaves it as it was.
KVIKDOS_COPY = build/kvikdos

$(KVIKDOS_COPY)/.patched: tests/patches/kvikdos.patch $(KVIKDOS_SRC_DEPS) $(KVIKDOS_CPU_DEPS) \
                          $(KVIKDOS_DIR)/test_harness.c $(KVIKDOS_DIR)/test_harness.h
	rm -rf $(KVIKDOS_COPY)
	mkdir -p $(KVIKDOS_COPY)
	cp -R $(KVIKDOS_DIR)/*.c $(KVIKDOS_DIR)/*.h $(KVIKDOS_DIR)/XTulator $(KVIKDOS_COPY)
	patch -s -d $(KVIKDOS_COPY) -p1 < tests/patches/kvikdos.patch
	touch $@

# Shared objects (built once, reused by all test binaries).
build/tests/test_harness.o: $(KVIKDOS_COPY)/.patched
	@mkdir -p $(@D)
	$(CC) $(CFLAGS) -c -o $@ $(KVIKDOS_COPY)/test_harness.c

build/tests/cpu8086.o: $(KVIKDOS_COPY)/.patched
	@mkdir -p $(@D)
	$(CC) $(CPU_CFLAGS) -c -o $@ $(KVIKDOS_COPY)/cpu8086.c

HARNESS = build/tests/test_harness.o build/tests/cpu8086.o

build/tests/test_%: tests/test_%.c tests/test_common.h $(HARNESS)
	$(CC) $(CFLAGS) -Wno-unused-function -I$(KVIKDOS_DIR) -o $@ $< $(HARNESS) -lpthread

build-tests: $(TEST_BINS_ALL)

# Parallel test programs. They mostly wait, so more than there are processors.
PARALLEL_JOBS ?= 16

VERSION ?= 4.99.10
VC_ENV = VC_BINARY=$(CURDIR)/build/$(1)/VC.COM \
         VC_OVL_PATH=$(if $(filter 4.99.10,$(1)),$(CURDIR)/build/$(1)/VC.OVL)

# The tests look for tests/fixtures and write their coverage dumps in the
# current directory, so they run in build/coverage with a link to tests.
IN_COVERAGE = mkdir -p build/coverage && ln -sfn ../../tests build/coverage/tests && \
              cd build/coverage &&

# Run test programs in parallel. $(1) = version, $(2) = test programs.
define run_kvikdos
	@echo "--- kvikdos: $(1) ($(words $(2)) tests, max $(PARALLEL_JOBS) parallel) ---"
	@test -f build/$(1)/VC.COM || { echo "build/$(1)/VC.COM not found, build $(1) first" >&2; exit 1; }
	@$(IN_COVERAGE) echo $(abspath $(2)) | tr ' ' '\n' | $(call VC_ENV,$(1)) xargs -P $(PARALLEL_JOBS) -n 1 env
endef

test-kvikdos-4.05: $(TEST_BINS_4_05)
	$(call run_kvikdos,4.05,$^)

test-kvikdos-4.99.10: all $(TEST_BINS_4_99_10)
	$(call run_kvikdos,4.99.10,$(TEST_BINS_4_99_10))

check-%: build/tests/% $(if $(filter 4.99.10,$(VERSION)),all)
	@$(IN_COVERAGE) $(call VC_ENV,$(VERSION)) $(abspath $<)

# QEMU e2e: boots real DOS with the built VC.COM.
test-qemu-4.05:
	bash tests/test_volkov_e2e.sh 4.05

test-qemu-4.99.10: package
	bash tests/test_volkov_e2e.sh 4.99.10

# MS-DOS 7.1 with long file names, in neo-dos. Skipped where that is missing.
test-lfn: package
	python3 tests/lfn/run.py

test: test-kvikdos-4.99.10 test-lfn

clean:
	rm -rf build
