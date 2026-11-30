`timescale 1ns / 1ps

module tb_control_unit();

    parameter PUSH_TIME = 10;  // 100MHz에서 1클록 펄스
    parameter WAIT_TIME = 100;

    reg clk, reset;
    reg btn_run_stop, btn_clear, btn_mode, btn_lap;

    wire run_stop, clear, mode, lap, save;

    control_unit DUT (
        .clk          (clk),
        .reset        (reset),
        .btn_run_stop (btn_run_stop),
        .btn_clear    (btn_clear),
        .btn_mode     (btn_mode),
        .btn_lap      (btn_lap),
        .run_stop     (run_stop),
        .clear        (clear),
        .mode         (mode),
        .lap          (lap),
        .save         (save)
    );

    always #5 clk = ~clk;

    initial begin
        clk          = 0;
        reset        = 1;
        btn_run_stop = 0;
        btn_clear    = 0;
        btn_mode     = 0;
        btn_lap      = 0;

        #100;
        reset = 0;

        // STOP -> RUN
        #(WAIT_TIME);
        btn_run_stop = 1;
        #(PUSH_TIME);
        btn_run_stop = 0;

        // RUN -> STOP
        #(WAIT_TIME);
        btn_run_stop = 1;
        #(PUSH_TIME);
        btn_run_stop = 0;

        // STOP -> MODE -> STOP
        // MODE는 1클록만 유지되고, STOP 복귀 시 mode가 0에서 1로 변경됩니다.
        #(WAIT_TIME);
        btn_mode = 1;
        #(PUSH_TIME);
        btn_mode = 0;

        // STOP -> RUN (mode=1 유지)
        #(WAIT_TIME);
        btn_run_stop = 1;
        #(PUSH_TIME);
        btn_run_stop = 0;

        // RUN -> STOP
        #(WAIT_TIME);
        btn_run_stop = 1;
        #(PUSH_TIME);
        btn_run_stop = 0;

        // STOP -> CLEAR -> STOP
        // CLEAR는 1클록만 유지됩니다. 현재 RTL에서는 mode는 초기화하지 않습니다.
        #(WAIT_TIME);
        btn_clear = 1;
        #(PUSH_TIME);
        btn_clear = 0;

        // STOP -> RUN
        #(WAIT_TIME);
        btn_run_stop = 1;
        #(PUSH_TIME);
        btn_run_stop = 0;

        // RUN -> LAP : run_stop=1, lap=1, save=1
        #(WAIT_TIME);
        btn_lap = 1;
        #(PUSH_TIME);
        btn_lap = 0;

        #(WAIT_TIME * 2);
        $stop;
    end

endmodule
