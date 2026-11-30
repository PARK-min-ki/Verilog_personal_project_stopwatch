`timescale 1ns / 1ps

module stopwatch (
    input clk,
    input rst,
    input btnR,
    input btnL,
    input btnU,
    input btnD,
    input [5:1] sw,//for save
    input sw_display_mode,
    output [3:0] fnd_com,
    output [7:0] fnd_font
);

    parameter MSEC_BIT_WIDTH = 7;
    parameter SEC_BIT_WIDTH = 6;
    parameter MIN_BIT_WIDTH = 6;
    parameter HOUR_BIT_WIDTH = 5;

    wire w_btn_run_stop, w_run_stop;
    wire w_btn_clear, w_clear;
    wire w_btn_mode, w_mode;
    wire w_btn_lap, w_lap;
    wire w_save;//for save
    wire [MSEC_BIT_WIDTH -1:0] w_msec;
    wire [ SEC_BIT_WIDTH -1:0] w_sec;
    wire [ MIN_BIT_WIDTH -1:0] w_min;
    wire [HOUR_BIT_WIDTH -1:0] w_hour;

    btn_debounce U_BTN_RUN_STOP (
        .clk  (clk),
        .reset(rst),
        .i_btn(btnR),
        .o_btn(w_btn_run_stop)
    );
    btn_debounce U_BTN_CLEAR (
        .clk  (clk),
        .reset(rst),
        .i_btn(btnL),
        .o_btn(w_btn_clear)
    );
    btn_debounce U_BTN_MODE (
        .clk  (clk),
        .reset(rst),
        .i_btn(btnU),
        .o_btn(w_btn_mode)
    );
    btn_debounce U_BTN_LAP (
        .clk  (clk),
        .reset(rst),
        .i_btn(btnD),
        .o_btn(w_btn_lap)
    );



    control_unit U_CONTROL_UNIT (
        .clk(clk),
        .reset(rst),
        .btn_run_stop(w_btn_run_stop),
        .btn_clear(w_btn_clear),
        .btn_mode(w_btn_mode),
        .btn_lap (w_btn_lap),
        .lap (w_lap),
        .save (w_save),
        .clear(w_clear),
        .run_stop(w_run_stop),
        .mode(w_mode)
    );

    stopwatch_datapath U_STOOPWATCH_DATAPATH (
        .clk(clk),
        .rst(rst),
        .run_stop(w_run_stop),
        .clear(w_clear),
        .mode(w_mode),
        .lap (w_lap),
        .save (w_save),
        .sw (sw),
        .msec(w_msec),
        .sec(w_sec),
        .min(w_min),
        .hour(w_hour)
    );

    fnd_controller U_FND_CNTL (
        .clk            (clk),
        .rst            (rst),
        .sw_display_mode(sw_display_mode),
        .msec           (w_msec),
        .sec            (w_sec),
        .min            (w_min),
        .hour           (w_hour),
        .fnd_com        (fnd_com),
        .fnd_font       (fnd_font)
    );

endmodule

module stopwatch_datapath #(
    parameter MSEC_BIT_WIDTH = 7,
    parameter SEC_BIT_WIDTH  = 6,
    parameter MIN_BIT_WIDTH  = 6,
    parameter HOUR_BIT_WIDTH = 5
) (
    input clk,
    input rst,
    input run_stop,
    input clear,
    input mode,
    input lap,
    input save, //for save
    input [5:1] sw, //for save
    output [MSEC_BIT_WIDTH-1:0] msec,
    output [SEC_BIT_WIDTH-1:0] sec,
    output [MIN_BIT_WIDTH-1:0] min,
    output [HOUR_BIT_WIDTH-1:0] hour

);
    wire w_tick_10ms, w_tick_sec, w_tick_min, w_tick_hour;
///////////////////////////////////////////////lap 기능을 위한 추가
    wire [MSEC_BIT_WIDTH-1:0] w_msec;
    wire [SEC_BIT_WIDTH-1:0] w_sec;
    wire [MIN_BIT_WIDTH-1:0] w_min;
    wire [HOUR_BIT_WIDTH-1:0] w_hour;

    reg [MSEC_BIT_WIDTH-1:0] lap_msec_reg;
    reg [SEC_BIT_WIDTH-1:0] lap_sec_reg;
    reg [MIN_BIT_WIDTH-1:0] lap_min_reg;
    reg [HOUR_BIT_WIDTH-1:0] lap_hour_reg;

/////////////////////////////////////////////////////////for save
// [ADD] 5 records. Array index 0 is the first record.
    reg [MSEC_BIT_WIDTH-1:0] lap_msec_mem [0:4];
    reg [SEC_BIT_WIDTH-1:0] lap_sec_mem [0:4];
    reg [MIN_BIT_WIDTH-1:0] lap_min_mem [0:4];
    reg [HOUR_BIT_WIDTH-1:0] lap_hour_mem [0:4];
    reg [2:0] lap_count;  // Number of valid records: 0~5
    integer i;

    // [ADD] A state-level save must become ONE request per LAP entry.
    reg save_dly_reg;
    reg save_pending_reg;
    wire w_save_pulse;
    wire w_carry_busy;
    wire w_capture;

    assign w_save_pulse = lap && save && !save_dly_reg;

    // Original counters pass REGISTERED carry/borrow pulses to the next digit.
    // During this propagation, the four digits do not yet form a coherent time.
    assign w_carry_busy = w_tick_sec | w_tick_min | w_tick_hour; //자리올림 중인지 확인
    assign w_capture = (w_save_pulse | save_pending_reg) && !w_carry_busy;

    always @(posedge clk, posedge rst) begin
        if (rst) begin
            save_dly_reg <= 1'b0;
            save_pending_reg <= 1'b0;
        end else if (clear) begin
            save_dly_reg <= 1'b0;
            save_pending_reg <= 1'b0;
        end else begin
            save_dly_reg <= lap && save;
            if (w_capture) begin
                save_pending_reg <= 1'b0;
            end else if (w_save_pulse) begin
                save_pending_reg <= 1'b1;
            end
        end
    end
/////////////////////////////////////for save    

        always @(posedge clk, posedge rst) begin
        if (rst) begin
            lap_msec_reg <= 0;
            lap_sec_reg <= 0;
            lap_min_reg <= 0;
            lap_hour_reg <= 0;
        end else if (clear) begin
            lap_msec_reg <= 0;
            lap_sec_reg <= 0;
            lap_min_reg <= 0;
            lap_hour_reg <= 0;
        end else if (w_capture || !lap) begin
            lap_msec_reg <= w_msec;
            lap_sec_reg <= w_sec;
            lap_min_reg <= w_min;
            lap_hour_reg <= w_hour;
        end
    end

////////////////////////////////////////////////////////for save
// [ADD] Snapshot and record use the SAME four values on the SAME clock edge.
    // The sixth and later LAP entries still freeze the display but do not write.
    always @(posedge clk, posedge rst) begin
        if (rst) begin
            lap_count <= 0;
            for (i = 0; i < 5; i = i + 1) begin
                lap_msec_mem[i] <= 0;
                lap_sec_mem[i] <= 0;
                lap_min_mem[i] <= 0;
                lap_hour_mem[i] <= 0;
            end
        end else if (clear) begin
            lap_count <= 0;
            for (i = 0; i < 5; i = i + 1) begin
                lap_msec_mem[i] <= 0;
                lap_sec_mem[i] <= 0;
                lap_min_mem[i] <= 0;
                lap_hour_mem[i] <= 0;
            end
        end else if (w_capture && (lap_count < 3'd5)) begin
            lap_msec_mem[lap_count] <= w_msec;
            lap_sec_mem[lap_count] <= w_sec;
            lap_min_mem[lap_count] <= w_min;
            lap_hour_mem[lap_count] <= w_hour;
            lap_count <= lap_count + 1'b1;
        end
    end

    // [ADD] Synchronize physical switches. This is not a mechanical debounce.
    (* ASYNC_REG = "TRUE" *) reg [5:1] sw_meta_reg;
    (* ASYNC_REG = "TRUE" *) reg [5:1] sw_sync_reg;
    always @(posedge clk, posedge rst) begin
        if (rst) begin
            sw_meta_reg <= 5'b00000;
            sw_sync_reg <= 5'b00000;
        end else begin
            sw_meta_reg <= sw;
            sw_sync_reg <= sw_meta_reg;
        end
    end

    // [ADD] Decode EXACT one-hot patterns and check whether the record exists.
    reg [2:0] read_index;
    reg read_valid;
    always @(*) begin
        read_index = 3'd0;
        read_valid = 1'b0;
        case (sw_sync_reg)
            5'b00001: begin
                read_index = 3'd0;
                read_valid = (lap_count >= 3'd1);
            end
            5'b00010: begin
                read_index = 3'd1;
                read_valid = (lap_count >= 3'd2);
            end
            5'b00100: begin
                read_index = 3'd2;
                read_valid = (lap_count >= 3'd3);
            end
            5'b01000: begin
                read_index = 3'd3;
                read_valid = (lap_count >= 3'd4);
            end
            5'b10000: begin
                read_index = 3'd4;
                read_valid = (lap_count >= 3'd5);
            end
            default: begin
                read_index = 3'd0;
                read_valid = 1'b0;
            end
        endcase
    end

    // [CHANGE] Priority: saved record > current LAP hold > live counter.
    // Switch selection never affects run_stop or any time counter.
    assign msec = read_valid ? lap_msec_mem[read_index] :
                  (lap ? lap_msec_reg : w_msec);
    assign sec = read_valid ? lap_sec_mem[read_index] :
                 (lap ? lap_sec_reg : w_sec);
    assign min = read_valid ? lap_min_mem[read_index] :
                 (lap ? lap_min_reg : w_min);
    assign hour = read_valid ? lap_hour_mem[read_index] :
                  (lap ? lap_hour_reg : w_hour);
/////////////////////////////////////////////////////////////for save

    //assign msec = lap ? lap_msec_reg : w_msec;
    //assign sec  = lap ? lap_sec_reg  : w_sec;
    //assign min  = lap ? lap_min_reg  : w_min;
    //assign hour = lap ? lap_hour_reg : w_hour;
//////////////////////////////////////////////

    tick_counter #(
        .TIMES(24),
        .BIT_WIDTH(HOUR_BIT_WIDTH)
    ) U_HOUR_COUNTER (
        .clk(clk),
        .rst(rst),
        .i_tick(w_tick_hour),
        .clear(clear),
        .mode(mode),
        .time_count(w_hour),
        .o_tick()
    );

    tick_counter #(
        .TIMES(60),
        .BIT_WIDTH(MIN_BIT_WIDTH)
    ) U_MIN_COUNTER (
        .clk(clk),
        .rst(rst),
        .i_tick(w_tick_min),
        .clear(clear),
        .mode(mode),
        .time_count(w_min),
        .o_tick(w_tick_hour)
    );

    tick_counter #(
        .TIMES(60),
        .BIT_WIDTH(SEC_BIT_WIDTH)
    ) U_SEC_COUNTER (
        .clk(clk),
        .rst(rst),
        .i_tick(w_tick_sec),
        .clear(clear),
        .mode(mode),
        .time_count(w_sec),
        .o_tick(w_tick_min)
    );

    tick_counter #(
        .TIMES(100),
        .BIT_WIDTH(MSEC_BIT_WIDTH)
    ) U_MSEC_COUNTER (
        .clk(clk),
        .rst(rst),
        .i_tick(w_tick_10ms),
        .clear(clear),
        .mode(mode),
        .time_count(w_msec),
        .o_tick(w_tick_sec)
    );

    tich_gen_100hz U_TICK_GEN_100HZ (
        .clk(clk),
        .rst(rst),
        .run_stop(run_stop),
        .clear(clear),
        .o_tick(w_tick_10ms)
    );  // 10ms 마다 tick을 발생 시킴.

endmodule

module tick_counter #(
    parameter TIMES = 100, //TIMES:다음 tick_counter에 보내는 tick 생성위해
    parameter BIT_WIDTH = 7 // BIT_WIDTH: tick을 새서 fnd controller에 넘기기위해 
) (
    input clk,
    input rst,
    input i_tick,
    input clear,
    input mode,
    output [BIT_WIDTH-1 : 0] time_count,
    output reg o_tick
);

    reg [$clog2(TIMES)-1 : 0] counter_reg;

    assign time_count = counter_reg;

    always @(posedge clk, posedge rst) begin
        if (rst | clear) begin
            counter_reg <= 0;
            o_tick <= 1'b0;
        end else begin
            if (mode) begin
                if (i_tick) begin
                    counter_reg <= counter_reg - 1;
                    if (counter_reg == 0) begin
                        counter_reg <= TIMES - 1;
                        o_tick <= 1'b1;
                    end 
                end else begin
                    o_tick <= 1'b0;
                end
            end else begin
                if (i_tick) begin
                    counter_reg <= counter_reg + 1;
                    if (counter_reg == (TIMES - 1)) begin  // 10ms*100 = 1s 
                        counter_reg <= 0;
                        o_tick      <= 1'b1;
                    end 
                end else begin
                    o_tick <= 1'b0;
                 end
            end
        end
    end
endmodule

module tich_gen_100hz (
    input      clk,
    input      rst,
    input      run_stop,
    input      clear,
    output reg o_tick
);

    parameter F_COUNT = 100_000_000 / 100; //100Mhz -> 100Hz로 변경 해보자.
    reg [$clog2(F_COUNT)-1:0] counter_reg;

    always @(posedge clk, posedge rst) begin
        if (rst | clear) begin
            counter_reg <= 0;
            o_tick <= 1'b0;
        end else begin
            if (run_stop) begin
                counter_reg <= counter_reg + 1;
                if (counter_reg == (F_COUNT - 1)) begin
                    counter_reg <= 0;
                    o_tick <= 1'b1;
                end else begin
                    o_tick <= 1'b0;
                end
            end else begin
                //run_stop이 1이고, o_tick이 1 일때, run_stop이 0으로 바뀌면,
                // 계속 o_tick이 1로 남을 경우를 해결 위함.
                o_tick <= 1'b0;
            end
        end
    end

endmodule
