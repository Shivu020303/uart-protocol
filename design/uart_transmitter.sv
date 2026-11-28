`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/17/2026 03:17:00 PM
// Design Name: 
// Module Name: uart_transmitter
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module uart_transmitter(
     clk,rst_n,tx_in,tran_bit,tx_en,tx_out,busy
    );
    input clk,rst_n;
    input [7:0]tx_in;
    input tran_bit;
    input tx_en;
    output reg tx_out,busy;

    typedef enum logic [2:0]{
        IDLE=3'b000,
        START=3'b001,
        DATA=3'b010,
        STOP=3'b011
    } states;

    states present_state, next_state;

    reg [7:0]internal_data;
    reg start_bit;
    reg stop_bit;
    reg [2:0]index_count;
    
    always_ff @(posedge clk or negedge rst_n)begin
        if(!rst_n) begin
            present_state<=IDLE;
            start_bit<=0;
            stop_bit<=1;
        end
        else begin
            present_state<=next_state;
        end
    end

    always_comb begin
        case(present_state)
            IDLE: begin
                tx_out=1'b1;
                busy=1'b0;
                index_count=0;

                if(tran_bit==1)begin
                    internal_data=tx_in;
                    next_state=START;
                end

                else
                    next_state=IDLE;
            end

            START: begin
                if(tx_en)begin
                    tx_out=1'b0;
                    busy=1'b1;
                    next_state=DATA;
                end
                else begin
                    next_state=START;
                end

            end

            DATA:begin
                if(tx_en)begin
                    tx_out=internal_data[index_count];

                    if(index_count==7)begin
                        next_state=STOP;
                        internal_data=0;
                        index_count=0;

                    end

                    else begin
                        index_count=index_count+1;
                        next_state=DATA;
                    end

                end
                else begin
                    next_state=DATA;
                end
            end

            STOP:begin
                if(tx_en)begin
                    tx_out=stop_bit;
                    busy=0;
                    next_state=IDLE;

                end
                else begin
                    next_state=STOP;
                end
            end 

            default: next_state=IDLE;
            
        endcase

    end


endmodule
