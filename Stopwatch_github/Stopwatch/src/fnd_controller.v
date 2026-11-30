`timescale 1ns / 1ps

module fnd_controller #(
    parameter MSEC_BIT_WIDTH = 7,
    parameter SEC_BIT_WIDTH  = 6,
    parameter MIN_BIT_WIDTH  = 6,
    parameter HOUR_BIT_WIDTH = 5
) (
    input        clk,
    input        rst,
    input        sw_display_mode,
    input  [6:0] msec,
    input  [5:0] sec,
    input  [5:0] min,
    input  [4:0] hour,
    output [3:0] fnd_com,
    output [7:0] fnd_font

);

    wire [2:0] w_ds_sel;
    wire [3:0] w_mux_out, w_msec_sec_mux_out, w_min_hour_mux_out;
    wire w_clk_800hz;
    wire w_dot_onoff;
    wire [3:0] w_msec_ds1, w_msec_ds10;
    wire [3:0] w_sec_ds1, w_sec_ds10;
    wire [3:0] w_min_ds1, w_min_ds10;
    wire [3:0] w_hour_ds1, w_hour_ds10;

    clk_div_800hz U_CLK_DIV_800HZ (
        .clk        (clk),
        .reset      (rst),
        .o_clk_800hz(w_clk_800hz)
    );

    counter_8 U_COUNTER_8 (
        .clk   (w_clk_800hz),
        .reset (rst),
        .ds_sel(w_ds_sel)
    );

    decoder_2x4 U_decoder_2x4 (
        .ds_sel (w_ds_sel[1:0]),  // 상위 비트 자르기.
        .fnd_com(fnd_com)
    );


    digit_splitter #(
        .BIT_WIDTH(MSEC_BIT_WIDTH)
    ) U_MSEC_digit_splitter (
        .dsin(msec),
        .ds1 (w_msec_ds1),
        .ds10(w_msec_ds10)
    );

    digit_splitter #(
        .BIT_WIDTH(SEC_BIT_WIDTH)
    ) U_SEC_digit_splitter (
        .dsin(sec),
        .ds1 (w_sec_ds1),
        .ds10(w_sec_ds10)
    );

    digit_splitter #(
        .BIT_WIDTH(MIN_BIT_WIDTH)
    ) U_MIN_digit_splitter (
        .dsin(min),
        .ds1 (w_min_ds1),
        .ds10(w_min_ds10)
    );

    digit_splitter #(
        .BIT_WIDTH(HOUR_BIT_WIDTH)
    ) U_HOUR_digit_splitter (
        .dsin(hour),
        .ds1 (w_hour_ds1),
        .ds10(w_hour_ds10)
    );


    dot_comparator U_DOT_COMP (
        .msec(msec),
        .dot_onoff(w_dot_onoff)
    );

    mux_8x1 U_MSEC_SEC_8x1 (
        .sel(w_ds_sel),
        .in0(w_msec_ds1),
        .in1(w_msec_ds10),
        .in2(w_sec_ds1),
        .in3(w_sec_ds10),
        .in4(4'hf),
        .in5(4'hf),
        .in6({3'b111, w_dot_onoff}),
        .in7(4'hf),
        .mux_out(w_msec_sec_mux_out)
    );

    mux_8x1 U_MIN_HOUR_8x1 (
        .sel(w_ds_sel),
        .in0(w_min_ds1),
        .in1(w_min_ds10),
        .in2(w_hour_ds1),
        .in3(w_hour_ds10),
        .in4(4'hf),
        .in5(4'hf),
        .in6({3'b111, w_dot_onoff}),
        .in7(4'hf),
        .mux_out(w_min_hour_mux_out)
    );

    mux_2x1 U_MUX_DISPLAY_MODE (
        .sel(sw_display_mode),
        .in0(w_msec_sec_mux_out),
        .in1(w_min_hour_mux_out),
        .mux_out(w_mux_out)
    );

    bcd U_bcd (
        .bin(w_mux_out),
        .fnd_font(fnd_font)
    );
endmodule

module dot_comparator (
    input  [6:0] msec,
    output       dot_onoff
);
    //true : 1 dot off, 0 dot on
    assign dot_onoff = (msec >= 50);

endmodule

module mux_2x1 (
    input sel,
    input [3:0] in0,
    input [3:0] in1,
    output [3:0] mux_out
);

    assign mux_out = (sel) ? in1 : in0;


endmodule

module clk_div_800hz (
    input      clk,
    input      reset,
    output reg o_clk_800hz
);



    reg [$clog2(62_500)-1:0] counter_reg;  //$clog는 올림수를 반환한다.

    always @(posedge clk, posedge reset) begin //posedge를 사용하는이유?: boutton을 누르면 1이기 때문에 버튼 사용을 위해
        if (reset) begin
            counter_reg <= 16'd0;
            o_clk_800hz <= 1'b0;
        end else begin
            counter_reg <= counter_reg + 1;
            if (counter_reg == (62_500 - 1)) begin
                counter_reg <= 16'd0;
                o_clk_800hz <= ~o_clk_800hz;
            end
        end
    end

endmodule

module counter_8 (
    input clk,
    input reset,
    output [2:0] ds_sel //2비트이기 때문에 0~3까지 카운트 하라는 조건이 필요 없다. carry 발생해도 갈때가 없다.
);
    reg [2:0] counter_reg;
    assign ds_sel = counter_reg;

    always @(posedge clk, posedge reset) begin
        if (reset) begin  // 항상 reset이 우선
            counter_reg <= 3'b0;  //2bit로 설정. 
        end else begin  // 동작을 진행 해라.
            counter_reg <= counter_reg + 1;
        end

    end

endmodule

module decoder_2x4 (
    input      [1:0] ds_sel,
    output reg [3:0] fnd_com
);

    always @(*) begin
        case (ds_sel)
            2'b00:   fnd_com = 4'b1110;
            2'b01:   fnd_com = 4'b1101;
            2'b10:   fnd_com = 4'b1011;
            2'b11:   fnd_com = 4'b0111;
            default: fnd_com = 4'b1111;
        endcase
    end
endmodule

module mux_8x1 (
    input      [2:0] sel,
    input      [3:0] in0,
    input      [3:0] in1,
    input      [3:0] in2,
    input      [3:0] in3,
    input      [3:0] in4,
    input      [3:0] in5,
    input      [3:0] in6,
    input      [3:0] in7,
    output reg [3:0] mux_out
);

    always @(*) begin
        case (sel)
            3'b000:  mux_out = in0;
            3'b001:  mux_out = in1;
            3'b010:  mux_out = in2;
            3'b011:  mux_out = in3;
            3'b100:  mux_out = in4;
            3'b101:  mux_out = in5;
            3'b110:  mux_out = in6;
            3'b111:  mux_out = in7;
            default: mux_out = in0;
        endcase

    end

endmodule
/////////////////////////////////////////////////////
module digit_splitter #(
    parameter BIT_WIDTH = 7
) (
    input [BIT_WIDTH -1:0] dsin,
    output [3:0] ds1,
    output [3:0] ds10

);

    assign ds1 = dsin % 10; // 나머지 연산자를 이용해 1의 자리 추출
    assign ds10 = (dsin / 10) % 10;
    //assign ds100 = (dsin / 100) % 10;
    //assign ds1000 = (dsin / 1000) % 10;

endmodule

//////////////////////////////////////////////////////
module bcd (
    input wire [3:0] bin,
    output reg [7:0] fnd_font //output 값 값유지 해야하지 때문에 reg로 선언

);
    // always문 에서만 if, else, case문 사용 가능// 주의사항: 감시대상(bin)을 빠지면 안됨. *은 모든 입력을 감시
    always @(bin) begin
        case (bin)
            4'b0000: fnd_font = 8'hc0;
            4'b0001: fnd_font = 8'hf9;
            4'b0010: fnd_font = 8'ha4;
            4'b0011: fnd_font = 8'hb0;
            4'b0100: fnd_font = 8'h99;
            4'b0101: fnd_font = 8'h92;
            4'b0110: fnd_font = 8'h82;
            4'b0111: fnd_font = 8'hf8;
            4'b1000: fnd_font = 8'h80;
            4'b1001: fnd_font = 8'h90;
            4'b1010: fnd_font = 8'h88;
            4'b1011: fnd_font = 8'h83;
            4'b1100: fnd_font = 8'hc6;
            4'b1101: fnd_font = 8'ha1;
            4'b1110: fnd_font = 8'h7f;  //segment dot only on
            4'b1111: fnd_font = 8'hff;  //segment off
            default:
            fnd_font = 8'hff;  //해당 부분 다시 질문, full case 처리위해
        endcase

    end

endmodule
