class driver;

    virtual uart_intf.mp_drv vif;
    mailbox #(transaction)   gen2driv;
    mailbox #(transaction)   drv2scb;

    int unsigned num_trans;
    int unsigned clks_per_bit;
    int unsigned gap_bits = 2;    

    function new(virtual uart_intf.mp_drv vif,
                 mailbox #(transaction) gen2driv,
                 mailbox #(transaction) drv2scb,
                 int unsigned clks_per_bit,
                 int unsigned num_trans);
        this.vif          = vif;
        this.gen2driv     = gen2driv;
        this.drv2scb      = drv2scb;
        this.clks_per_bit = clks_per_bit;
        this.num_trans    = num_trans;
    endfunction

    task drv_task();
        transaction t;

        wait (vif.rst_n === 1'b1);
        repeat (5) @(posedge vif.clk);

        repeat (num_trans) begin
            gen2driv.get(t);
            drv2scb.put(t);                       

            while (vif.tx_rx_busy !== 1'b0) @(posedge vif.clk);   // never start while busy

            @(posedge vif.clk);
            vif.tx_in    <= t.tx_in;
            vif.inj_ferr <= t.bad_stop;
            vif.tran_bit <= 1'b1;                
            @(posedge vif.clk);
            vif.tran_bit <= 1'b0;

            wait (vif.tx_rx_busy === 1'b1);       
            wait (vif.tx_rx_busy === 1'b0);       

            repeat (gap_bits * clks_per_bit) @(posedge vif.clk);
            vif.inj_ferr <= 1'b0;
        end
    endtask

endclass : driver
