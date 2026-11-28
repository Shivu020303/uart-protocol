`include "environment.sv"

module test #(parameter int CPB = 10416,     
              parameter int N   = 12)        
             (uart_intf intf);

    environment env;

    initial begin
        env = new(intf.mp_drv, intf.mp_mon, CPB, N);
        env.env_task();
    end

endmodule : test
