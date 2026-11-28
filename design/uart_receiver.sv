`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/17/2026 05:43:19 PM
// Design Name: 
// Module Name: uart_receiver
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module uart_receiver(
    clk,rst_n,rx_en,rx,busy,rx_data,rx_busy,framing_err,data_valid
    );

    input clk,rst_n;
    input rx,busy;
    input rx_en;
    
    output reg[7:0]rx_data;
    output reg rx_busy;
    output reg framing_err;
    output reg data_valid;

    typedef enum logic [2:0]{
        S_IDLE=3'b000,
        S_START=3'b001,
        S_DATA=3'b010,
        S_STOP=3'b100

    }states_t;

    states_t pre_state, nex_state;

    reg [7:0]inter_data;
    reg [3:0]sample_count=0;
    reg start_bit;
    reg stop_bit;
    reg [2:0]index_count;
    reg serial_bit;

    always_ff @(posedge clk or negedge rst_n) begin
        if(!rst_n)begin
            pre_state<=S_IDLE;
            sample_count<=0;
        end
        else begin
            pre_state <= nex_state;

            if(rx_en)begin
                if(sample_count==7)begin
                    serial_bit<=rx;
                end
                if(sample_count==15)begin
                    sample_count<=0;
                end

                sample_count<=sample_count+1;
            end

        end
    end

    always_comb begin
        case(pre_state)
            S_IDLE:begin
                inter_data=0;
                rx_busy=0;
                framing_err=0;
                index_count=0;

                if(sample_count==1)begin
                    if(serial_bit==0)begin
                        nex_state=S_START;
                    end

                    else
                        nex_state=S_IDLE;
                end
            end

            S_START:begin
                rx_busy=1;
                if(rx_en==1)begin
                    if(sample_count==7)begin
                        start_bit=serial_bit;
                        if(serial_bit==0)begin
                            nex_state=S_START;
                        end

                        else begin
                            nex_state=S_IDLE;
                        end
                    end

                    else if(sample_count==15)begin
                        nex_state=S_DATA;
                    end

                end
                else begin
                    nex_state=S_START;
                end

            end

            S_DATA: begin
                rx_busy=1;
                if(rx_en==1)begin
                    if(sample_count==7)begin
                        inter_data[index_count]=serial_bit;
                    end

                    else if(sample_count==15)begin
                        if(index_count==7)begin
                            rx_data=inter_data;
                            nex_state=S_STOP;
                            index_count=0;
                        end

                        else begin
                            index_count=index_count+1;
                            nex_state=S_DATA;
                        end

                    end
                end

                else begin
                    nex_state=S_DATA;
                end

            end

            S_STOP:begin
                rx_busy=0;
                if(rx_en==1)begin
                    if(sample_count==7)begin
                        stop_bit=serial_bit;
                        framing_err=(stop_bit==1)?0:1;
                    end

                    else if(sample_count==15)begin
                        nex_state=S_IDLE;
                    end

                end
                else begin
                    nex_state=S_STOP;

                end
            end
            

            default:nex_state=S_IDLE;
        endcase
    end

    always_comb begin
        if(pre_state==S_STOP && !framing_err)begin
            data_valid=1;
        end

        else begin
            data_valid=0;

        end

    end

endmodule





            



