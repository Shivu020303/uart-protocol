`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: Quantum clk technologies
// Engineer:Shivaprasad 
// 
// Create Date: 11/16/2026 01:47:57 PM
// Design Name: Baud geneator
// Module Name: baud_gen
// Project Name: Uart protocol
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


module baud_gen #(parameter freq=100000000,baud=9600)(
    input clk,rst_n,
    output reg rx_en,tx_en
    );

    localparam tx_baud_calc = freq/baud;//10416 sampling or clk ticks
    localparam rx_baud_calc = freq/(baud*16);//651 sampling or clk ticks

    reg [15:0]rx_counter;
    reg [15:0]tx_counter;

    always @(posedge clk or negedge rst_n) begin
        if(!rst_n) begin
            tx_counter<=0;
            tx_en<=0;
        end
        
        else begin

            if(tx_counter==tx_baud_calc-1)begin
                tx_en<=1;
                tx_counter<=0;
            end
            else begin
                tx_counter<=tx_counter+1'b1;
                tx_en<=0;
            end
        end

    end

    always @(posedge clk or negedge rst_n)begin
        if(!rst_n) begin
            rx_counter<=0;
            rx_en<=0;
        end

        else begin
            if(rx_counter==rx_baud_calc-1)begin
                rx_en<=1;   
                rx_counter<=0;
            end

            else begin
                rx_counter<=rx_counter+1'b1;
                rx_en<=0;
            end

        end
            
    end

endmodule
