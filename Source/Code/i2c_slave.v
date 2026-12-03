
module i2c_slave (
    input  wire clock,       //system clock, faster than I2C SCL
    input  wire reset,       //active-low reset
    input  wire SCL,
    inout  wire SDA,
    input  wire [3:0] addr,        //four LSBs of this slave's address
 //these outputs expose the 2 stored bytes as 4,4bit nibbles
    output wire [3:0] char0,
    output wire [3:0] char1,
    output wire [3:0] char2,
    output wire [3:0] char3
);

    //the slave may pull SDA low or release it, but must not drive it high.
    reg  sda_drive_low;
    wire sda_in;
//The slave drives SDA low when requested otherwise it releases the line using impedance
    assign SDA = sda_drive_low ? 1'b0 : 1'bz;
    assign sda_in = SDA; //A pull-up on the bus makes a released line read as high, sda_in lets the slave sample the bus

    reg [7:0] reg0;//internal registers and displayed nibbles
    reg [7:0] reg1;

    //required nibble mapping:
    //char0/char1 show reg0 low/high nibbles;
    //char2/char3 show reg1 low/high nibbles.
    //8-bit registers in which the received data is stored
    assign char0 = reg0[3:0]; //low nibble
    assign char1 = reg0[7:4]; //high nibble
    assign char2 = reg1[3:0]; //low nibble
    assign char3 = reg1[7:4]; //high nibble

    //synchronize SCL and SDA to the slave's system clock.Keep earlier samples for detecting changes.
    reg scl_meta, scl_sync, scl_prev;
    reg sda_meta, sda_sync, sda_prev;

    always @(posedge clock or negedge reset) begin//asynch reset
        if (!reset) begin //when reset=0 set all to 1,representing an idle-high I2C bus
            scl_meta <= 1'b1;
            scl_sync <= 1'b1;
            scl_prev <= 1'b1;
            sda_meta <= 1'b1;
            sda_sync <= 1'b1;
            sda_prev <= 1'b1;
        end else begin //passes through 2 synchronizer stages and scl_prev saves its previous synch value
            scl_meta <= SCL;
            scl_sync <= scl_meta;
            scl_prev <= scl_sync;
            sda_meta <= sda_in; //same process as above for the SDA
            sda_sync <= sda_meta;
            sda_prev <= sda_sync;
        end
    end

    wire scl_rise =  scl_sync && !scl_prev;
    wire scl_fall = !scl_sync &&  scl_prev;

    //I2C START: SDA falls while SCL is high.
    //I2C STOP: SDA rises while SCL is high.
    wire start_condition = scl_sync &&  sda_prev && !sda_sync;
    wire stop_condition  = scl_sync && !sda_prev &&  sda_sync;

