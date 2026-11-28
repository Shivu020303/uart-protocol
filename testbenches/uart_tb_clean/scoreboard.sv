class scoreboard;

    mailbox #(transaction) drv2scb;
    mailbox #(transaction) mon2scb;

    int unsigned num_trans;
    int unsigned pass_cnt, fail_cnt;
    bit finished;

    function new(mailbox #(transaction) drv2scb,
                 mailbox #(transaction) mon2scb,
                 int unsigned num_trans);
        this.drv2scb   = drv2scb;
        this.mon2scb   = mon2scb;
        this.num_trans = num_trans;
    endfunction

    task scb_task();
        transaction exp, obs;

        repeat (num_trans) begin
            drv2scb.get(exp);
            mon2scb.get(obs);

            if (exp.bad_stop) begin
                if (obs.framing_err === 1'b1 && obs.data_valid === 1'b0 &&
                    obs.rx_data_out === exp.tx_in) begin
                    pass_cnt++;
                    $display("[SCB] PASS (framing error) sent=%0h got=%0h", exp.tx_in, obs.rx_data_out);
                end
                else begin
                    fail_cnt++;
                    $error("[SCB] FAIL (framing error) sent=%0h got=%0h valid=%0b ferr=%0b",
                           exp.tx_in, obs.rx_data_out, obs.data_valid, obs.framing_err);
                end
            end
            else begin
                if (obs.data_valid === 1'b1 && obs.framing_err === 1'b0 &&
                    obs.rx_data_out === exp.tx_in) begin
                    pass_cnt++;
                    $display("[SCB] PASS sent=%0h got=%0h", exp.tx_in, obs.rx_data_out);
                end
                else begin
                    fail_cnt++;
                    $error("[SCB] FAIL sent=%0h got=%0h valid=%0b ferr=%0b",
                           exp.tx_in, obs.rx_data_out, obs.data_valid, obs.framing_err);
                end
            end
        end

        finished = 1'b1;
    endtask

    function void report (bit timed_out);
        $display("=========== SCOREBOARD ===========");
        $display(" PASS = %0d   FAIL = %0d   expected = %0d", pass_cnt, fail_cnt, num_trans);
        if (timed_out) $display(" TIMEOUT: scoreboard did not see all frames");
        $display(" %s", (!timed_out && fail_cnt == 0 && pass_cnt == num_trans) ? "TEST PASSED" : "TEST FAILED");
        $display("==================================");
    endfunction

endclass : scoreboard
