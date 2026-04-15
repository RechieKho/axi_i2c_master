import axi_i2c_pkg::*;

// TODO: Implement for strobe.
module axi_i2c_master (
    // AXI-Lite.
    input  wire        aclk,
    input  wire        aresetn,
    input  wire [ 7:0] awaddr,
    input  wire [ 2:0] awprot,
    input  wire        awvalid,
    output wire        awready,
    input  wire [31:0] wdata,
    input  wire [ 3:0] wstrb,
    input  wire        wvalid,
    output wire        wready,
    output wire [ 1:0] bresp,
    output wire        bvalid,
    input  wire        bready,
    input  wire [ 7:0] araddr,
    input  wire [ 2:0] arprot,
    input  wire        arvalid,
    output wire        arready,
    output wire [31:0] rdata,
    output wire [ 1:0] rresp,
    output wire        rvalid,
    input  wire        rready,


    // I2C.
    input  wire clk,
    output wire scl,
    inout  wire sda
);

  logic [6:0] slave_address, slave_address_next;
  logic operation, operation_next;
  logic is_operation_enabled, is_operation_enabled_next;
  logic [7:0] write_data, write_data_next;

  logic [3:0] operating_byte_count, operating_byte_count_next;
  logic [31:0] read_bytes, read_bytes_next;
  logic [3:0] remaining_read_byte_count, remaining_read_byte_count_next;
  logic [31:0] write_bytes, write_bytes_next;
  logic [3:0] remaining_write_byte_count, remaining_write_byte_count_next;
  logic transmit_enable, transmit_enable_next;
  logic transmit_completed, transmit_completed_next;
  logic receive_enable, receive_enable_next;
  logic receive_completed, receive_completed_next;

  logic awready_driver, awready_driver_next;
  logic wready_driver, wready_driver_next;
  logic [1:0] bresp_driver, bresp_driver_next;
  logic bvalid_driver, bvalid_driver_next;
  logic arready_driver, arready_driver_next;
  logic [31:0] rdata_driver, rdata_driver_next;
  logic [1:0] rresp_driver, rresp_driver_next;
  logic rvalid_driver, rvalid_driver_next;

  wire rst;

  wire [7:0] read_data;
  wire is_initializer_frame;
  wire frame_completion_status;

  i2c_master master (.*);

  assign rst = ~aresetn;

  assign awready = awready_driver;
  assign wready = wready_driver;
  assign bresp = bvalid ? bresp_driver : 2'b0;
  assign bvalid = bvalid_driver;
  assign arready = arready_driver;
  assign rdata = rvalid ? rdata_driver : 32'b0;
  assign rresp = rvalid ? rresp_driver : 2'b0;
  assign rvalid = rvalid_driver;

  always_ff @(posedge aclk) begin
    if (rst) reset_module_ff();
    else begin
      poll_ff();
    end
  end

  always_comb begin
    slave_address_next = slave_address;
    operation_next = operation;
    is_operation_enabled_next = is_operation_enabled;
    write_data_next = write_data;

    operating_byte_count_next = operating_byte_count;
    read_bytes_next = read_bytes;
    remaining_read_byte_count_next = remaining_read_byte_count;
    write_bytes_next = write_bytes;
    remaining_write_byte_count_next = remaining_write_byte_count;
    transmit_enable_next = transmit_enable;
    transmit_completed_next = transmit_completed;
    receive_enable_next = receive_enable;
    receive_completed_next = receive_completed;

    awready_driver_next = awready_driver;
    wready_driver_next = wready_driver;
    bresp_driver_next = bresp_driver;
    bvalid_driver_next = bvalid_driver;
    arready_driver_next = arready_driver;
    rdata_driver_next = rdata_driver;
    rresp_driver_next = rresp_driver;
    rvalid_driver_next = rvalid_driver;

    if (!rst) poll_comb();
  end

  task automatic poll_ff();
    slave_address <= slave_address_next;
    operation <= operation_next;
    is_operation_enabled <= is_operation_enabled_next;
    write_data <= write_data_next;

    operating_byte_count <= operating_byte_count_next;
    read_bytes <= read_bytes_next;
    remaining_read_byte_count <= remaining_read_byte_count_next;
    write_bytes <= write_bytes_next;
    remaining_write_byte_count <= remaining_write_byte_count_next;
    transmit_enable <= transmit_enable_next;
    transmit_completed <= transmit_completed_next;
    receive_enable <= receive_enable_next;
    receive_completed <= receive_completed_next;

    awready_driver <= awready_driver_next;
    wready_driver <= wready_driver_next;
    bresp_driver <= bresp_driver_next;
    bvalid_driver <= bvalid_driver_next;
    arready_driver <= arready_driver_next;
    rdata_driver <= rdata_driver_next;
    rresp_driver <= rresp_driver_next;
    rvalid_driver <= rvalid_driver_next;
  endtask

  task automatic poll_comb();
    poll_read_comb();
    poll_write_comb();
    poll_i2c_master_comb();
  endtask

  task automatic poll_read_comb();
    // Read.
    if (rready && arvalid) begin
      rvalid_driver_next = 1'b0;
      unique case (araddr)
        I2C_NBY: begin
          rdata_driver_next = 32'b0;
          rdata_driver_next[3:0] = operating_byte_count;
          rvalid_driver_next = 1'b1;
        end
        I2C_ADR: begin
          rdata_driver_next = 32'b0;
          rdata_driver_next[6:0] = slave_address;
          rvalid_driver_next = 1'b1;
        end
        I2C_RDR: begin
          if (receive_completed) begin
            rdata_driver_next  = read_bytes;
            rvalid_driver_next = 1'b1;
          end
        end
        I2C_TDR: begin
          rdata_driver_next  = write_bytes;
          rvalid_driver_next = 1'b1;
        end
        I2C_CFG: begin
          rdata_driver_next = 32'b0;
          rdata_driver_next[0] = transmit_enable;
          rdata_driver_next[1] = transmit_completed;
          rdata_driver_next[2] = receive_enable;
          rdata_driver_next[2] = receive_completed;
          rvalid_driver_next = 1'b1;
        end
        default: begin
          // Do nothing.
        end
      endcase
    end
  endtask

  task automatic poll_write_comb();
    // Write.
    if (wvalid && awvalid) begin
      unique case (awaddr)
        I2C_NBY: begin
          if (wdata >= 4) operating_byte_count_next = 4'd4;
          else if (wdata <= 1) operating_byte_count_next = 4'd1;
          else operating_byte_count_next = wdata[3:0];
        end
        I2C_ADR: begin
          slave_address_next = wdata[6:0];
        end
        I2C_TDR: begin
          write_bytes_next = wdata;
        end
        I2C_CFG: begin
          transmit_enable_next = wdata[0];
          transmit_completed_next = wdata[1];
          receive_enable_next = wdata[2];
          receive_completed_next = wdata[3];

          if (transmit_enable_next && !transmit_completed_next && remaining_write_byte_count == 0)
          begin
            setup_write_comb();
          end
          if (receive_enable_next && !receive_completed_next && remaining_read_byte_count == 0)
          begin
            setup_read_comb();
          end
        end
        default: begin
          // Do nothing.
        end
      endcase
    end
  endtask

  task automatic setup_write_comb();
    remaining_write_byte_count_next = operating_byte_count;
    write_data_next = write_bytes[(operating_byte_count*8)-1-:8];
    operation_next = 1'b0;
    is_operation_enabled_next = 1'b1;
  endtask

  task automatic setup_read_comb();
    remaining_read_byte_count_next = operating_byte_count;
    operation_next = 1'b1;
    is_operation_enabled_next = 1'b1;
  endtask

  task automatic poll_i2c_master_comb();
    if (remaining_write_byte_count > 0) begin
      if (!is_initializer_frame && frame_completion_status) begin
        write_data_next = write_bytes[(remaining_write_byte_count*8)-1-:8];
        remaining_write_byte_count_next = remaining_write_byte_count - 1;
        if (remaining_write_byte_count_next == 4'd0) begin
          is_operation_enabled_next = 1'b0;
          transmit_completed_next   = 1'b1;
        end
      end
    end else if (remaining_read_byte_count > 0) begin
      if (!is_initializer_frame && frame_completion_status) begin
        read_bytes_next[((remaining_read_byte_count+1)*8)-1-:8] = read_data;
        remaining_read_byte_count_next = remaining_read_byte_count - 1;
        if (remaining_read_byte_count_next == 4'd0) begin
          is_operation_enabled_next = 1'b0;
        end
      end
    end else if (is_operation_enabled && frame_completion_status) begin
      if (operation == 1'b0) begin
        // Clean up write.
      end else begin
        // Clean up read.
        read_bytes_next[7-:8]  = read_data;
        receive_completed_next = 1'b1;
      end
    end
  endtask

  task automatic reset_module_ff();
    slave_address <= 7'b0;
    operation <= 1'b0;
    is_operation_enabled <= 1'b0;
    write_data <= 8'b0;

    operating_byte_count <= 4'b0;
    read_bytes <= 32'b0;
    remaining_read_byte_count <= 4'b0;
    write_bytes <= 32'b0;
    remaining_write_byte_count <= 4'b0;
    transmit_enable <= 1'b0;
    transmit_completed <= 1'b0;
    receive_enable <= 1'b0;
    receive_completed <= 1'b0;

    awready_driver <= 1'b1;
    wready_driver <= 1'b1;
    bresp_driver <= 2'b0;
    bvalid_driver <= 1'b1;
    arready_driver <= 1'b1;
    rdata_driver <= 32'b0;
    rresp_driver <= 2'b0;
    rvalid_driver <= 1'b0;
  endtask

endmodule
