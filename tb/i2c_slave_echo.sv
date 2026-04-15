// BUG: It got issue on sending ack on the third byte for some reason.

module i2c_slave_echo #(
    parameter logic [6:0] SLAVE_ADDR = 7'h50
) (
    input wire scl,
    inout wire sda
);
  logic sda_driver;
  logic [7:0] bits;
  logic [3:0] remaining_bit_count;
  logic [7:0] initializer_frame;
  logic [3:0] remaining_initializer_frame_bit_count;

  assign sda = sda_driver ? 1'bz : 1'b0;

  initial begin
    forever begin
      sda_driver = 1'b1;

      // Wait for START Condition (SDA falling while SCL is high)
      @(negedge sda);
      if (scl) begin
        // Shift in Address + R/W bit (Sample on POSedge)
        for (
            remaining_initializer_frame_bit_count = 8;
            remaining_initializer_frame_bit_count > 0;
            remaining_initializer_frame_bit_count = remaining_initializer_frame_bit_count - 1
        ) begin
          @(posedge scl);
          initializer_frame[remaining_initializer_frame_bit_count-1] = sda;
        end

        // Check Address
        if (initializer_frame[7:1] == SLAVE_ADDR) begin
          $display("[i2c_slave_echo] Slave selected: 0b%b", initializer_frame[7:1]);
          // Drive ACK on NEGedge so Master sees it on POSedge
          @(negedge scl);
          sda_driver = 1'b0;
          @(negedge scl);  // Wait for ACK bit to finish
          sda_driver = 1'b1;

          if (initializer_frame[0] == 1'b1) begin
            $display("[i2c_slave_echo] Read mode");
            forever begin
              // Send Data Bits (Drive on NEGedge)
              for (
                  remaining_bit_count = 8;
                  remaining_bit_count > 0;
                  remaining_bit_count = remaining_bit_count - 1
              ) begin
                sda_driver = bits[remaining_bit_count-1];
                @(negedge scl);
              end

              // Release SDA and check for Master ACK
              sda_driver = 1'b1;
              @(posedge scl);

              // If Master drives SDA high (NACK), stop reading
              if (sda == 1'b1) begin
                $display("[i2c_slave_echo] NACK received, stopped.");
                break;
              end

              // Check for stop bit.
              @(posedge scl);
              if (sda == 1'b0) begin
                @(negedge scl);
                if (sda == 1'b1) begin
                  $display("[i2c_slave_echo] Stop condition received, stopped.");
                  // If Master drives SDA high during positive clock. Stop
                  // encountered.
                  break;
                end
              end

            end
          end else begin
            $display("[i2c_slave_echo] Write mode");
            forever begin
              // Recieve Data Bits (Read on posedge)
              for (
                  remaining_bit_count = 8;
                  remaining_bit_count > 0;
                  remaining_bit_count = remaining_bit_count - 1
              ) begin
                @(posedge scl);
                bits[remaining_bit_count-1] = sda;
              end

              // Drive SDA to transmit ACK.
              @(negedge scl);
              sda_driver = 1'b0;
              @(negedge scl);
              sda_driver = 1'b1;

              // Check for stop bit.
              @(posedge scl);
              if (sda == 1'b0) begin
                @(negedge scl);
                if (sda == 1'b1) begin
                  $display("[i2c_slave_echo] Stop condition received, stopped. (data: 0x%h)", bits);
                  // If Master drives SDA high during positive clock. Stop
                  // encountered.
                  break;
                end
              end

            end
          end
        end
      end
    end
  end
endmodule

