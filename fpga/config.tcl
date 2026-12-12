# Settings of this project for fpga/vivado/synthesis.tcl and
# fpga/quartus/synthesis.tcl, which are the same in aes, sha2 and sha3.

# synthesizable sources, relative to the repository root
set sources {rtl/aes.sv fpga/rtl/top.sv}

# values of the parameter VARIANT of fpga/rtl/top.sv
set variants {128 192 256}

# clock constraint in MHz; a clock far above the limit of the core makes the
# tools duplicate logic and distorts the resources
set clock 15
