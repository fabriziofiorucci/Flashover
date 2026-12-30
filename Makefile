# make            build/ and dist/: the demo as .prg and .tap
# make SCENE=6    only build/: starts at the seventh scene (counting from 0)
SCENE ?= 0
AS = 64tass -q -Wall

.PHONY: all clean
all:
	mkdir -p build
	$(AS) -Wno-implied-reg -Wno-shadow --long-branch -b -DFIRSTSC=$(SCENE) \
	  -o build/demo.bin -L build/demo.lst -l build/demo.lbl src/main.asm
	python3 tools/pack.py build/demo.bin build/demo.lz 0x1b00
	$(AS) -I . -o build/flashover.prg src/boot.asm
	python3 tools/mktap.py build/flashover.prg build/flashover.tap FLASHOVER
ifeq ($(SCENE),0)
	mkdir -p dist
	cp build/flashover.prg build/flashover.tap dist/
endif

clean:
	rm -rf build
