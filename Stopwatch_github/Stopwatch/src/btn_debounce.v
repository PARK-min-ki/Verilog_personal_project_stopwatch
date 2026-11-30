`timescale 1ns / 1ps

module btn_debounce(
    input   clk,
    input   reset,
    input   i_btn,
    output  o_btn
    );

    reg [7:0] q_reg;
    wire debounce; //debounced 신호 

    //clk div : 100mhz -> 1mhz
    parameter F_COUNT = 100;
    reg [$clog2(F_COUNT)-1:0] counter_reg;

    reg clk_1mhz;

    always @(posedge clk, posedge reset) begin
        if (reset)begin
            counter_reg <= 0;
            clk_1mhz <= 1'b0;
        end else begin
            counter_reg <= counter_reg + 1;
            if(counter_reg == (F_COUNT-1))begin
                counter_reg <= 0;
                clk_1mhz <= 1'b1;
            end else begin
                clk_1mhz <= 1'b0;
            end
        end
    end

    // 8bit shift register
    always @(posedge clk_1mhz, posedge reset) begin
        if(reset)begin
            q_reg <= 8'h00;
        end else begin
            q_reg <= {i_btn,q_reg[7:1]}; //right shift/ MSB에 input을 넣고 기존[7:1]을 6:0에 넣기
        end
    end



    //8-input AND gete
    assign debounce = &q_reg;

    reg edge_reg;// edge detecte signal

    // edge detection 

    // f-f
    always @(posedge clk, posedge reset) begin
        if (reset)begin
           edge_reg <= 1'b0; 
        end else begin
            edge_reg <= debounce;
        end
    end

    // rising edge , tick gen
    assign o_btn = ~edge_reg & debounce;

endmodule
