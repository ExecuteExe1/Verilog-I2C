`timescale 1ns / 1ps
 //time unit and module
module tb_i2c;
    //10 ns system-clock period = 100 MHz.
    reg clock;
    reg reset;
 //these are the inputs the testbench supplies to the master
    reg [6:0] slave_addr;
    reg [7:0] reg_address;
    reg [7:0] tx_data;
    reg       tx_enable;
//these wires carry status signals from the master.
    wire tx_ready; //indicates master is idle
    wire tx_error; //indicates that it received NACK

    //pull-ups model the I2C bus's high level.
    tri1 SDA;
    tri1 SCL;
   //wires to receive the slave's 4 output nibbles
    wire [3:0] char0, char1, char2, char3;

    //reconstruct the slave's two 8-bit registers from its output nibbles.
    wire [7:0] observed_reg0 = {char1, char0};
    wire [7:0] observed_reg1 = {char3, char2};
 //clock and freq parameters, these values are passed to the master.
    localparam integer CLK_HZ = 100_000_000; //use a 100MHz system clock
    localparam integer I2C_HZ = 100_000; //generate a 100kHz I2c clock
 //this creates the master instance and sets its clock-freq parameters
    i2c_master #(
        .CLK_HZ(CLK_HZ),
        .I2C_HZ(I2C_HZ)
    ) master ( //we connect out inputs and outputs to our master module
        .clock(clock),
        .reset(reset),
        .slave_addr(slave_addr),
        .reg_address(reg_address),
        .tx_data(tx_data),
        .tx_enable(tx_enable),
        .tx_ready(tx_ready),
        .tx_error(tx_error),
        .SDA(SDA),
        .SCL(SCL)
    );
//creates the slave instance
    i2c_slave slave (
        .clock(clock),
        .reset(reset),
        .SCL(SCL),
        .SDA(SDA),
        .addr(slave_addr[3:0]),
        .char0(char0),
        .char1(char1),
        .char2(char2),
        .char3(char3)
    );
    //100 MHz system clock: 10 ns period.
    initial clock = 1'b0; 
    always #5 clock = ~clock;

    //send one byte to the specified slave register.In other words it starts 1 master transaction to write a byte
    task write_byte;
        input [7:0] address;
        input [7:0] data;
        begin
            wait (tx_ready == 1'b1); //wait till the master is idle and ready for transaction
            @(negedge clock); //wait for the falling edge of the system clock
         //set the requested register address and data ,then ask master to begin
            reg_address = address;
            tx_data = data;
            tx_enable = 1'b1;
            //keep tx_enable high for one system-clock cycle.
            @(negedge clock);
            tx_enable = 1'b0; //lower the variable after 1 system-clock period
            wait (tx_ready == 1'b1);
            #1;
            if (tx_error) begin //wait for the transaction to finish and the master to become ready again
                $display("ERROR at %0t ns: NACK while writing register %0h",
                         $time, address);
                $stop;
            end
        end
    endtask

    //write and verify one 16-bit word.
    task write_and_check_word;
        input [15:0] word_value;
        begin
            //register 0 receives the low byte; register 1 receives the high byte.
            write_byte(8'd0, word_value[7:0]);
            write_byte(8'd1, word_value[15:8]);

            #1;
            if ({observed_reg1, observed_reg0} !== word_value) begin
                $display("FAIL at %0t ns: sent %04h, registers contain %04h",
                         $time, word_value,
                         {observed_reg1, observed_reg0});
                $stop;
            end else begin
                $display("PASS at %0.3f ns: sent %04h; REG1=%02h REG0=%02h",
         $realtime, word_value, observed_reg1, observed_reg0);
            end
        end
    endtask

    initial begin
      

        //address 010 followed by the four-bit address A.
        //the master sends the write bit (0) after this 7-bit address.
        slave_addr = 7'b0101010;

        reg_address = 8'd0;
        tx_data = 8'd0;
        tx_enable = 1'b0;
        reset = 1'b0;

        //hold reset, then release it on a falling clock edge.
        #100;
        @(negedge clock);
        reset = 1'b1;

        //five example 16-bit words.
        write_and_check_word(16'h1234);
        write_and_check_word(16'hABCD);
        write_and_check_word(16'h00FF);
        write_and_check_word(16'h5A3C);
        write_and_check_word(16'hC0DE);

        $display("All five 16-bit words were received and stored correctly.");
        $stop;
    end

    //stop if the master or slave gets stuck.
    initial begin
        #10_000_000;
        $display("ERROR: testbench timed out.");
        $stop;
    end

endmodule