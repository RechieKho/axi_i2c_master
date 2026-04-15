package axi_i2c_pkg;
  typedef enum logic [7:0] {
    /** I2C_NBY (R/W)
    * Number of bytes register. It refers to the number of bytes
    * to be written to or read from the slave device by the I2C
    * master peripheral. It can take a value between 1-4. If a
    * value other than 1,2,3,4 is entered, it will be rounded to the
    * nearest number. For example, if you write 0, it gets the
    * value 1, if you write 25, it gets the value 4.
    */
    I2C_NBY = 8'h00,

    /** I2C_ADR (R/W)
    * Slave address register. 7-bit mode is supported.
    * I2C_ADR[6:0] bits define the slave address. Other bits are
    * ineffective.
    */
    I2C_ADR = 8'h04,

    /** I2C_RDR (R)
    * Read data register. It contains the data to be read from the
    * slave device by the I2C master. It can save 1 to 4 bytes
    * according to the I2C_NBY register value. When the
    * I2C_CFG[2] bit is '1', it starts the receive process. When
    * the receive operation is completed, it sets the I2C_CFG[3]
    * bit to '1'. The first arriving data is written into low significant
    * bytes. For example, if I2C_NBY is 2, the first read byte is
    * written to I2C_RDR[7:0] bits, and the second read byte is
    * written to I2C_RDR[15:8] bits.
    */
    I2C_RDR = 8'h08,

    /** I2C_TDR (R/W)
    * Transmit data register. It contains the data to be written to
    * the slave device by the I2C master. It can transmit
    * between 1 and 4 bytes according to the I2C_NBY register
    * value. When the I2C_CFG[0] bit is '1', it performs the
    * transfer. At the end of the transfer, it sets the I2C_CFG[1]
    * bit to '1'. Transmission occurs starting from the low
    * significant byte. For example, if I2C_NBY is 2, the data in
    * I2C_TDR[7:0], then I2C_TDR[15:8] bits are transmitted.
    */
    I2C_TDR = 8'h0c,

    /** I2C_CFG (R/W)
    * Configuration register. Since transmit and receive transfer
    * cannot be done at the same time in the I2C master,
    * hardware precautions must be taken if receive and
    * transmit are enabled at the same time while designing the
    * peripheral. For example, if I2C_CFG[0] and I2C_CFG[2]
    * are '1' at the same time, transmit is made or other
    * measures can be taken. Its features are as follows:
    * - I2C_CFG[0]: Transmit enable bit. As long as it is '1', it
    * sends the data in the I2C_TDR register in the amount of
    * I2C_NBY bytes.
    * - I2C_CFG[1]: Transmit completed bit. When data
    * transmission is completed, it is set to '1' by HW. It must be
    * set to '0' by SW.
    * - I2C_CFG[2]: Receive enable bit. As long as it is '1', it
    * starts the transfer to read the number of bytes in the
    * I2C_NBY register from the slave device.
    * - I2C_CFG[3]: Receive completed bit. When reading data
    * from the slave device is completed, it is set to '1' by HW. It
    * must be set to '0' by SW.
    */
    I2C_CFG = 8'h10
  } axi_i2c_address_e;
endpackage
