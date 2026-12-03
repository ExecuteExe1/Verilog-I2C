
module central_device #(
    parameter integer CLK_HZ = 100_000_000, //clock frequency is 100MHz
    parameter integer I2C_HZ = 100_000  //clock freq is 100kHz
) (
    input  wire clock,
    input  wire reset,       //asynchronous active-low reset
    input  wire enable,
    input  wire [15:0] sense_in,    //four BCD nibbles; Fxxx represents negative
    input  wire [6:0]  slave_addr,
    inout  wire SDA,
    inout  wire SCL
);

    localparam [2:0]
        IDLE = 3'd0, //wait for enable and latch the input value
        SEND_BYTE = 3'd1, //set up the start the next byte transaction
        WAIT_BUSY = 3'd2, //wait until the masyer accepts the request
        WAIT_DONE = 3'd3,  //wait until the master finishes the transaction
        WAIT_ENABLE_LOW = 3'd4;  //Wait for enable to go low before accepting another request

    reg [2:0] state; //stores the state
    reg byte_index;  //0: REG0/low byte, 1: REG1/high byte

    reg [15:0] sense_latched; //save the temperature
    reg [6:0]  addr_latched; //save the slave address 
 //both save those when the central device accepts a request

    reg [7:0] reg_address_to_master; //signal that shows which slave register to write
    reg [7:0] tx_data_to_master;//shows the byte to write
    reg tx_enable_to_master; //basicallt a request pulse that starts a master transaction

   //wires to receive the master's status[basically our outputs from TASK 2]
    wire tx_ready_from_master; 
    wire tx_error_from_master;
   //master instance
    i2c_master #(
        .CLK_HZ(CLK_HZ),
        .I2C_HZ(I2C_HZ)
//setting up the master,connecting our central device clock,reset,saved address,register address,data request and status signals with the master's
    ) master ( 
        .clock(clock),
        .reset(reset),
        .slave_addr(addr_latched),
        .reg_address(reg_address_to_master),
        .tx_data(tx_data_to_master),
        .tx_enable(tx_enable_to_master),
        .tx_ready(tx_ready_from_master),
        .tx_error(tx_error_from_master),
        .SDA(SDA), //master and peripheral share the SAME SDA and SCL
        .SCL(SCL)
    );

//Sequential FSM block,updates on each rising edge of clock
    always @(posedge clock or negedge reset) begin
        if (!reset) begin //initialize basically,set everything to "factory" settings xD
            state <= IDLE;
            byte_index <= 1'b0;
            sense_latched <= 16'd0;
            addr_latched <= 7'd0;
            reg_address_to_master <= 8'd0;
            tx_data_to_master <= 8'd0;
            tx_enable_to_master <= 1'b0;
        end else begin
            // Default: make tx_enable a one-system-clock pulse.
            tx_enable_to_master <= 1'b0;
            case (state)
                IDLE: begin //waits for enable,when it eventually arrives the central device saves the temperature and slave address
                    if (enable) begin
                        sense_latched <= sense_in; //temp
                        addr_latched <= slave_addr; //slave address
                        byte_index <= 1'b0; //selects the low byte
                        state <= SEND_BYTE; //advances to SEND_BYTE
                    end
                end
                SEND_BYTE: begin
                    if (tx_ready_from_master) begin //waits until the I2C master is idle and ready
                        if (byte_index == 1'b0) begin //for the first transaction,select register 0 and the low byte
                            // REG0 displays the two rightmost digits.
                            reg_address_to_master <= 8'd0;
                            tx_data_to_master <= sense_latched[7:0];
                        end else begin //for the second transaction,select register 1 and the high byte.
                            // REG1 displays the two leftmost digits.
                            reg_address_to_master <= 8'd1;
                            tx_data_to_master <= sense_latched[15:8];
                        end
                        tx_enable_to_master <= 1'b1; //Assert the master's request and move to WAIT_BUSY
                        state <= WAIT_BUSY;
                    end
                end
                // Wait until the master accepts the request.
                WAIT_BUSY: begin
                    if (!tx_ready_from_master) //when tx_read_from_master is not equal to 1 then advance to state WAIT_DONE
                        state <= WAIT_DONE;
                end
                // Wait for the master to finish its transaction.
                WAIT_DONE: begin
                    if (tx_ready_from_master) begin //wait till the master returns to its idle-ready condition,we want to wait till the transaction is complete
                        if (tx_error_from_master) begin //if we get an tx_error output from master (task2) then the master reports a NACK,stop sending the temp
                            state <= WAIT_ENABLE_LOW;//stop sending the temperature and wait for enable to go low
                        end else if (byte_index == 1'b0) begin //else if the byte completed successfully
                            byte_index <= 1'b1; //switch to byte one
                            state <= SEND_BYTE; //Advance to SEND_BYTE to start the second transaction
                        end else begin
                            state <= WAIT_ENABLE_LOW; //if thesecond byte completed successfully,the full 16-bit temperature has been sent
                        end
                    end
                end
                // Prevent a held enable from starting another temperature write.
                WAIT_ENABLE_LOW: begin
                    if (!enable)
                        state <= IDLE;
                end
                default: begin //if state SOMEHOW has an invalid value,return to IDLE
                    state <= IDLE;
                end
            endcase
        end
    end

endmodule