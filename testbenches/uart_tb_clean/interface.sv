interface uart_intf (input logic clk);

    logic       rst_n;

    // DUT inputs
    logic       tran_bit;
    logic [7:0] tx_in;

    
    logic       inj_ferr;

    // DUT outputs
    logic       tx_serial;
    logic       tx_rx_busy;
    logic [7:0] rx_data_out;
    logic       rx_busy;
    logic       framing_err;
    logic       data_valid;

    initial begin
        tran_bit = 1'b0;
        tx_in    = '0;
        inj_ferr = 1'b0;
    end

    modport mp_drv (input  clk, rst_n, tx_rx_busy,
                    output tran_bit, tx_in, inj_ferr);

    modport mp_mon (input  clk, rst_n, tran_bit, tx_in, tx_serial, tx_rx_busy,
                           rx_data_out, rx_busy, framing_err, data_valid);

endinterface : uart_intf
