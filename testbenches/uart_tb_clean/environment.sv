`include "transaction.sv"
`include "generator.sv"
`include "driver.sv"
`include "monitor.sv"
`include "scoreboard.sv"

class environment;

    generator  gen;
    driver     drv;
    monitor    mon;
    scoreboard scb;

    virtual uart_intf.mp_mon mon_vif;

    mailbox #(transaction) gen2driv;
    mailbox #(transaction) drv2scb;
    mailbox #(transaction) mon2scb;

    int unsigned num_trans;
    int unsigned clks_per_bit;

    function new(virtual uart_intf.mp_drv drv_vif,
                 virtual uart_intf.mp_mon mon_vif,
                 int unsigned clks_per_bit,
                 int unsigned num_trans);
        this.mon_vif      = mon_vif;
        this.clks_per_bit = clks_per_bit;
        this.num_trans    = num_trans;

        gen2driv = new(1);
        drv2scb  = new();
        mon2scb  = new();

        gen = new(gen2driv, num_trans);
        drv = new(drv_vif, gen2driv, drv2scb, clks_per_bit, num_trans);
        mon = new(mon_vif, mon2scb, clks_per_bit);
        scb = new(drv2scb, mon2scb, num_trans);
    endfunction

    task env_task();
        bit          timed_out;
        int unsigned timeout_clks;

        timed_out    = 1'b0;
        timeout_clks = num_trans * (16 + drv.gap_bits) * clks_per_bit;

        fork
            gen.gen_task();
            drv.drv_task();
            mon.mon_task();
            scb.scb_task();
        join_none

        fork
            wait (scb.finished);
            begin
                repeat (timeout_clks) @(posedge mon_vif.clk);
                timed_out = 1'b1;
            end
        join_any
        disable fork;

        scb.report(timed_out);
        $finish;
    endtask

endclass : environment
