PASMO ?= pasmo
PYTHON ?= python3

ASM := missile.asm
BIN := .tmp/missile.bin
SYM := .tmp/missile.sym
DBG := .tmp/missile.dbg
CMD := missile.cmd
SOUND_INCLUDES := $(wildcard *.inc)

.PHONY: all run clean

all: $(CMD)

run: $(CMD)
	@: $${SDLTRS:?SDLTRS environment variable is not set (point it to the sdl2trs binary)}
	"$${SDLTRS}" "$(CMD)"

.tmp:
	mkdir -p .tmp

intro-music.inc intro-pickup.inc &: tools/gen-intro-music.py
	$(PYTHON) tools/gen-intro-music.py

instructions-music.inc instructions-border-data.inc instructions-border-pads.inc &: tools/gen-instructions-music.py tools/gen-intro-music.py
	$(PYTHON) tools/gen-instructions-music.py

$(BIN): $(ASM) $(SOUND_INCLUDES) intro-music.inc intro-pickup.inc instructions-music.inc instructions-border-data.inc instructions-border-pads.inc tools/gen-gameplay-timing.py Makefile | .tmp
	$(PYTHON) tools/gen-gameplay-timing.py --pasmo "$(PASMO)"
	$(PASMO) -d --bin .tmp/missile-timed.asm $@ $(SYM) > $(DBG)
	$(PYTHON) tools/gen-gameplay-timing.py --verify

$(CMD): $(BIN) tools/gen-cmd.py
	$(PYTHON) tools/gen-cmd.py --bin "$(BIN)" --sym "$(SYM)" --dbg "$(DBG)" --out "$(CMD)"

clean:
	rm -f $(BIN) $(SYM) $(DBG)
