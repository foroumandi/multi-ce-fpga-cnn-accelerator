`timescale 1ns / 1ps


module Precessing_Element_N_parallel_dsp#(
       parameter WIDTH=8,
		 parameter Ki=3)
  
      (input clk,
      input signed[Ki*WIDTH:1]x,
		 input signed[2*Ki*WIDTH:1]w,
		 output  signed[2*2*WIDTH-1:0]mult_add_out);
	
		 
generate
if(Ki==3)
 mult_adder_tree__N_parallel_dsp_k_3 #(.WIDTH(WIDTH))
 mult_adder_tree__N_parallel_dsp_k_3_ins (.clk(clk),
                                           .x(x),
                                           .w(w),
                                           .mult_add_out(mult_add_out));
else if(Ki==5)
mult_adder_tree_N_parallel_dsp_k_5 #(.WIDTH(WIDTH))
mult_adder_tree_N_parallel_dsp_k_5_ins (.clk(clk),
                                        .x(x),
                                        .w(w),
                                        .mult_add_out(mult_add_out));   
                           
 else if(Ki==1)
mult_adder_tree_N_parallel_dsp_k_1 #(.WIDTH(WIDTH))
mult_adder_tree_N_parallel_dsp_k_1_ins (.clk(clk),
                                        .x(x),
                                        .w(w),
                                        .mult_add_out(mult_add_out));
                                                                
else if(Ki==11)
mult_adder_tree_N_parallel_dsp_k_11 #(.WIDTH(WIDTH))
mult_adder_tree_N_parallel_dsp_k_11_ins (.clk(clk),
                                         .x(x),
                                         .w(w),
                                         .mult_add_out(mult_add_out));      
                         
                                             
endgenerate                         
                                         	  
endmodule
