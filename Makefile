BASEDIR := $(patsubst %/,%,$(dir $(abspath $(lastword $(MAKEFILE_LIST)))))

# 128, 192 or 256
KEY_BITS ?= 256

# multiple of 16, at most 4096
PLAINTEXT_BYTES ?= 1024

# 1 writes a waveform
DUMP ?= 0

# tool commands
CXXFLAGS  ?= -O3
VERILATOR ?= verilator

BUILD   := $(BASEDIR)/build
VECTORS := $(BUILD)/vectors/$(KEY_BITS)-$(PLAINTEXT_BYTES)
MAIN    := $(BUILD)/cpp/main
MODEL   := $(BUILD)/sim/$(if $(filter 1,$(DUMP)),trace,fast)
TRACE   := $(if $(filter 1,$(DUMP)),--trace --trace-structs --trace-max-array 128)

.DEFAULT_GOAL := all
.DELETE_ON_ERROR:
.PHONY: all help generate compile run simulate clean

all:
	$(MAKE) generate
	$(MAKE) run
	$(MAKE) simulate

help:
	@echo "usage: make [target] [VARIABLE=value ...]"
	@echo
	@echo "targets:"
	@echo "  all         generate, run and simulate (default)"
	@echo "  generate    write new random test vectors with OpenSSL"
	@echo "  compile     compile the C++ implementation"
	@echo "  run         check the C++ implementation against the test vectors"
	@echo "  simulate    check the RTL against the test vectors with Verilator"
	@echo "  clean       remove build/"
	@echo
	@echo "variables:"
	@echo "  KEY_BITS=$(KEY_BITS)  128, 192 or 256"
	@echo "  PLAINTEXT_BYTES=$(PLAINTEXT_BYTES)  multiple of 16, at most 4096"
	@echo "  DUMP=$(DUMP)  1 writes the waveform build/vectors/<key bits>-<plaintext bytes>/aes_tb.vcd"
	@echo
	@echo "FPGA implementation: fpga/run.sh, fpga/run.ps1 (see README.md)"

generate:
	$(BASEDIR)/scripts/generate.sh $(VECTORS) $(KEY_BITS) $(PLAINTEXT_BYTES)

$(VECTORS)/plaintext.hex:
	$(BASEDIR)/scripts/generate.sh $(VECTORS) $(KEY_BITS) $(PLAINTEXT_BYTES)

compile: $(MAIN)

$(MAIN): $(wildcard $(BASEDIR)/cpp/*.cpp $(BASEDIR)/cpp/*.h)
	@mkdir -p $(@D)
	$(CXX) $(CXXFLAGS) $(filter %.cpp,$^) -o $@

run: $(MAIN) $(VECTORS)/plaintext.hex
	cd $(VECTORS) && $(MAIN) $(KEY_BITS) $(PLAINTEXT_BYTES)

$(MODEL)/Vaes_tb: $(BASEDIR)/rtl/aes.sv $(BASEDIR)/tb/aes_tb.sv
	@mkdir -p $(MODEL)
	$(VERILATOR) --binary -j 0 -Wno-UNOPTFLAT $(TRACE) --top-module aes_tb --Mdir $(MODEL) $^ > $(MODEL)/build.log 2>&1 \
	  || { cat $(MODEL)/build.log; exit 1; }

simulate: $(MODEL)/Vaes_tb $(VECTORS)/plaintext.hex
	cd $(VECTORS) && $(MODEL)/Vaes_tb +KEY_BITS=$(KEY_BITS)

clean:
	rm -rf $(BUILD)
