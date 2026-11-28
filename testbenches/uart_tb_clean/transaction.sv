class transaction;

    // stimulus
    randc bit [7:0] tx_in;
    rand  bit       bad_stop;    

    // observed by the monitor
    logic [7:0] rx_data_out;
    logic       framing_err;
    logic       data_valid;
    logic       rx_busy;

    
    constraint c_ferr { bad_stop dist {1'b0 := 4, 1'b1 := 1}; }

    function void display(string tag);
        $display("[%0t] %s: tx_in=%0h bad_stop=%0b | rx_data_out=%0h framing_err=%0b data_valid=%0b",
                 $time, tag, tx_in, bad_stop, rx_data_out, framing_err, data_valid);
    endfunction

endclass : transaction
