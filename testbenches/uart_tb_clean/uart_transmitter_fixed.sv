`timescale 1ns / 1ps
module uart_transmitter (input logic clk, rst_n, input logic [7:0] tx_in, input logic tran_bit, input logic tx_en, output logic tx_out, output logic busy);
    typedef enum logic [1:0] {IDLE, START, DATA, STOP} state_t;
    state_t state; logic [7:0] shreg; logic [2:0] idx;
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin state<=IDLE; tx_out<=1'b1; busy<=1'b0; shreg<='0; idx<='0; end
        else begin
            case (state)
                IDLE: begin tx_out<=1'b1; if (tran_bit) begin shreg<=tx_in; busy<=1'b1; state<=START; end end
                START: if (tx_en) begin tx_out<=1'b0; idx<='0; state<=DATA; end
                DATA: if (tx_en) begin tx_out<=shreg[idx]; if (idx==3'd7) state<=STOP; else idx<=idx+1'b1; end
                STOP: if (tx_en) begin tx_out<=1'b1; busy<=1'b0; state<=IDLE; end
                default: state<=IDLE;
            endcase
        end
    end
endmodule
