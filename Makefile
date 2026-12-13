# -----------------------------------------
# Makefile – C64 project builder (ACME + VICE)
# -----------------------------------------

PROJECT  = warp-junction
DISKNAME = WARP JUNCTION
DISKID   = TT
PRGNAME  = warp junction

ASM    = acme
EMU    = x64sc
SRC    = main.asm
SRCS   = $(wildcard *.asm) $(wildcard gfx/*.asm) $(wildcard levels/*.asm)
WJ     = cd tools/wj && go run . -root ../..
TARGET ?= $(PROJECT).prg

include lib/acmelib/acmelib.mk
DISK   = $(PROJECT).d64

METADATA = $(firstword $(wildcard we.metadata.json metadata.json) we.metadata.json)

UNAME_S := $(shell uname -s)

# CI/CD variables
VERSION_FILE = .version

all: build

deps:
ifdef WARPENGINE_DEVCONTAINER
	@echo "In the dev container: ACME and cc65 are installed already."
else ifeq ($(UNAME_S),Darwin)
	@command -v brew >/dev/null 2>&1 || { echo "Homebrew kell ehhez. Telepitsd: https://brew.sh"; exit 1; }
	brew install acme vice
else
	@echo "A 'deps' target csak macOS-en (Darwin) automatikus. Detektalt OS: $(UNAME_S)"
	@echo "Telepitsd kezzel: acme assembler + VICE emulator (x64sc)."
	@exit 1
endif

build: $(DISK)

$(TARGET): $(SRCS) $(ACMELIB_SRCS)
	$(ASM) -f cbm -o $(TARGET) $(SRC)

# the release is the disk: the game keeps WJ.SAVE on it (cc1541 in CI, c1541 of VICE on a desktop)
$(DISK): $(TARGET)
	rm -f $@
	@if command -v cc1541 >/dev/null 2>&1; then \
	  cc1541 -q -n "$(DISKNAME)" -i "$(DISKID)" -f "$(PRGNAME)" -w $(TARGET) $@; \
	else \
	  c1541 -format "$(DISKNAME),$(DISKID)" d64 $@ -write $(TARGET) "$(PRGNAME)" >/dev/null; \
	fi

run: build
	$(EMU) -autostart $(DISK)

check: build
	cd tools/wj && go vet ./... && go test ./...
	$(WJ) check

# levels/levels.asm and levels/selftest.asm from the generator (commit the result)
levels:
	$(WJ) generate

# plays the self-test games in the emulator; the result screen is selftest.png
selftest:
	$(ASM) -f cbm -DAUTOPLAY=1 -o $(PROJECT)-selftest.prg $(SRC)
	$(EMU) -console -warp -autostartprgmode 1 -limitcycles 1500000000 -exitscreenshot selftest.png $(PROJECT)-selftest.prg >/dev/null 2>&1 || true

clean:
	rm -f $(TARGET) $(DISK) selftest.png $(PROJECT)-*.prg $(PROJECT)-*.metadata.json $(VERSION_FILE)

rebuild: clean build

rebuildrun: clean build run

.PHONY: all deps build run check levels selftest clean rebuild rebuildrun