//states for the FSM
    localparam [2:0]
        WAIT_START = 3'd0, //wait for an i2c start
        RX_ADDRESS = 3'd1, //receive the address byte
        ACK_ADDRESS = 3'd2, //ack or nack the address
        RX_REGISTER = 3'd3, //receive the register address
        ACK_REGISTER = 3'd4, //ac or nack the register address
        RX_DATA = 3'd5, //receive the data byte and store it
        ACK_DATA = 3'd6; //acknoledge the receive data

    reg [2:0] state; //holds the current FSM state
    reg [2:0] bit_count; //counts the received bits,from 0 to 7
    reg [7:0] shift_reg; //accumulates the byte being received
    reg [7:0] register_address; //saves the received register address
    reg       selected_reg; //identifies the destination 0 selects reg0 1 reg1

    reg ack_value; //value is 1 when slave should send ACK and 0 when it should send a NACK
    reg [1:0] ack_phase; //tracks the 3 parts of the ACK clock seq

    wire [7:0] received_byte = {shift_reg[6:0], sda_sync};//this forms the next received byte by shifting the existing bits left and adding the current SDA value as the new least-significant bit
    //On the 8th bit this expressions includes the final SDA bit as well

  //MAIN FSM reset,start and stop handling
    always @(posedge clock or negedge reset) begin 
        if (!reset) begin //when reset=0 s
            state <= WAIT_START; //next state sets to wait but set all rest to 0
            bit_count <= 3'd0;
            shift_reg <= 8'd0;
            register_address <= 8'd0;
            selected_reg <= 1'b0;
            ack_value <= 1'b0;
            ack_phase <= 2'd0;
            sda_drive_low <= 1'b0;
            reg0 <= 8'd0;
            reg1 <= 8'd0;
        end else if (start_condition) begin //when start is detected this branch takes priority over the state-specific logic.
            //a START begins a new transaction.
            state <= RX_ADDRESS; 
            bit_count <= 3'd0;
            shift_reg <= 8'd0;
            ack_phase <= 2'd0;
            sda_drive_low <= 1'b0;
        end else if (stop_condition) begin //when stop is detected the slave returns to wait_start
            // STOP ends the transaction. Stored register values are retained.
            state <= WAIT_START;
            bit_count <= 3'd0;
            ack_phase <= 2'd0;
            sda_drive_low <= 1'b0;
        end else begin
            case (state) //while waiting,it releases SDA
                WAIT_START: begin
                    sda_drive_low <= 1'b0;
                end
                RX_ADDRESS: begin //receives 1 bit on each rising of SCL and shifts that bit into shift_reg
                    if (scl_rise) begin
                        shift_reg <= received_byte;
                         if (bit_count == 3'd7) begin //when 8th bit arrives the byte is complete and the counter resets
                            bit_count <= 3'd0;
                            //address byte = fixed 010, addr[3:0], write bit 0.
                            ack_value <= received_byte == ({3'b010, addr, 1'b0});//The received add byte is compared with the expected byte.A match means the slave should ACK
                            state <= ACK_ADDRESS;//The FSM moves to the address ACK state and resets its ACK-phase counter
                            ack_phase <= 2'd0;
                        end else begin
                            bit_count <= bit_count + 1'b1; //The bit counter increments,and the slave continues receiving
                        end
                    end
                end
                RX_REGISTER: begin
                    if (scl_rise) begin
                        shift_reg <= received_byte; //
                        if (bit_count == 3'd7) begin
                            bit_count <= 3'd0;
                            register_address <= received_byte; //byte saved as the register address
                            //this slave has two registers: addresses 0 and 1.
                            ack_value <= (received_byte == 8'd0) || (received_byte == 8'd1); //the byte is saved as the register address
                            if (received_byte == 8'd1)//only register address 0 and 1 are accepted
                                selected_reg <= 1'b1;//register address 1 selects reg1
                            else
                                selected_reg <= 1'b0;//register address 0 selecys reg0
                            state <= ACK_REGISTER; //moves to the ack register
                            ack_phase <= 2'd0;
                        end else begin
                            bit_count <= bit_count + 1'b1; //counts the bits
                        end
                    end
                end
                RX_DATA: begin 
                    if (scl_rise) begin
                        shift_reg <= received_byte;
                        if (bit_count == 3'd7) begin
                            bit_count <= 3'd0;
                            //save the received byte in the selected register.
                            if (selected_reg == 1'b0) //After the 8th bit the complete byte is written to the selected register
                                reg0 <= received_byte;
                            else
                                reg1 <= received_byte;
                            ack_value <= 1'b1; //a successfully received data byte is acknowledged and the FSM enters ACK_DATA
                            state     <= ACK_DATA;
                            ack_phase <= 2'd0;
                        end else begin
                            bit_count <= bit_count + 1'b1;
                        end
                    end
                end
                ACK_ADDRESS,ACK_REGISTER,ACK_DATA: begin //they share 1 block cause their ACK timing is he the same
                    //first falling edge after the byte: drive ACK low
                    //if this byte was accepted.
                    if (scl_fall && ack_phase == 2'd0) begin
                        sda_drive_low <= ack_value;
                        ack_phase <= 2'd1;
                    end
                    //master samples ACK/NACK on this rising edge.
                    else if (scl_rise && ack_phase == 2'd1) begin
                        ack_phase <= 2'd2;
                    end
                    //release SDA after the ACK clock and proceed.
                    else if (scl_fall && ack_phase == 2'd2) begin
                        sda_drive_low <= 1'b0;
                        ack_phase     <= 2'd0;
                        case (state) //the FSM checks which byte it just acknowledged
                            ACK_ADDRESS: begin
                                if (ack_value) //after an address ACK,proceed to receive the register address
                                    state <= RX_REGISTER;
                                else
                                    state <= WAIT_START; //return to waiting for a new START
                            end
                            ACK_REGISTER: begin //after a register-address ACK,proceed to receive the data.After-address NACK,return to waiting
                                if (ack_value)
                                    state <= RX_DATA;
                                else
                                    state <= WAIT_START;
                            end
                            ACK_DATA: begin //after the data response,return to waiting for a new START
                                state <= WAIT_START;
                            end
                            default: state <= WAIT_START; //if the FSM somehow enters an unexpected ACK state value, recover by waiting for a new START
                        endcase
                    end
                end
                default: begin 
                    state <= WAIT_START;
                    sda_drive_low <= 1'b0;
                end
            endcase
        end
    end
endmodule
