`timescale 1ns / 1ps

module tb_fnd_controller();

    parameter MSEC = 1_000_000; // timescale 1ns 기준 1ms

    reg clk, rst;
    reg sw_display_mode;
    reg [6:0] msec;
    reg [5:0] sec;
    reg [5:0] min;
    reg [4:0] hour;

    wire [3:0] fnd_com;
    wire [7:0] fnd_font;

    fnd_controller DUT (
        .clk             (clk),
        .rst             (rst),
        .sw_display_mode (sw_display_mode),
        .msec            (msec),
        .sec             (sec),
        .min             (min),
        .hour            (hour),
        .fnd_com         (fnd_com),
        .fnd_font        (fnd_font)
    );

    always #5 clk = ~clk;

    initial begin
        clk             = 0;
        rst             = 1;
        sw_display_mode = 0;
        hour            = 12;
        min             = 34;
        sec             = 56;
        msec            = 49;

        #100;
        rst = 0;

        // 1. sw=0: 56.49 표시, msec<50이므로 dot ON 요청
        // 원본 스캔 속도 유지: 10ms 동안 8개 스캔 슬롯을 볼 수 있습니다.
        #(MSEC * 10);

        // 2. sw=1: 12.34 표시, dot ON 요청 유지
        sw_display_mode = 1;
        #(MSEC * 10);

        // 3. msec=50: 시간 표시는 12 34 그대로, dot OFF 요청
        msec = 50;
        #(MSEC * 10);

        // 4. sw=0: 56 50 표시, dot OFF 요청 유지
        sw_display_mode = 0;
        #(MSEC * 10);

        $stop;
    end

endmodule
