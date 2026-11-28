`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/18/2026 09:50:44 PM
// Design Name: 
// Module Name: uart_top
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


module uart_top #(parameter freq=100000000, baud=9600)(
    input logic clk,
    input logic rst_n,

    input logic tran_bit,
    input logic [7:0]tx_in,

    output logic tx_serial,
    output logic tx_rx_busy,

    output logic [7:0]rx_data_out,
    output logic rx_busy,
    output logic framing_err,
    output logic data_valid

);

    logic tx_boud_en1,rx_boud_en1;
    logic tx_rx_line;
    logic tx_busy;

    baud_gen #(.freq(freq),.baud(baud))
    dut_br(
        .clk(clk),
        .rst_n(rst_n),
        .tx_en(tx_boud_en1),
        .rx_en(rx_boud_en1)
    );

    uart_transmitter dut_tx(
        .clk(clk),
        .rst_n(rst_n),
        .tx_in(tx_in),
        .tran_bit(tran_bit),
        .tx_out(tx_rx_line),
        .busy(tx_busy),
        .tx_en(tx_boud_en1)
    );

    uart_receiver dut_rx(
        .clk(clk),
        .rst_n(rst_n),
        .rx_en(rx_boud_en1),
        .rx(tx_rx_line),
        .busy(tx_busy),
        .rx_data(rx_data_out),
        .rx_busy(rx_busy),
        .framing_err(framing_err),
        .data_valid(data_valid)
    );

    assign tx_serial=tx_rx_line;
    assign tx_rx_busy=tx_busy;


endmodule
