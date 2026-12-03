
`timescale 1ns / 1ps

module tb_display;

    reg clock;
    reg reset_n;
    reg [3:0] char0, char1, char2, char3;

    wire a, b, c, d, e, f, g, dp;
    wire an0, an1, an2, an3;

    localparam [3:0] DASH  = 4'b1010;
    localparam [3:0] BLANK = 4'b1110;
    localparam [3:0] F_CHAR = 4'b1111;

    display_driver uut (
        .clock(clock),
        .reset_n(reset_n),
        .char0(char0),
        .char1(char1),
        .char2(char2),
        .char3(char3),
        .a(a), .b(b), .c(c), .d(d),
        .e(e), .f(f), .g(g), .dp(dp),
        .an0(an0), .an1(an1), .an2(an2), .an3(an3)
    );

    // 100 MHz clock: 10 ns period
    initial clock = 1'b0;
    always #5 clock = ~clock;

    // Set a four-character value and leave it displayed for 2 us.
    task show_value;
        input [3:0] leftmost;
        input [3:0] next_char;
        input [3:0] next_char2;
        input [3:0] rightmost;
        input [80*8-1:0] label;
        begin
            char3 = leftmost;
            char2 = next_char;
            char1 = next_char2;
            char0 = rightmost;

            $display("%0t ns: displaying %0s",
                     $time, label);
            #700;
        end
    endtask

    initial begin
        reset_n = 1'b0;

        // Initial display: three dashes and one blank.
        char3 = BLANK;
        char2 = DASH;
        char1 = DASH;
        char0 = DASH;

        #40;
        reset_n = 1'b1;

        show_value(DASH, 4'd1, 4'd9, 4'd4, "-194");
        show_value(BLANK, BLANK, 4'd1, 4'd0, "  10");
        show_value(DASH, BLANK, 4'd3, 4'd2, "- 32");
        show_value(F_CHAR, F_CHAR, F_CHAR, F_CHAR, "FFFF");

        $display("%0t ns: simulation finished", $time);
        $stop;
    end

endmodule