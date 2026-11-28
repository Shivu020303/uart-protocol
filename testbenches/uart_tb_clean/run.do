vlib work
vlog -sv +incdir+. baud_gen.sv uart_transmitter.sv uart_receiver.sv uart_top.sv uart_tb_top.sv
vsim -c -voptargs=+acc work.tb_top -do "run -all; quit -f"
