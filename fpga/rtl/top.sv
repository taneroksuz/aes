// Registers around the core for the FPGA measurements. The ports of the core
// are wider than the packages of the boards, so the inputs are shifted in and
// the result is shifted out serially. All paths of the core start and end at a
// register, which makes its timing measurable.
module top #(
    parameter VARIANT = 128
) (
    input  logic clk,
    input  logic rst,
    input  logic start,
    input  logic encrypt,
    input  logic shift,
    input  logic serial_in,
    output logic serial_out,
    output logic ready
);
  timeunit 1ns; timeprecision 1ps;

  logic rst_q;
  logic start_q;
  logic encrypt_q;
  logic shift_q;
  logic serial_q;
  logic ready_q;

  logic [VARIANT-1:0] key;
  logic [127:0] data_in;
  logic [127:0] data_out;
  logic [127:0] result;
  logic core_ready;

  aes #(
      .KEY_BITS(VARIANT)
  ) core (
      .rst(rst_q),
      .clk(clk),
      .start(start_q),
      .encrypt(encrypt_q),
      .key_in(key),
      .data_in(data_in),
      .data_out(data_out),
      .ready(core_ready)
  );

  always_ff @(posedge clk) begin
    rst_q     <= rst;
    start_q   <= start;
    encrypt_q <= encrypt;
    shift_q   <= shift;
    serial_q  <= serial_in;
    ready_q   <= core_ready;

    if (shift_q) {key, data_in} <= {key[VARIANT-2:0], data_in, serial_q};

    if (core_ready) result <= data_out;
    else if (shift_q) result <= {result[126:0], 1'b0};
  end

  assign serial_out = result[127];
  assign ready = ready_q;

endmodule
