import axi_i2c_pkg::*;

`timescale 1ns / 1ps

module axi_i2c_master_tb (
    input wire clk,
    input wire rst
);

  localparam logic [6:0] SlaveAddress = 7'b0101000;

  wire aclk;
  wire aresetn;
  logic [7:0] awaddr;
  logic [2:0] awprot;
  logic awvalid;
  wire awready;
  logic [31:0] wdata;
  logic [3:0] wstrb;
  logic wvalid;
  wire wready;
  wire [1:0] bresp;
  wire bvalid;
  logic bready;
  logic [7:0] araddr;
  logic [2:0] arprot;
  logic arvalid;
  wire arready;
  wire [31:0] rdata;
  wire [1:0] rresp;
  wire rvalid;
  logic rready;

  logic [31:0] status;

  wire scl;
  wire sda;

  assign (pull1, pull0) scl = 1'b1;
  assign (pull1, pull0) sda = 1'b1;
  assign aclk = clk;
  assign aresetn = ~rst;

  // UUT
  axi_i2c_master m (.*);

  i2c_slave_echo #(.SLAVE_ADDR(SlaveAddress)) slave_inst (.*);

  task automatic axi_write(input logic [7:0] addr, input logic [31:0] data,
                           input logic [3:0] strb = 4'hf);
    // --- Address and Data Phase ---
    // Note: In many simple AXI-Lite masters, we drive these simultaneously
    awaddr  = addr;
    awvalid = 1'b1;
    wdata   = data;
    wstrb   = strb;
    wvalid  = 1'b1;
    bready  = 1'b1;  // Ready to accept response

    // Wait for address and data to be accepted
    fork
      begin
        wait (awready);
        @(posedge aclk);
        awvalid = 1'b0;
      end
      begin
        wait (wready);
        @(posedge aclk);
        wvalid = 1'b0;
      end
    join

    // --- Response Phase ---
    wait (bvalid);
    if (bresp != 2'b00) begin
      $display("[AXI WRITE ERR] Addr: 0x%h, Resp: %b", addr, bresp);
    end
    @(posedge aclk);
    bready = 1'b0;

    $display("[AXI WRITE] Addr: 0x%h, Data: 0x%h", addr, data);
  endtask

  task automatic axi_read(input logic [7:0] addr, output logic [31:0] data);
    // --- Address Read Phase ---
    araddr  = addr;
    arvalid = 1'b1;
    rready  = 1'b1;

    wait (arready);
    @(posedge aclk);
    arvalid = 1'b0;

    // --- Data Read Phase ---
    wait (rvalid);
    data = rdata;  // Capture the output data
    if (rresp != 2'b00) begin
      $display("[AXI READ ERR] Addr: 0x%h, Resp: %b", addr, rresp);
    end

    @(posedge aclk);
    rready = 1'b0;

    $display("[AXI READ] Addr: 0x%h, Data: 0x%h", addr, data);
  endtask

  initial begin
    @(negedge rst);
    $display("--- Starting I2C Simulation ---");

    axi_write(I2C_NBY, 32'd1);
    axi_write(I2C_ADR, {25'b0, SlaveAddress});
    axi_write(I2C_TDR, {24'b0, 8'hde});
    axi_write(I2C_CFG, {28'b0, 1'b0, 1'b0, 1'b0, 1'b1});

    do begin
      axi_read(I2C_CFG, status);
    end while (status[1] != 1'b1);
    repeat (10) @(posedge clk);

    // TODO: Test and debug read.

    //axi_write(I2C_CFG, {28'b0, 1'b0, 1'b1, 1'b0, 1'b0});
    //do begin
    //  axi_read(I2C_CFG, status);
    //end while (status[3] != 1'b1);

    //axi_read(I2C_RDR, status);

    $display("--- Simulation Finished ---");
    $finish;
  end

endmodule
