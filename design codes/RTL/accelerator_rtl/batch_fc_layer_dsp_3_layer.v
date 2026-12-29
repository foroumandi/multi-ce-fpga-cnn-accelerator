`timescale 1ns / 1ps

module batch_fc_layer_dsp_3_layer#(parameter WIDTH=16,
                       parameter Nf=5,
                       parameter row=7,
                       parameter column=7,
                       parameter channel=512,
                       parameter Ni=4096,
                       parameter Ni2=4096,
                       parameter Ni3=1000,
                       parameter SHIFT=3, // Fw+Fx-Fy
                       parameter batch=3,
                       parameter Nifc2=5)
   (input clk, 
    input [2*batch*row*column*WIDTH-1:0]xin, 
    input ready,
    input reset,
    input [WIDTH*Nf-1:0] bias,
    input [WIDTH*Nf-1:0]w,
    output[batch*WIDTH-1:0] data_to_fc,
    output [1:0] state,
    output [batch*WIDTH-1:0] mem_data_out,
    output stall,
    output [$clog2 (Ni):0] col_ctrl_reg,
    output  [$clog2 (Ni)-1:0] col_ctrl_2_reg,
    output  [$clog2 (Ni2)-1:0] col_ctrl_3_reg,
    output [$clog2 (row):0] row_ctrl_reg,
    output [($clog2 (channel))-1:0] address,
    output [$clog2 (((Ni/Nf)+((Ni%Nf)!=0))):0] w_ctrl,
    input [$clog2 (Ni3)-1:0] addr_r_out,
    output valid,
    input [$clog2(2*batch*row):0] row_count_pre,
    output [2*WIDTH*Nf-1:0] fc_out_buffer_temp,
    output [WIDTH-1:0] mem_in_out,
    output [WIDTH*Nf-1:0] w_fc );

wire ping_pong;
wire [batch*row*column*WIDTH-1:0]xin_fc;
wire [(batch*($clog2 (channel))-1)-1:0] address_batch;
wire [batch-1:0] valid_batch;

genvar i;
generate
for(i=0; i< batch; i=i+1) begin
fc_ctrl_sec_strategy_dsp_3_layer #(.WIDTH(WIDTH),
                       .Nf(Nf),
                       .row(row),
                       .column(column),
                       .channel(channel),
                       .Ni(Ni),
                       .Ni2(Ni2),
                       .Ni3(Ni3),
                       .SHIFT(SHIFT),
                       .batch(batch))
                       
fc_ctrl_sec_strategy_dsp_3_layer_ins(.clk(clk),
                         .xin(xin_fc[i*row*column*WIDTH+:row*column*WIDTH]),
                         .ready(ready),
                         .reset(reset),
                         .bias(bias),
                         .w(w),
                         .w_fc(w_fc),
                         .data_to_fc(data_to_fc[i*WIDTH+:WIDTH]),
                         .state(state),
                         .mem_data_out(mem_data_out[i*WIDTH+:WIDTH]),
                         .stall(stall),
                         .addr_r_out(addr_r_out),
                         .valid(valid_batch[i]),
                         .col_ctrl_reg(col_ctrl_reg),
                         .col_ctrl_2_reg(col_ctrl_2_reg),
                         .col_ctrl_3_reg(col_ctrl_3_reg),
                         .row_ctrl_reg(row_ctrl_reg),
                         .address(address),
                         .w_ctrl(w_ctrl),
                         .row_count_pre(row_count_pre),
                         .ping_pong(ping_pong),
                         .fc_out_buffer_temp(fc_out_buffer_temp),
                         .mem_in_out(mem_in_out));
end
endgenerate

assign xin_fc= (!ping_pong) ? xin[batch*row*column*WIDTH-1:0] : xin[2*batch*row*column*WIDTH-1:batch*row*column*WIDTH];   
assign valid=valid_batch[0];
endmodule
