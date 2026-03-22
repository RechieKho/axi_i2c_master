`timescale 1ns / 1ps

/**
 * Updated I2C Slave Model
 * Synchronized to SCL edges to prevent Verilator race conditions.
 */
module i2c_slave_model (
    input wire scl,
    inout wire sda
);
  parameter [6:0] SLAVE_ADDR = 7'h50;

  reg [31:0] dummy_data = 32'hDEADBEEF;
  reg [ 2:0] byte_ptr = 0;
  reg [ 7:0] shift_reg;
  reg [ 7:0] addr_rw;
  reg        sda_out = 1'b1;

  // Open-drain simulation
  assign sda = sda_out ? 1'bz : 1'b0;

  integer i;

  initial begin
    forever begin
      sda_out = 1'b1;

      // 1. Wait for START Condition (SDA falling while SCL is high)
      @(negedge sda);
      if (scl) begin
        // 2. Shift in Address + R/W bit (Sample on POSedge)
        for (i = 7; i >= 0; i = i - 1) begin
          @(posedge scl);
          addr_rw[i] = sda;
        end

        // 3. Check Address
        if (addr_rw[7:1] == SLAVE_ADDR) begin
          // Drive ACK on NEGedge so Master sees it on POSedge
          @(negedge scl);
          sda_out = 1'b0;

          @(negedge scl);  // Wait for ACK bit to finish

          if (addr_rw[0] == 1'b1) begin : READ_MODE
            byte_ptr = 0;
            forever begin
              // Pick byte based on ptr
              case (byte_ptr)
                0: shift_reg = dummy_data[31:24];
                1: shift_reg = dummy_data[23:16];
                2: shift_reg = dummy_data[15:8];
                3: shift_reg = dummy_data[7:0];
                default: shift_reg = 8'hFF;
              endcase

              // 4. Send Data Bits (Drive on NEGedge)
              for (i = 7; i >= 0; i = i - 1) begin
                sda_out = shift_reg[i];
                @(negedge scl);
              end

              // 5. Release SDA and check for Master ACK
              sda_out = 1'b1;
              @(posedge scl);

              // If Master drives SDA high (NACK), stop reading
              if (sda == 1'b1) begin
                disable READ_MODE;
              end else begin
                byte_ptr = byte_ptr + 1;
                @(negedge scl);  // Wait for Master to finish ACK
              end
            end
          end
        end
      end
    end
  end
endmodule

module i2c_master_axil_tb (
    input wire clk,
    input wire rst
);

  // --- Signals ---
  reg [ 3:0] s_axil_awaddr = 0;
  reg        s_axil_awvalid = 0;
  reg [31:0] s_axil_wdata = 0;
  reg [ 3:0] s_axil_wstrb = 0;
  reg        s_axil_wvalid = 0;
  reg        s_axil_bready = 0;
  reg [ 3:0] s_axil_araddr = 0;
  reg        s_axil_arvalid = 0;
  reg        s_axil_rready = 0;

  wire s_axil_awready, s_axil_wready, s_axil_bvalid, s_axil_arready, s_axil_rvalid;
  wire [31:0] s_axil_rdata;

  wire i2c_scl_i, i2c_scl_o, i2c_scl_t;
  wire i2c_sda_i, i2c_sda_o, i2c_sda_t;

  // --- I2C Bus Simulation (Pull-ups) ---
  // tri1 signals stay high unless driven low
  wire scl_bus, sda_bus;
  assign (pull1, pull0) scl_bus = 1'b1;
  assign (pull1, pull0) sda_bus = 1'b1;

  // Connect Master to Bus
  assign scl_bus = i2c_scl_t ? 1'bz : i2c_scl_o;
  assign sda_bus = i2c_sda_t ? 1'bz : i2c_sda_o;
  assign i2c_scl_i = scl_bus;
  assign i2c_sda_i = sda_bus;

  // --- UUT ---
  i2c_master_axil #(
      .DEFAULT_PRESCALE(32)  // Slower clock for stable sim
  ) uut (
      .clk(clk),
      .rst(rst),
      .s_axil_awaddr(s_axil_awaddr),
      .s_axil_awvalid(s_axil_awvalid),
      .s_axil_awready(s_axil_awready),
      .s_axil_wdata(s_axil_wdata),
      .s_axil_wstrb(s_axil_wstrb),
      .s_axil_wvalid(s_axil_wvalid),
      .s_axil_wready(s_axil_wready),
      .s_axil_bvalid(s_axil_bvalid),
      .s_axil_bready(s_axil_bready),
      .s_axil_araddr(s_axil_araddr),
      .s_axil_arvalid(s_axil_arvalid),
      .s_axil_arready(s_axil_arready),
      .s_axil_rdata(s_axil_rdata),
      .s_axil_rvalid(s_axil_rvalid),
      .s_axil_rready(s_axil_rready),
      .i2c_scl_i(i2c_scl_i),
      .i2c_scl_o(i2c_scl_o),
      .i2c_scl_t(i2c_scl_t),
      .i2c_sda_i(i2c_sda_i),
      .i2c_sda_o(i2c_sda_o),
      .i2c_sda_t(i2c_sda_t),
      .s_axil_awprot(3'b0),
      .s_axil_arprot(3'b0),
      .s_axil_bresp(),
      .s_axil_rresp()
  );

  // --- Slave Instance ---
  i2c_slave_model #(
      .SLAVE_ADDR(7'h50)
  ) slave_inst (
      .scl(scl_bus),
      .sda(sda_bus)
  );

  // --- AXI Tasks ---
  task axil_write(input [3:0] addr, input [31:0] data);
    begin
      @(posedge clk);
      s_axil_awaddr  = addr;
      s_axil_awvalid = 1;
      s_axil_wdata   = data;
      s_axil_wvalid  = 1;
      s_axil_wstrb   = 4'hF;
      s_axil_bready  = 1;
      wait (s_axil_awready && s_axil_wready);
      @(posedge clk);
      s_axil_awvalid = 0;
      s_axil_wvalid  = 0;
      wait (s_axil_bvalid);
      @(posedge clk);
      s_axil_bready = 0;
    end
  endtask

  task axil_read(input [3:0] addr);
    begin
      @(posedge clk);
      s_axil_araddr  = addr;
      s_axil_arvalid = 1;
      s_axil_rready  = 1;
      wait (s_axil_arready && s_axil_rvalid);
      $display("[AXI Read] Addr 0x%h -> Data: 0x%h", addr, s_axil_rdata);
      @(posedge clk);
      s_axil_arvalid = 0;
      s_axil_rready  = 0;
    end
  endtask

  // --- Main Sequence ---
  initial begin
    $display("--- Starting I2C Simulation ---");

    // Command bits: Address[6:0], Start[8], Read[9], Stop[12]
    // Read 4 bytes from 0x50
    axil_write(4'h4, (7'h50) | (1 << 8) | (1 << 9));  // Byte 1 (Start + Read)
    axil_write(4'h4, (7'h50) | (1 << 9));  // Byte 2 (Read)
    axil_write(4'h4, (7'h50) | (1 << 9));  // Byte 3 (Read)
    axil_write(4'h4, (7'h50) | (1 << 9) | (1 << 12));  // Byte 4 (Read + Stop)

    // Wait for the I2C state machine to finish
    // With Prescale 32, one bit takes ~128 cycles. 40 bits total + overhead.
    repeat (10000) @(posedge clk);

    $display("--- Emptying Read FIFO ---");
    repeat (4) axil_read(4'h8);

    $display("--- Simulation Finished ---");
    $finish;
  end
endmodule
