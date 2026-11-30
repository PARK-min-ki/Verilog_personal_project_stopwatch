`timescale 1ns / 1ps

module control_unit (
    input   clk,
    input   reset,
    input   btn_run_stop,
    input   btn_clear,
    input   btn_mode,
    input   btn_lap,
    output  reg lap,
    output  reg save,
    output  reg clear,
    output  reg run_stop,
    output  mode
    );

    parameter STOP = 3'b000, RUN = 3'b001, CLEAR = 3'b010,MODE = 3'b011, LAP = 3'b100;// state를 정의
    reg [2:0]   c_state, n_state;
    reg         mode_reg, mode_next;//current mode, next mode를 지정해서 처리

    assign mode = mode_reg;

    //SL
    always @(posedge clk, posedge reset) begin
            if(reset)begin
                c_state <= STOP;
                mode_reg <= 1'b0;
            end
            else begin
                c_state <= n_state;
                mode_reg <= mode_next;
            end
    end

    // next state/ ouput CL
    always @(*) begin
        n_state = c_state;
        run_stop = 1'b0;
        clear = 1'b0;
        mode_next = mode_reg; //변경이 없으면 현재 mode상태 유지
        lap = 1'b0;
        save = 1'b0;
        case (c_state)
            STOP: begin
                //moore 머신
                run_stop = 1'b0;
                clear = 1'b0;
                lap = 1'b0;
                if (btn_run_stop == 1'b1)begin
                    n_state = RUN;
                end else if (btn_clear == 1'b1)begin
                    n_state = CLEAR;
                end else if (btn_mode == 1'b1)begin
                    n_state = MODE;
                end
            end
            RUN: begin
                run_stop = 1'b1;
                lap = 1'b0;
                if (btn_lap == 1'b1)begin
                    n_state = LAP;
                end
                if (btn_run_stop== 1'b1)begin
                    n_state = STOP;
                end
            end
            LAP: begin
                run_stop = 1'b1;
                lap = 1'b1;
                save = 1'b1;
                if (btn_lap == 1'b1)begin
                    n_state = RUN;
                end
                if (btn_run_stop == 1'b1)begin
                    n_state = STOP;
                end
            end
            CLEAR : begin
                clear = 1'b1;
                n_state = STOP; // next posedge clk에 바로 stop으로 돌아감. 자동으로 
        
            end
            MODE : begin
                mode_next = ~mode_reg;
                n_state = STOP;// 자동으로 다음 clk에 넘어가게 처리
            end
           
        endcase
    end


endmodule