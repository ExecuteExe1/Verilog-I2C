
module i2c_master #(
    parameter integer CLK_HZ = 100_000_000, //Freq of system clock
    parameter integer I2C_HZ = 100_000  //Target freq for the TCL
) (
    input  wire clock,
    input  wire reset,        // asynchronous active-low reset
    input  wire [6:0] slave_addr,  //7bit address of the i2c slave
    input  wire [7:0] reg_address,  //reg address that we write to
    input  wire [7:0] tx_data, //8bit value to write
    input  wire tx_enable, //enables write transaction

    output wire tx_ready,  //high when master ==idle
    output reg tx_error,  //is set if the slave does not ack a byte
 
    inout  wire SDA,  //both SDA&SCL are bidirectional I2C bus lines
    inout  wire SCL  //thus the inout type
);

    // Half an I2C clock period: 5 us for a 100 kHz SCL.
    localparam integer HALF_PERIOD = CLK_HZ / (2 * I2C_HZ);
//FSM STATES
    localparam [3:0]
        IDLE = 4'd0,
        START = 4'd1,
        BIT_LOW = 4'd2,
        BIT_HIGH = 4'd3,
        ACK_LOW = 4'd4,       
        ACK_HIGH = 4'd5,
        STOP_LOW = 4'd6,     
        STOP_HIGH = 4'd7,
        WAIT_ENABLE_LOW = 4'd8;

  //Internal registers
    reg [3:0] state; 
    reg [31:0] half_count;

    reg [7:0] shift_reg; //holds the byte being sent
    reg [7:0] reg_latched; //save the requested register addr
    reg [7:0] data_latched;//save the requested data
    reg [2:0] bit_index; //selects a bit in shift_ref being transmitted
    reg [1:0] byte_index;//tracks which of the 3 bytes in being sent
     //0=slave address plus write bit,1=register address,2=data
    reg sda_drive_low;//both control whether the master pulls SDA or SCL
    reg scl_drive_low;

    wire half_tick; //high when counter reaches the end of the current half-period
    assign half_tick = (half_count == HALF_PERIOD - 1);

    //the master is ready while idle.
    assign tx_ready = (state == IDLE);

    //open-drain outputs=drive 0, or release the line.
    //external pull-ups must be provided on SDA and SCL.
    assign SDA = sda_drive_low ? 1'b0 : 1'bz;
    assign SCL = scl_drive_low ? 1'b0 : 1'bz;

     //generate a timing tick every half SCL period.
    always @(posedge clock or negedge reset) begin
        if (!reset) begin //when reset==0 counter cleared
            half_count <= 32'd0;
        end else if ((state == IDLE) ||(state == WAIT_ENABLE_LOW) || half_tick) begin
            half_count <= 32'd0; //counter stays 0 while the master =idle or waiting for tx_enable to go low,gets also cleared whenever a half-period completes
         end else begin
            half_count <= half_count + 1'b1;//counter increments by one every system-clock cycle
        end
    end

    //control whether the master pulls SDA or SCL low.
    always @(*) begin
        sda_drive_low = 1'b0;
        scl_drive_low = 1'b0;

        case (state)
            //START: SDA falls while SCL is released high.
            START: begin
                sda_drive_low = 1'b1;
            end
            //send the current byte, most-significant bit first.
            BIT_LOW, BIT_HIGH: begin
                sda_drive_low = (shift_reg[bit_index] == 1'b0);
                scl_drive_low = (state == BIT_LOW);
            end
            //release SDA so the slave can send its ACK/NACK.
            ACK_LOW, ACK_HIGH: begin
                scl_drive_low = (state == ACK_LOW);
            end
            //begin STOP: hold both lines low.
            STOP_LOW: begin
                sda_drive_low = 1'b1;
                scl_drive_low = 1'b1;
            end
            //raise SCL while SDA remains low.
            STOP_HIGH: begin
                sda_drive_low = 1'b1;
            end
            //other states release both lines.
            default: begin
            end
        endcase
    end

    //FSM and transaction data.
    always @(posedge clock or negedge reset) begin
        if (!reset) begin  //when reset=0 initialize everything
            state <= IDLE;
            shift_reg <= 8'h00;
            reg_latched <= 8'h00;
            data_latched <= 8'h00;
            bit_index <= 3'd7;
            byte_index <= 2'd0;
            tx_error <= 1'b0;
        end else begin
            case (state)
                IDLE: begin //in IDLE the master waits for a req.When tx_enable is high it starts the transaction
                    if (tx_enable) begin
                        //send the 7-bit slave address followed by R/W=0.
                        shift_reg <= {slave_addr, 1'b0};
                        reg_latched <= reg_address;
                        data_latched <= tx_data;
                        bit_index <= 3'd7;
                        byte_index <= 2'd0;
                        tx_error <= 1'b0;
                        state <= START;
                    end
                end
                START: begin //it waits one half-period and then moves to BIT_LOW
                    if (half_tick)
                        state <= BIT_LOW;
                end
                //SCL low while the current data bit is set up.
                BIT_LOW: begin //sending each byte
                    if (half_tick)
                        state <= BIT_HIGH;
                end
                //SCL high while the slave samples the current data bit.
                BIT_HIGH: begin
                    if (half_tick) begin
                        if (bit_index == 3'd0) begin
                            state <= ACK_LOW;
                        end else begin
                            bit_index <= bit_index - 1'b1;
                            state <= BIT_LOW;
                        end
                    end
                end

                //SCL low before the slave's ACK/NACK response.,basically holds SCL low and releases SDA
                ACK_LOW: begin
                    if (half_tick)
                        state <= ACK_HIGH;
                end

                //sample the slave response while SCL is high.It releases both lines and checks the value of SDA 
                ACK_HIGH: begin
                    if (half_tick) begin
                        if (SDA == 1'b0) begin //A low SDA means the slave ack the byte
                            //ACK received. Load the next byte, if any.
                            case (byte_index) 
                                2'd0: begin //if byte_index=0 the address was ack
                                    shift_reg <= reg_latched;//loads the register address and begins sending it
                                    byte_index <= 2'd1;
                                    bit_index <= 3'd7;
                                    state <= BIT_LOW;
                                end 
                                2'd1: begin//the register address was acknowledged
                                    shift_reg <= data_latched; //master loads the data_latched
                                    byte_index <= 2'd2; //sets byte_index to 2 and 
                                    bit_index <= 3'd7; //begins sending data
                                    state <= BIT_LOW;
                                end
                                default: begin
                                    //the data byte was acknowledged.
                                    state <= STOP_LOW; 
                                end
                            endcase
                        end else begin
                            //NACK received.
                            tx_error <= 1'b1;
                            state <= STOP_LOW;
                        end
                    end
                end
                //STOP condition: SDA rises while SCL is high.STOP_LOW pulls both lines low
                STOP_LOW: begin
                    if (half_tick)
                        state <= STOP_HIGH;
                end
                STOP_HIGH: begin//it completes the FSM and enters WAIT_ENABLE_LOW which releases both lines
                    if (half_tick)
                        state <= WAIT_ENABLE_LOW;
                end
                // Do not start again until tx_enable has been lowered.
                WAIT_ENABLE_LOW: begin
                    if (!tx_enable)
                        state <= IDLE;
                end
                default: begin
                    state <= IDLE;
                end
            endcase
        end
    end
endmodule
