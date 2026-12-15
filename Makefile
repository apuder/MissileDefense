PASMO ?= pasmo
PYTHON ?= python3

ASM := missile.asm
BIN := .tmp/missile.bin
CMD := missile.cmd

BASE_ADDR := 0x5200
ENTRY_ADDR := 0xA870

.PHONY: all clean

all: $(CMD)

.tmp:
	mkdir -p .tmp

$(BIN): $(ASM) | .tmp
	$(PASMO) --bin $< $@

$(CMD): $(BIN)
	$(PYTHON) -c 'from pathlib import Path; base=int("$(BASE_ADDR)",0); entry=int("$(ENTRY_ADDR)",0); data=Path("$(BIN)").read_bytes();\
assert len(data) % 256 == 0, f"binary size must be multiple of 256, got {len(data)}";\
out=b"".join(bytes((0x01,0x02,(base+page*256)&0xFF,((base+page*256)>>8)&0xFF))+data[page*256:(page+1)*256] for page in range(len(data)//256))+bytes((0x02,0x02,entry&0xFF,(entry>>8)&0xFF));\
Path("$(CMD)").write_bytes(out)'

clean:
	rm -f $(BIN)
