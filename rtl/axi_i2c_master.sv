`default_nettype none

module axi_i2c_master #(
  parameter C_I2C_SLAVE_ADDR_WIDTH = 7, // Slave address size.
	localparam C_I2C_DATA_WIDTH = 32 // I2C data size, adhere with APB I2C's implementation.
) (
  // AXI-lite Bus Interface.
  // {{{
  input wire S_AXI_ACLK, // APB's clock.
  input wire S_AXI_ARESETN, // APB's reset.
  //
  input wire S_AXI_AWVALID, // Determine whether to set slave address to write address.
  output wire S_AXI_AWREADY, // APB's ready.
  input wire [C_I2C_SLAVE_ADDR_WIDTH-1:0] S_AXI_AWADDR, // Slave address.
  input wire [2:0] S_AXI_AWPROT, // Ignored.
  //
  input wire S_AXI_WVALID, // Determine whether to write the data.
  output wire S_AXI_WREADY, // APB's ready.
  input wire [C_I2C_DATA_WIDTH-1:0] S_AXI_WDATA, // Write data.
  input wire [C_I2C_DATA_WIDTH/8-1:0] S_AXI_WSTRB, // Determine strobed write data.
  //
  output wire S_AXI_BVALID, // Always valid when ready.
  input wire  S_AXI_BREADY, // Determine whether to send BRESP.
  output wire [1:0] S_AXI_BRESP, // APB's PSLVERR.
  //
  input wire S_AXI_ARVALID, // Determine whether to set slave address to read address.
  output wire S_AXI_ARREADY, // APB's ready.
  input wire [C_I2C_SLAVE_ADDR_WIDTH-1:0] S_AXI_ARADDR, // Slave address.
  input wire [2:0] S_AXI_ARPROT, // Ignored.
  //
  output wire S_AXI_RVALID, // Always valid when ready.
  input wire S_AXI_RREADY, // Determine wheather to send RRESP.
  output wire [C_I2C_DATA_WIDTH-1:0]  S_AXI_RDATA, // APB's read data.
  output wire [1:0] S_AXI_RRESP, // APB's PSLVERR.
  // }}}
  
  // I2C Interface.
  output wire S_INTERRUPT_O,
  input wire S_SCL_PAD_I,
  output wire S_SCL_PAD_O,
  output wire S_SCL_PADOEN_O,
  input wire S_SDA_PAD_I,
  output wire S_SDA_PAD_O,
  output wire S_SDA_PADOEN_O
);

  wire [C_I2C_SLAVE_ADDR_WIDTH-1:0] s_slave_addr; // Unified slave address between read and write address.
  always begin
    if (S_AXI_AWVALID & S_AXI_ARVALID) begin
      s_slave_addr = 0;
    end else if (S_AXI_AWVALID) begin
      s_slave_addr = S_AXI_AWADDR;
    end else if(S_AXI_ARVALID) begin
      s_slave_addr = S_AXI_ARADDR;
    end else begin
      s_slave_addr = 0;
    end
  end


  wire [C_I2C_DATA_WIDTH-1:0] s_strobed_write_data; // Strobed write data.
  always begin
    if (S_AXI_WVALID) begin
      for(i = 0; i < C_I2C_DATA_WIDTH; i = i + 1) begin
        if (S_AXI_WSTRB[i / 8]) begin
          s_strobed_write_data[i] = S_AXI_WDATA[i];
        end else begin
          s_strobed_write_data[i] = 0;
        end
      end
    end else begin
      s_strobed_write_data = 0;
    end
  end

  wire s_select; // Unified select from read and write valid.
  assign s_select = S_AXI_AWVALID | S_AXI_ARVALID;

  wire s_enable;
  assign s_enable = 1;

  wire s_slverr; // slaver error.
  always begin
    if(S_AXI_RRESP) begin
      if(s_slverr) begin
        S_AXI_RRESP = 2'b10;
      end else begin
        S_AXI_RRESP = 0;
      end
    end

    if(S_AXI_BREADY) begin
      if(s_slverr) begin
        S_AXI_BRESP = 2'b10;
      end else begin
        S_AXI_BRESP = 0;
      end
    end
  end

  assign S_AXI_BVALID = S_AXI_BREADY;
  assign S_AXI_RVALID = S_AXI_RREADY;

  wire s_ready;
  assign S_AXI_ARREADY = s_ready;
  assign S_AXI_AWREADY = s_ready;
  assign S_AXI_WREADY = s_ready;

  apb_i2c #(
    .APB_ADDR_WIDTH(7)
  ) i2c_master(
    .HCLK(S_AXI_ACLK),
    .HRESETn(S_AXI_ARESETN),

    .PADDR(s_slave_addr),
    .PWDATA(s_strobed_write_data),
    .PWRITE(S_AXI_WVALID),
    .PSEL(s_select),
    .PENABLE(s_enable),
    .PRDATA(S_AXI_RDATA),
    .PREADY(s_ready),
    .PSLVERR(s_slverr),

    .interrupt_o(S_INTERRUPT_O),
    .scl_pad_i(S_SCL_PAD_I),
    .scl_pad_o(S_SCL_PAD_O),
    .scl_padoen_o(S_SCL_PADOEN_O),
    .sda_pad_i(S_SDA_PAD_I),
    .sda_pad_o(S_SDA_PAD_O),
    .sda_padoen_o(S_SDA_PADOEN_O)
  );

endmodule
