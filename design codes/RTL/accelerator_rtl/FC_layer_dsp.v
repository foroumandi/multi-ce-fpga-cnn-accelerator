`timescale 1ns / 1ps

module FC_layer_dsp#(parameter WIDTH=8,
                   parameter SHIFT=3 )
                (input signed[WIDTH:1]x,
                input signed[2*WIDTH:1]w,
                input clk,
                input reset,
                input ready,
                input [2*WIDTH-1:0] bias,
                input load_bias,
                input change_w,
                input stall,
                output reg signed[2*2*WIDTH-1:0] fc_out=0
                 );

   
 wire  signed [2*2*WIDTH-1:0] mult_out;
 wire [33:1]mult_out_dsp;
 wire [25:1]shifted_w;
 wire [25:1]sign_extended_w;
 reg  change_w_reg;
 reg  change_w_reg2;
 reg ready_reg=0;
 reg ready_reg2=0;
 reg stall_reg=0;
 reg stall_reg2=0;

 assign sign_extended_w = {{17{w[WIDTH]}},w[(1)+:WIDTH]};
 assign shifted_w= w[(WIDTH+1)+:WIDTH]<<17;
 
    
      mult_dsp_wrapper  fc_multiplier (.A_0(shifted_w),
                                          .B_0(x),
                                          .D_0(sign_extended_w),
                                          .P_0(mult_out_dsp)
                                          );
                          
 assign mult_out[15:0]=  mult_out_dsp[16:1];
 assign mult_out[31:16]=  mult_out_dsp[33:18] + mult_out_dsp[17] ;

 always@(posedge clk) begin
 change_w_reg <=change_w;
 change_w_reg2 <=change_w_reg;
 ready_reg <=ready;
 ready_reg2 <=ready_reg;
 stall_reg <= stall;
 stall_reg2 <= stall_reg;
if(!reset)
fc_out <= {{(WIDTH-SHIFT){bias[2*WIDTH-1]}},bias[2*WIDTH-1:WIDTH],{SHIFT{1'b0}},{(WIDTH-SHIFT){bias[WIDTH-1]}},bias[WIDTH-1:0],{SHIFT{1'b0}}};

if (ready_reg2)
if(stall_reg==1 && stall_reg2==1) begin
if(load_bias)
fc_out <= {{(WIDTH-SHIFT){bias[2*WIDTH-1]}},bias[2*WIDTH-1:WIDTH],{SHIFT{1'b0}},{(WIDTH-SHIFT){bias[WIDTH-1]}},bias[WIDTH-1:0],{SHIFT{1'b0}}};
else
fc_out <=0;
end
else begin
fc_out[15:0] <= mult_out[15:0] + fc_out[15:0];
fc_out[31:16] <= mult_out[31:16] + fc_out[31:16];
end
if (change_w_reg2) begin
if(load_bias)
fc_out <= {{(WIDTH-SHIFT){bias[2*WIDTH-1]}},bias[2*WIDTH-1:WIDTH],{SHIFT{1'b0}},{(WIDTH-SHIFT){bias[WIDTH-1]}},bias[WIDTH-1:0],{SHIFT{1'b0}}};
else
fc_out <=0;
end

end   

endmodule
