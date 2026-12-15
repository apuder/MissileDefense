PASMO ?= pasmo
PYTHON ?= python3

ASM := missile.asm
BIN := .tmp/missile.bin
SYM := .tmp/missile.sym
DBG := .tmp/missile.dbg
CMD := missile.cmd

.PHONY: all run clean

all: $(CMD)

run: $(CMD)
	@: $${SDLTRS:?SDLTRS environment variable is not set (point it to the sdl2trs binary)}
	"$${SDLTRS}" "$(CMD)"

.tmp:
	mkdir -p .tmp

$(BIN): $(ASM) | .tmp
	$(PASMO) -d --bin $< $@ $(SYM) > $(DBG)

$(CMD): $(BIN)
	$(PYTHON) tools/gen-cmd.py --bin "$(BIN)" --sym "$(SYM)" --dbg "$(DBG)" --out "$(CMD)"

clean:
	rm -f $(BIN) $(SYM) $(DBG)
