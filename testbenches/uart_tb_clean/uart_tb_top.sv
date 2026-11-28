`timescale 1ns/1ps
`include "interface.sv"
`include "test.sv"

module tb_top;

    parameter int freq = 100000000;
    parameter int baud = 9600;
    localparam int CPB = freq / baud;

    logic clk = 1'b0;
    logic rst_n;

    uart_intf intf (.clk(clk));

    test #(.CPB(CPB), .N(12)) tst (intf);

    uart_top #(.freq(freq), .baud(baud)) dut_sv (
        .clk         (clk),
        .rst_n       (rst_n),
        .tran_bit    (intf.tran_bit),
        .tx_in       (intf.tx_in),
        .tx_serial   (intf.tx_serial),
        .tx_rx_busy  (intf.tx_rx_busy),
        .rx_data_out (intf.rx_data_out),
        .rx_busy     (intf.rx_busy),
        .framing_err (intf.framing_err),
        .data_valid  (intf.data_valid)
    );

    always #5 clk = ~clk;

    initial begin
        rst_n = 1'b0;
        #100 rst_n = 1'b1;
    end

    assign intf.rst_n = rst_n;

    always @(negedge intf.tx_rx_busy) begin
        if (intf.inj_ferr === 1'b1) begin
            force dut_sv.tx_rx_line = 1'b0;
            repeat ((3 * CPB) / 4) @(posedge clk);
            release dut_sv.tx_rx_line;
        end
    end

endmodule : tb_top
