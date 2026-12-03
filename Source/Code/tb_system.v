`timescale 1ns / 1ps

module tb_system;

    reg clock;
    reg reset;
    reg enable;
    reg [15:0] sense_in;
    reg [6:0] slave_addr;

    tri1 SDA;
    tri1 SCL;

    wire a, b, c, d, e, f, g, dp;
    wire an0, an1, an2, an3;

    integer i;
    integer random_value;
    reg [15:0] test_word;

    central_device #(
        .CLK_HZ(100_000_000),
        .I2C_HZ(100_000)
    ) central (
        .clock(clock),
        .reset(reset),
        .enable(enable),
        .sense_in(sense_in),
        .slave_addr(slave_addr),
        .SDA(SDA),
        .SCL(SCL)
    );

    peripheral_device peripheral (
        .clock(clock),
        .reset(reset),
        .SCL(SCL),
        .SDA(SDA),
        .addr(slave_addr[3:0]),
        .a(a), .b(b), .c(c), .d(d),
        .e(e), .f(f), .g(g), .dp(dp),
        .an0(an0), .an1(an1), .an2(an2), .an3(an3)
    );

    // 100 MHz system clock: 10 ns period.
    initial clock = 1'b0;
    always #5 clock = ~clock;

    // Convert the displayed active-low {a,b,c,d,e,f,g} pattern
    // back to the 4-bit character used by the decoder.
    function [3:0] encode_7seg;
        input [6:0] segments;
        begin
            case (segments)
                7'b0000001: encode_7seg = 4'd0;
                7'b1001111: encode_7seg = 4'd1;
                7'b0010010: encode_7seg = 4'd2;
                7'b0000110: encode_7seg = 4'd3;
                7'b1001100: encode_7seg = 4'd4;
                7'b0100100: encode_7seg = 4'd5;
                7'b0100000: encode_7seg = 4'd6;
                7'b0001111: encode_7seg = 4'd7;
                7'b0000000: encode_7seg = 4'd8;
                7'b0000100: encode_7seg = 4'd9;
                7'b1111110: encode_7seg = 4'b1010; // dash
                7'b1111000: encode_7seg = 4'b1111; // F
                7'b1111111: encode_7seg = 4'b1110; // blank
                default:    encode_7seg = 4'bxxxx;
            endcase
        end
    endfunction

    // Capture all four digits during their active-low AN intervals.
    task capture_display;
        output reg [15:0] reconstructed;
        reg [3:0] seen;
        begin
            reconstructed = 16'hxxxx;
            seen = 4'b0000;
            while (seen != 4'b1111) begin
                @(negedge clock);
                #1;
                // an0 selects char0, the rightmost digit.
                if (!an0 && !seen[0]) begin
                    reconstructed[3:0] = encode_7seg({a,b,c,d,e,f,g});
                    seen[0] = 1'b1;
                end
                if (!an1 && !seen[1]) begin
                    reconstructed[7:4] = encode_7seg({a,b,c,d,e,f,g});
                    seen[1] = 1'b1;
                end
                if (!an2 && !seen[2]) begin
                    reconstructed[11:8] = encode_7seg({a,b,c,d,e,f,g});
                    seen[2] = 1'b1;
                end
                if (!an3 && !seen[3]) begin
                    reconstructed[15:12] = encode_7seg({a,b,c,d,e,f,g});
                    seen[3] = 1'b1;
                end
            end
        end
    endtask
    // Apply one temperature, allow the I2C writes to finish,
    // capture a complete display scan, and compare with the input.
    task run_test;
        input [15:0] expected_value;
        reg [15:0] reconstructed_value;
        begin
            @(negedge clock);
            sense_in = expected_value;
            enable = 1'b1;
            // Central device samples enable on the next rising clock.
            @(negedge clock);
            enable = 1'b0;
            // Two I2C writes take about 570 us at 100 kHz.
            // Wait 1 ms, then capture all four multiplexed digits.
            #1_000_000;
            capture_display(reconstructed_value);
            if (reconstructed_value !== expected_value) begin
                $display("FAIL at %0t ns: input=%04h, display decoded=%04h",
                         $time, expected_value, reconstructed_value);
                $stop;
            end else begin
                $display("PASS at %0t ns: temperature code=%04h",
                         $time, expected_value);
            end
            // Keep successive enable events approximately 10 ms apart
            // (about 100 Hz).
            #9_000_000;
        end
    endtask

    initial begin
        enable = 1'b0;
        sense_in = 16'h0000;

        // 7-bit address 0101010; peripheral receives its low four bits.
        slave_addr = 7'b0101010;

        // Assert active-low reset, then release it.
        reset = 1'b0;
        #100;
        @(negedge clock);
        reset = 1'b1;

        // Include the assignment examples.
        run_test(16'h2576); // 25.76
        run_test(16'hF723); // -7.23; F is the negative-sign character

        // Random positive temperatures: 00.00 through 99.99.
        for (i = 0; i < 2; i = i + 1) begin
            random_value = $urandom_range(9999, 0);

            test_word[15:12] = (random_value / 1000) % 10;
            test_word[11:8]  = (random_value / 100) % 10;
            test_word[7:4]   = (random_value / 10) % 10;
            test_word[3:0]   = random_value % 10;

            run_test(test_word);
        end

        // Random negative temperatures: -0.01 through -9.99.
        for (i = 0; i < 2; i = i + 1) begin
            random_value = $urandom_range(999, 1);

            test_word[15:12] = 4'hF;
            test_word[11:8]  = (random_value / 100) % 10;
            test_word[7:4]   = (random_value / 10) % 10;
            test_word[3:0]   = random_value % 10;

            run_test(test_word);
        end

        $display("All system-level display checks passed.");
        $stop;
    end

    // Prevent the simulation from hanging indefinitely.
    initial begin
        #100_000_000;
        $display("ERROR: system testbench timed out.");
        $stop;
    end

endmodule
