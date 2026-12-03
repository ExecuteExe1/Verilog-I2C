module led_decoder (
    input      [3:0] char_in,
    output reg [6:0] seg_n       // {g,f,e,d,c,b,a}, active-low
);
    always @(*) begin
        case (char_in)
            4'd0:    seg_n = 7'b1000000; //none
            4'd1:    seg_n = 7'b1111001; //make the number 1,b,c=1
            4'd2:    seg_n = 7'b0100100; //number 2,a,b,d,e,g=1
            4'd3:    seg_n = 7'b0110000; //number 3,a,b,c,d,g=1
            4'd4:    seg_n = 7'b0011001; //number 4,b,c,f,g=1
            4'd5:    seg_n = 7'b0010010;//number 5,a,c,d,f,g=1
            4'd6:    seg_n = 7'b0000010;//number 6,a,c,d,e,f,g=1
            4'd7:    seg_n = 7'b1111000;//number 7,a,b,c=1
            4'd8:    seg_n = 7'b0000000;//number 8,a,b,c,d,e,f,g=1
            4'd9:    seg_n = 7'b0010000;//number 9,a,b,c,d,f,g=1
            4'b1010: seg_n = 7'b0111111; // dash: segment G
            4'b1111: seg_n = 7'b0001111; // F
            default: seg_n = 7'b1111111; // blank
        endcase
    end
endmodule