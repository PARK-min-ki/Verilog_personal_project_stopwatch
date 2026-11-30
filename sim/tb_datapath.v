`timescale 1ns / 1ps

module tb_datapath();

    parameter MSEC = 1_000_000; // timescale 1ns 기준 1ms

    reg clk, rst, run_stop, clear, mode;
    reg lap, save;
    reg [5:1] sw;

    wire [6:0] msec;
    wire [5:0] sec;
    wire [5:0] min;
    wire [4:0] hour;

    stopwatch_datapath #(
        .MSEC_BIT_WIDTH (7),
        .SEC_BIT_WIDTH  (6),
        .MIN_BIT_WIDTH  (6),
        .HOUR_BIT_WIDTH (5)
    ) DUT_STOPWATCH_DATAPATH (
        .clk      (clk),
        .rst      (rst),
        .run_stop (run_stop),
        .clear    (clear),
        .mode     (mode),
        .lap      (lap),
        .save     (save),
        .sw       (sw),
        .msec     (msec),
        .sec      (sec),
        .min      (min),
        .hour     (hour)
    );

    always #5 clk = ~clk;

    initial begin
        clk      = 0;
        rst      = 1;
        run_stop = 0;
        clear    = 0;
        mode     = 0;
        lap      = 0;
        save     = 0;
        sw       = 5'b00000;

        #100;
        rst      = 0;
        run_stop = 1; // 이후 시뮬레이션 끝까지 계속 계수합니다.

        // 1. 기본 stopwatch 출력: msec가 0, 1, 2, 3으로 증가합니다.
        // 원본 100Hz tick 유지: 실제 시뮬레이션 10ms마다 msec가 1 증가합니다.
        // +20ns는 카운터 갱신 직전 값을 저장하지 않도록 두는 여유입니다.
        #(MSEC * 30 + 20);

        // 2. 첫 번째 LAP: 0.03초 저장, msec 출력은 3으로 고정됩니다.
        lap  = 1;
        save = 1;
        #(MSEC * 20);

        // 첫 번째 LAP 해제: 내부 카운터값(약 0.05초)이 다시 표시됩니다.
        lap  = 0;
        save = 0;
        #(MSEC * 20);

        // 3. 두 번째 LAP: 0.07초 저장, msec 출력은 7로 고정됩니다.
        lap  = 1;
        save = 1;
        #(MSEC * 20);

        // 4. 기본 stopwatch 표시로 복귀합니다.
        lap  = 0;
        save = 0;
        #(MSEC * 20);

        // 5. SW1: 첫 번째 저장 기록 0.03초 조회
        // lap=0이어도 sw로 저장된 기록을 조회할 수 있습니다.
        sw = 5'b00001;
        #(MSEC * 20);

        // 6. SW2: 두 번째 저장 기록 0.07초 조회
        sw = 5'b00010;
        #(MSEC * 20);

        // 7. 스위치 OFF: 현재 stopwatch 값으로 복귀합니다.
        sw = 5'b00000;
        #(MSEC * 20);

        $stop;
    end

endmodule
