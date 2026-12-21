SJASMPLUS ?= sjasmplus
ZIP ?= zip
ICONV ?= iconv
MFORMAT ?= mformat
MMD ?= mmd
MCOPY ?= mcopy

BUILD_DIR ?= build
DIST_DIR ?= distrib
VERSION := $(shell awk -F '"' 'NF > 1 { print $$2; exit }' version.inc)
PACKAGE_ROOT := $(BUILD_DIR)/package
PACKAGE_DIR := $(PACKAGE_ROOT)/FN
EXE := $(PACKAGE_DIR)/FN.EXE
ARCHIVE := $(DIST_DIR)/flexnavigator-$(VERSION).zip
FLOPPY := $(BUILD_DIR)/fn.img

CORE_SOURCES := $(filter-out fn_export.inc,$(wildcard *.z80 *.inc)) fnfont.bin fnhelp_t.bin
EDITOR_SOURCES := $(wildcard editor/*.z80 editor/*.inc)
VIEWER_SOURCES := $(wildcard viewer/*.z80 viewer/*.inc)
COPY_DOCS := $(addprefix $(PACKAGE_DIR)/,FNHELP.TXT README.TXT)
CHANGES := $(PACKAGE_DIR)/CHANGES.TXT
USER_MENU := $(PACKAGE_DIR)/FN.MNU
DOCS := $(COPY_DOCS) $(CHANGES)
PLUGINS := $(addprefix $(PACKAGE_DIR)/FLX/,CDPLAYER.FLX FLX-DATE.FLX TEST.FLX)
PACKAGE_FILES := $(EXE) $(DOCS) $(USER_MENU) $(PLUGINS)

MAME_RELEASE ?= $(or $(SPRINTER_MAME_RELEASE),../mame_images/mame_release_v306_25.05.2025)
MAME ?= $(or $(SPRINTER_MAME),mame)
MAME_BIOS ?= v3.06
MAME_ROMPATH ?= $(or $(wildcard $(MAME_RELEASE)/roms),roms)
DSS_IMAGE ?= $(or $(SPRINTER_MAME_SYSTEM_DISK),$(MAME_RELEASE)/IMG/sp_hdd_sys.chd)
MAME_STATE ?= $(BUILD_DIR)/mame
MAME_ARGS ?=

.PHONY: all dist run
.DELETE_ON_ERROR:

all: $(EXE)

dist: $(ARCHIVE)

run: $(FLOPPY)
	@test -f "$(DSS_IMAGE)" || { echo "Set DSS_IMAGE to a bootable Sprinter DSS CHD." >&2; exit 1; }
	@mkdir -p "$(MAME_STATE)/cfg" "$(MAME_STATE)/nvram" "$(MAME_STATE)/diff"
	@printf '%s\n' 'FlexNavigator is on B:\FN\FN.EXE'
	"$(MAME)" sprinter -skip_gameinfo -window -nofilter \
		-bios "$(MAME_BIOS)" -rompath "$(MAME_ROMPATH)" \
		-cfg_directory "$(MAME_STATE)/cfg" -nvram_directory "$(MAME_STATE)/nvram" \
		-hard1 "$(DSS_IMAGE)" -diff_directory "$(MAME_STATE)/diff" \
		-beta:wd179x:1 35hd -flop2 "$(FLOPPY)" $(MAME_ARGS)

$(EXE): $(CORE_SOURCES) $(EDITOR_SOURCES) $(VIEWER_SOURCES) Makefile
	@mkdir -p "$(@D)"
	@set -eu; \
		work=$$(mktemp -d "$(abspath $(BUILD_DIR))/assemble.XXXXXX"); \
		trap 'rm -rf "$$work"' EXIT; \
		mkdir "$$work/bin" "$$work/editor" "$$work/viewer"; \
		cp $(CORE_SOURCES) "$$work/"; \
		cp $(EDITOR_SOURCES) "$$work/editor/"; \
		cp $(VIEWER_SOURCES) "$$work/viewer/"; \
		cd "$$work"; \
		$(SJASMPLUS) --msg=err --exp=fn_export.inc fn.z80; \
		(cd editor && $(SJASMPLUS) --msg=err feditor.z80); \
		(cd viewer && $(SJASMPLUS) --msg=err fviewer.z80); \
		$(SJASMPLUS) --msg=err fnloader.z80; \
		cat bin/fnloader.exe bin/fnmain.bin bin/fnfunc.bin bin/fnview.bin \
			bin/fnedit.bin bin/fnhelp.bin bin/fnfont.bin > FN.EXE; \
		mv FN.EXE "$(abspath $@)"

$(PACKAGE_DIR)/FNHELP.TXT: fnhelp.txt
$(PACKAGE_DIR)/README.TXT: readme.txt
$(USER_MENU): FN.MNU
$(PACKAGE_DIR)/FLX/CDPLAYER.FLX: plugins/cdplayer/cdplayer.flx
$(PACKAGE_DIR)/FLX/FLX-DATE.FLX: plugins/flx_date/flx-date.flx
$(PACKAGE_DIR)/FLX/TEST.FLX: plugins/test/TEST.FLX

$(COPY_DOCS) $(USER_MENU) $(PLUGINS):
	@mkdir -p "$(@D)"
	cp "$<" "$@"

$(CHANGES): changes.txt Makefile
	@mkdir -p "$(@D)"
	@set -eu; \
		work=$$(mktemp -d "$(@D)/changes.XXXXXX"); \
		trap 'rm -rf "$$work"' EXIT; \
		$(ICONV) -f UTF-8 -t CP866 "$<" > "$$work/CHANGES.TXT"; \
		mv "$$work/CHANGES.TXT" "$@"

$(ARCHIVE): $(PACKAGE_FILES) Makefile
	@mkdir -p "$(@D)"
	@set -eu; \
		work=$$(mktemp -d "$(abspath $(@D))/zip.XXXXXX"); \
		trap 'rm -rf "$$work"' EXIT; \
		cd "$(PACKAGE_ROOT)"; \
		$(ZIP) -q "$$work/flexnavigator.zip" $(patsubst $(PACKAGE_ROOT)/%,%,$(PACKAGE_FILES)); \
		mv "$$work/flexnavigator.zip" "$(abspath $@)"
	@printf '%s\n' "$@"

$(FLOPPY): $(PACKAGE_FILES) Makefile
	@set -eu; \
		image=$$(mktemp "$@.XXXXXX"); \
		trap 'rm -f "$$image"' EXIT; \
		$(MFORMAT) -i "$$image" -C -f 1440 -v FLEXNAV ::; \
		$(MMD) -i "$$image" ::/FN ::/FN/FLX; \
		$(MCOPY) -i "$$image" "$(EXE)" $(DOCS) "$(USER_MENU)" ::/FN/; \
		$(MCOPY) -i "$$image" $(PLUGINS) ::/FN/FLX/; \
		mv "$$image" "$@"
