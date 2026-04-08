`timescale 1ns / 1ps

module i2c_master_tb (
    input wire clock,
    input wire reset
);

  localparam logic [6:0] SlaveAddress = 7'b0101000;


  logic [6:0] slave_address;
  logic operation;
  logic is_operation_enabled;
  logic [7:0] write_data;
  wire [7:0] read_data;
  wire operation_tick;

  wire scl;
  wire sda;

  assign (pull1, pull0) scl = 1'b1;
  assign (pull1, pull0) sda = 1'b1;

  // UUT
  i2c_master m (.*);

  i2c_slave_echo #(.SLAVE_ADDR(SlaveAddress)) slave_inst (.*);

  initial begin
    $display("--- Starting I2C Simulation ---");

    slave_address = SlaveAddress;

    operation = 1'b0;
    write_data = 8'hde;
    is_operation_enabled = 1'b1;
    repeat (2) @(operation_tick);
    is_operation_enabled = 1'b0;
    @(operation_tick);
    $display("[testbench] Write completed.");

    operation = 1'b1;
    is_operation_enabled = 1'b1;
    repeat (2) @(operation_tick);
    is_operation_enabled = 1'b0;
    @(operation_tick);
    #1;
    $display("[testbench] data: 0x%h", read_data);

    $display("--- Simulation Finished ---");
    $finish;
  end

endmodule
