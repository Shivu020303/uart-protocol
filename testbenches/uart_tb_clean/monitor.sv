
class monitor;

    virtual uart_intf.mp_mon vif;
    mailbox #(transaction)   mon2scb;
    int unsigned             clks_per_bit;

    function new(virtual uart_intf.mp_mon vif,
                 mailbox #(transaction) mon2scb,
                 int unsigned clks_per_bit);
        this.vif          = vif;
        this.mon2scb      = mon2scb;
        this.clks_per_bit = clks_per_bit;
    endfunction

    task mon_task();
        transaction t;

        wait (vif.rst_n === 1'b1);

        forever begin
            wait (vif.rx_busy === 1'b1);          // receiver working on a frame
            wait (vif.rx_busy === 1'b0);          // receiver reached STOP
            repeat ((3 * clks_per_bit) / 4) @(posedge vif.clk);

            t = new();
            t.rx_data_out = vif.rx_data_out;
            t.framing_err = vif.framing_err;
            t.data_valid  = vif.data_valid;
            t.rx_busy     = vif.rx_busy;
            t.display("MON");
            mon2scb.put(t);
        end
    endtask

endclass : monitor
