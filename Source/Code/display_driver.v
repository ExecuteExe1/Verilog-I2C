module display_driver (
    input clock,
    input reset_n,
    input [3:0] char0,
    input [3:0] char1,
    input [3:0] char2,
    input [3:0] char3,

    output wire a, b, c, d, e, f, g, dp,
    output reg an0, an1, an2, an3
);
    reg [2:0] phase;
    reg [2:0] divider;
    reg [3:0] selected_char;
    wire [6:0] seg_n;

    always @(posedge clock or negedge reset_n) begin
        if (!reset_n) begin
            phase   <= 3'b000;
            divider <= 3'b000;
        end else if (divider == 3'd7) begin
            divider <= 3'b000;
            phase   <= phase + 1'b1;
        end else begin
            divider <= divider + 1'b1;
        end
    end

    always @(*) begin
        an0 = 1'b1;
        an1 = 1'b1;
        an2 = 1'b1;
        an3 = 1'b1;
        selected_char = 4'b1110; // blank

        case (phase)
            3'b001: begin an0 = 1'b0; selected_char = char0; end
            3'b011: begin an1 = 1'b0; selected_char = char1; end
            3'b101: begin an2 = 1'b0; selected_char = char2; end
            3'b111: begin an3 = 1'b0; selected_char = char3; end
            default: begin end // all digits off during the gap
        endcase
    end

    led_decoder decoder (
        .char_in(selected_char),
        .seg_n(seg_n)
    );

    assign {g, f, e, d, c, b, a} = seg_n;
    assign dp = 1'b1; // decimal point off
endmodule