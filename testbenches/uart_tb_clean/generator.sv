class generator;

    mailbox #(transaction) gen2driv;
    int unsigned           num_trans;
    bit                    en_ferr = 1'b1;    

    
    bit [7:0] directed [4] = '{8'h00, 8'hFF, 8'h55, 8'hAA};

    function new(mailbox #(transaction) gen2driv, int unsigned num_trans);
        this.gen2driv  = gen2driv;
        this.num_trans = num_trans;
    endfunction

    task gen_task();
        transaction t;
        for (int i = 0; i < num_trans; i++) begin
            t = new();
            if (i < 4) begin
                t.tx_in     = directed[i];
                t.bad_stop  = 1'b0;
            end else begin
                if (!t.randomize()) $fatal(1, "[GEN] randomize failed");
                if (!en_ferr) t.bad_stop = 1'b0;
            end
            t.display("GEN");
            gen2driv.put(t);
        end
    endtask

endclass : generator
