`timescale 1ns / 1ps

module i2c_master (
    input wire clock,
    input wire reset,  // Reset on high.

    input wire [6:0] slave_address,
    input wire operation,  // 0 - write, 1 - read, Z - none.
    input wire is_operation_enabled,
    input wire [7:0] write_data,
    output wire [7:0] read_data,
    output logic operation_tick,

    // I2C Interface.
    output wire scl,
    inout  wire sda
);

  typedef enum {
    STATE_IDLE,
    STATE_BEGIN,
    STATE_WRITE_OPERATION,
    STATE_READ_OPERATION,
    STATE_RECEIVE_ACK,
    STATE_TRANSMIT_ACK,
    STATE_STOP
  } state_e;

  // The phase of the cycle, there are 4 stages:
  //  - negative begin (0),
  //  - negative middle (1),
  //  - positive begin (2),
  //  - positive middle (3).
  logic [1:0] phase;
  logic scl_driver;  // Generated from clock, which have the speed that is half of the clock.

  state_e state, state_next;
  logic [7:0] sleep_cycle_count, sleep_cycle_count_next;
  logic executing_operation, executing_operation_next;  // 0 - write, 1 - read.
  logic sda_driver, sda_driver_next;
  logic [7:0] operating_byte, operating_byte_next;
  logic [3:0] remaining_operating_byte_count, remaining_operating_byte_count_next;
  logic [7:0] read_data_driver, read_data_driver_next;

  logic operation_tick_next;

  assign sda = sda_driver ? 1'bz : 1'b0;
  assign scl = scl_driver ? 1'bz : 1'b0;
  assign read_data = read_data_driver;

  always_ff @(negedge clock) begin
    scl_driver <= ~scl_driver;
  end

  always_ff @(posedge clock or negedge clock or posedge reset) begin
    if (reset) reset_module_ff();
    else begin
      if (sleep_cycle_count == 0) poll_ff();
      else sleep_cycle_count <= sleep_cycle_count - 1;
    end
  end

  always_comb begin
    state_next = state;
    sleep_cycle_count_next = sleep_cycle_count;
    executing_operation_next = executing_operation;
    sda_driver_next = sda_driver;
    operating_byte_next = operating_byte;
    remaining_operating_byte_count_next = remaining_operating_byte_count;
    operation_tick_next = operation_tick;
    read_data_driver_next = read_data_driver;

    if (!reset) poll_comb();
  end

  task automatic poll_ff();
    state <= state_next;
    sleep_cycle_count <= sleep_cycle_count_next;
    executing_operation <= executing_operation_next;
    sda_driver <= sda_driver_next;
    operating_byte <= operating_byte_next;
    remaining_operating_byte_count <= remaining_operating_byte_count_next;
    operation_tick <= operation_tick_next;
    read_data_driver <= read_data_driver_next;

    phase <= {scl_driver, clock};
  endtask

  task automatic poll_comb();
    unique case (state)
      STATE_IDLE: on_idle_poll_comb();
      STATE_BEGIN: on_begin_poll_comb();
      STATE_WRITE_OPERATION: on_write_operation_poll_comb();
      STATE_READ_OPERATION: on_read_operation_poll_comb();
      STATE_RECEIVE_ACK: on_receive_ack_poll_comb();
      STATE_TRANSMIT_ACK: on_transmit_ack_poll_comb();
      STATE_STOP: on_stop_poll_comb();
      default: ;
    endcase
  endtask

  task automatic on_idle_initialize_comb();
    reset_module_comb();
  endtask

  task automatic on_idle_poll_comb();
    if (phase == 2'd1 && is_operation_enabled) begin
      executing_operation_next = operation;
      to_comb(STATE_BEGIN);
    end
  endtask

  task automatic on_begin_initialize_comb();
    sda_driver_next = 1'b1;
  endtask

  task automatic on_begin_poll_comb();
    if (phase == 2'd0) begin
      sda_driver_next = 1'b0;
      operating_byte_next = {slave_address, executing_operation};
      remaining_operating_byte_count_next = 4'd8;
      to_comb(STATE_WRITE_OPERATION);
    end
  endtask

  task automatic on_write_operation_initialize_comb();
  endtask

  task automatic on_write_operation_poll_comb();
    if (phase == 2'd2) begin
      if (remaining_operating_byte_count == 0) begin
        to_comb(STATE_RECEIVE_ACK);
      end else begin
        remaining_operating_byte_count_next = remaining_operating_byte_count - 1;
        sda_driver_next = operating_byte[remaining_operating_byte_count-1];
      end
    end
  endtask

  task automatic on_read_operation_initialize_comb();
    sda_driver_next = 1'b1;
  endtask

  task automatic on_read_operation_poll_comb();
    if (phase == 2'd3) begin
      if (remaining_operating_byte_count != 0) begin
        remaining_operating_byte_count_next = remaining_operating_byte_count - 1;
        operating_byte_next[remaining_operating_byte_count-1] = sda;
      end
    end else if (phase == 2'd1) begin
      if (remaining_operating_byte_count == 0) begin
        read_data_driver_next = operating_byte;
        to_comb(STATE_TRANSMIT_ACK);
      end
    end
  endtask

  task automatic on_receive_ack_initialize_comb();
    sda_driver_next = 1'b1;
    operation_tick_next = ~operation_tick;
  endtask

  task automatic on_receive_ack_poll_comb();
    if (phase == 2'd3) begin
      if (sda || executing_operation != operation || !is_operation_enabled) begin
        to_comb(STATE_STOP);
      end else begin
        if (executing_operation == 1'b0) begin
          // Start next write operation.
          operating_byte_next = write_data;
          remaining_operating_byte_count_next = 4'd8;
          to_comb(STATE_WRITE_OPERATION);
        end else begin
          // Start next read operation.
          remaining_operating_byte_count_next = 4'd8;
          to_comb(STATE_READ_OPERATION);
        end
      end
    end
  endtask

  task automatic on_transmit_ack_initialize_comb();
    sda_driver_next = 1'b0;
    operation_tick_next = ~operation_tick;
  endtask

  task automatic on_transmit_ack_poll_comb();
    if (phase == 2'd2) begin
      if (executing_operation != operation || !is_operation_enabled) begin
        to_comb(STATE_STOP);
      end else begin
        remaining_operating_byte_count_next = 4'd8;
        to_comb(STATE_READ_OPERATION);
      end
    end
  endtask

  task automatic on_stop_initialize_comb();
    sda_driver_next = 1'b0;
  endtask

  task automatic on_stop_poll_comb();
    if (phase == 2'd0) begin
      sda_driver_next = 1'b1;
      operation_tick_next = ~operation_tick;
      to_comb(STATE_IDLE);
    end
  endtask

  task automatic to_comb(state_e new_state);
    state_next = new_state;
    unique case (new_state)
      STATE_IDLE: on_idle_initialize_comb();
      STATE_BEGIN: on_begin_initialize_comb();
      STATE_WRITE_OPERATION: on_write_operation_initialize_comb();
      STATE_READ_OPERATION: on_read_operation_initialize_comb();
      STATE_RECEIVE_ACK: on_receive_ack_initialize_comb();
      STATE_TRANSMIT_ACK: on_transmit_ack_initialize_comb();
      STATE_STOP: on_stop_initialize_comb();
      default: ;
    endcase
  endtask

  task automatic reset_module_ff();
    state <= STATE_IDLE;
    sleep_cycle_count <= 8'b0;
    executing_operation <= 1'b0;
    sda_driver <= 1'b1;
    operating_byte <= 8'b0;
    remaining_operating_byte_count <= 4'b0;
  endtask

  task automatic reset_module_comb();
    state_next = STATE_IDLE;
    sleep_cycle_count_next = 8'b0;
    executing_operation_next = 1'b0;
    sda_driver_next = 1'b1;
    operating_byte_next = 8'b0;
    remaining_operating_byte_count_next = 4'b0;
  endtask

endmodule
