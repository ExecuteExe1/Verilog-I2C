
module peripheral_device (
    input  wire clock, // 100 MHz system clock
    input  wire reset, // active-low reset
    input  wire SCL,
    inout  wire SDA,
    input  wire [3:0] addr, // low four bits of the slave address
    output wire a,
    output wire b,
    output wire c,
    output wire d,
    output wire e,
    output wire f,
    output wire g,
    output wire dp,
    output wire an0,
    output wire an1,
    output wire an2,
    output wire an3
);

    wire [3:0] char0;
    wire [3:0] char1;
    wire [3:0] char2;
    wire [3:0] char3;

    i2c_slave slave (
        .clock(clock),
        .reset(reset),
        .SCL(SCL),
        .SDA(SDA),
        .addr(addr),
        .char0(char0),
        .char1(char1),
        .char2(char2),
        .char3(char3)
    );

    display_driver display (
        .clock(clock),
        .reset_n(reset),
        .char0(char0),
        .char1(char1),
        .char2(char2),
        .char3(char3),
        .a(a),
        .b(b),
        .c(c),
        .d(d),
        .e(e),
        .f(f),
        .g(g),
        .dp(dp),
        .an0(an0),
        .an1(an1),
        .an2(an2),
        .an3(an3)
    );

endmodule