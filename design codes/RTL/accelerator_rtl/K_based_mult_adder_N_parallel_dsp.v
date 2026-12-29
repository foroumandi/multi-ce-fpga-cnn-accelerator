`timescale 1ns / 1ps

//////////This module performs the operations of two PEs by K DSPs//////////////////////
//_______________________________________________________________________________________________________
////////////////////////////////////////////K=3//////////////////////////////////////////////////////////
module mult_adder_tree__N_parallel_dsp_k_3#(
       parameter WIDTH=8)
       (input clk,
      input signed[3*WIDTH:1]x,
		 input signed[6*WIDTH:1]w,
		 output  signed[2*2*WIDTH-1:0]mult_add_out);

reg[2*WIDTH-1:0] adder_out_m [12:1];
wire [3*33:1]mult_out;
wire [3*25:1]shifted_w;
wire [3*25:1]sign_extended_w;

genvar j;
generate
for(j=0; j<3; j=j+1)
begin
assign shifted_w[(j*25+1)+:25]= w[((j+3)*WIDTH+1)+:WIDTH]<<17;
assign sign_extended_w[(j*25+1)+:25] = {{17{w[(j+1)*WIDTH]}},w[(j*WIDTH+1)+:WIDTH]};
end
endgenerate

genvar i;
	generate 
   for (i=1; i<=3; i=i+1) begin
	
        mult_dsp_wrapper  mult_dsp (.A_0(shifted_w[i*25:(i-1)*25+1]),
                                          .B_0(x[i*WIDTH:(i-1)*WIDTH+1]),
                                          .D_0(sign_extended_w[i*25:(i-1)*25+1]),
                                          .P_0(mult_out[i*33:(i-1)*33+1])
                                          );
	end 
	endgenerate	 
integer m;		 
always@(posedge clk) begin
for (m=1; m<=3; m=m+1)begin
adder_out_m[m] <=mult_out[((m-1)*33+1)+:16];
adder_out_m [m+6]<= mult_out[((m-1)*33+18)+:16]+mult_out[((m-1)*33+17)]; //mult_out[((m-1)*33+17)] is the sign bit of BD
end
/////for D////////////////
adder_out_m[4]<=adder_out_m[2]+adder_out_m[1];
adder_out_m[5]<=adder_out_m[3];
adder_out_m[6]<=adder_out_m[5]+adder_out_m[4];
/////for A///////////////////
adder_out_m[10]<=adder_out_m[8]+adder_out_m[7];
adder_out_m[11]<=adder_out_m[9];
adder_out_m[12]<=adder_out_m[10]+adder_out_m[11];
end
assign mult_add_out[2*WIDTH-1:0] =adder_out_m[6];	
assign mult_add_out[2*2*WIDTH-1:2*WIDTH] =adder_out_m[12];	
   
endmodule
//-----------------------------------------------------------------------------------------------------
module mult_adder_tree_N_parallel_dsp_k_1#(
       parameter WIDTH=8)
       (input clk,
        input signed[WIDTH:1]x,
		input signed[2*WIDTH:1]w,
		output  signed[2*2*WIDTH-1:0]mult_add_out);


reg[2*WIDTH-1:0] adder_out_m [12:1];
wire [33:1]mult_out;
wire [25:1]shifted_w;
wire [25:1]sign_extended_w;

genvar j;
generate
for(j=0; j<1; j=j+1)
begin
assign shifted_w= w[(WIDTH+1)+:WIDTH]<<17;
assign sign_extended_w = {{17{w[WIDTH]}},w[(1)+:WIDTH]};
end
endgenerate

	
        mult_dsp_wrapper  mult_dsp (.A_0(shifted_w),
                                          .B_0(x),
                                          .D_0(sign_extended_w),
                                          .P_0(mult_out)
                                          );
	 
integer m;		 
always@(posedge clk) begin
adder_out_m[1] <=mult_out[(1)+:16];
adder_out_m [2]<= mult_out[(18)+:16]+mult_out[17]; //mult_out[((m-1)*33+17)] is the sign bit of BD
end
assign mult_add_out[2*WIDTH-1:0] =adder_out_m[1];	
assign mult_add_out[2*2*WIDTH-1:2*WIDTH] =adder_out_m[2];	
   
endmodule
//------------------------------------------------------------------------------------------------------
module mult_adder_tree_N_parallel_dsp_k_5#(
       parameter WIDTH=8)
       (input clk,
      input signed[5*WIDTH:1] x,
		 input signed[10*WIDTH:1] w,
		 output  signed[2*2*WIDTH-1:0]mult_add_out);
		 
reg[2*WIDTH-1:0] adder_out_m [22:1];
wire [5*33:1]mult_out;
wire [5*25:1]shifted_w;
wire [5*25:1]sign_extended_w;		 
		 
genvar j;
generate
for(j=0; j<5; j=j+1)
begin
assign shifted_w[(j*25+1)+:25]= w[((j+5)*WIDTH+1)+:WIDTH]<<17;
assign sign_extended_w[(j*25+1)+:25] = {{17{w[(j+1)*WIDTH]}},w[(j*WIDTH+1)+:WIDTH]};
end
endgenerate

genvar i;
	generate 
   for (i=1; i<=5; i=i+1) begin
	
        mult_dsp_wrapper  mult_dsp (.A_0(shifted_w[i*25:(i-1)*25+1]),
                                          .B_0(x[i*WIDTH:(i-1)*WIDTH+1]),
                                          .D_0(sign_extended_w[i*25:(i-1)*25+1]),
                                          .P_0(mult_out[i*33:(i-1)*33+1])
                                          );
	end 
	endgenerate	
	
integer m;		 
always@(posedge clk) begin
for (m=1; m<=5; m=m+1)begin
adder_out_m[m] <=mult_out[((m-1)*33+1)+:16];
adder_out_m [m+11]<= mult_out[((m-1)*33+18)+:16]+mult_out[((m-1)*33+17)]; //mult_out[((m-1)*33+17)] is the sign bit of BD
end	
/////for D////////////////
adder_out_m[6]<=adder_out_m[2]+adder_out_m[1];
adder_out_m[7]<=adder_out_m[3]+adder_out_m[4];
adder_out_m[8]<=adder_out_m[5];
adder_out_m[9]<=adder_out_m[6]+adder_out_m[7];
adder_out_m[10]<=adder_out_m[8];
adder_out_m[11]<=adder_out_m[9]+adder_out_m[10];
/////for A///////////////////
adder_out_m[17]<=adder_out_m[13]+adder_out_m[12];
adder_out_m[18]<=adder_out_m[14]+adder_out_m[15];
adder_out_m[19]<=adder_out_m[16];
adder_out_m[20]<=adder_out_m[17]+adder_out_m[18];
adder_out_m[21]<=adder_out_m[19];
adder_out_m[22]<=adder_out_m[20]+adder_out_m[21];
end	 
assign mult_add_out[2*WIDTH-1:0] =adder_out_m[11];	
assign mult_add_out[2*2*WIDTH-1:2*WIDTH] =adder_out_m[22];
endmodule		 
//-----------------------------------------------------------------------------------------------------------------------
module mult_adder_tree_N_parallel_dsp_k_11#(
       parameter WIDTH=8)
       (input clk,
      input signed[11*WIDTH:1]x,
		 input signed[22*WIDTH:1]w,
		 output  signed[2*2*WIDTH-1:0]mult_add_out);

    
reg[2*WIDTH-1:0] adder_out_m [46:1];
wire [11*33:1]mult_out;
wire [11*25:1]shifted_w;
wire [11*25:1]sign_extended_w;

genvar j;
generate
for(j=0; j<11; j=j+1)
begin
assign shifted_w[(j*25+1)+:25]= w[((j+11)*WIDTH+1)+:WIDTH]<<17;
assign sign_extended_w[(j*25+1)+:25] = {{17{w[(j+1)*WIDTH]}},w[(j*WIDTH+1)+:WIDTH]};
end
endgenerate

genvar i;
	generate 
   for (i=1; i<=11; i=i+1) begin
	
        mult_dsp_wrapper  mult_dsp (.A_0(shifted_w[i*25:(i-1)*25+1]),
                                          .B_0(x[i*WIDTH:(i-1)*WIDTH+1]),
                                          .D_0(sign_extended_w[i*25:(i-1)*25+1]),
                                          .P_0(mult_out[i*33:(i-1)*33+1])
                                          );
	end 
	endgenerate	 
integer m;		 
always@(posedge clk) begin
for (m=1; m<=11; m=m+1)begin
adder_out_m[m] <=mult_out[((m-1)*33+1)+:16];
adder_out_m [m+23]<= mult_out[((m-1)*33+18)+:16]+mult_out[((m-1)*33+17)]; //mult_out[((m-1)*33+17)] is the sign bit of BD
end
/////for D////////////////
adder_out_m[12]<=adder_out_m[2]+adder_out_m[1];
adder_out_m[13]<=adder_out_m[3]+adder_out_m[4];
adder_out_m[14]<=adder_out_m[5]+adder_out_m[6];
adder_out_m[15]<=adder_out_m[7]+adder_out_m[8];
adder_out_m[16]<=adder_out_m[9]+adder_out_m[10];
adder_out_m[17]<=adder_out_m[11];
adder_out_m[18]<=adder_out_m[12]+adder_out_m[13];
adder_out_m[19]<=adder_out_m[14]+adder_out_m[15];
adder_out_m[20]<=adder_out_m[16]+adder_out_m[17];
adder_out_m[21]<=adder_out_m[18]+adder_out_m[19];
adder_out_m[22]<=adder_out_m[20];
adder_out_m[23]<=adder_out_m[21]+adder_out_m[22];
/////for A///////////////////
adder_out_m[35]<=adder_out_m[25]+adder_out_m[24];
adder_out_m[36]<=adder_out_m[27]+adder_out_m[26];
adder_out_m[37]<=adder_out_m[29]+adder_out_m[28];
adder_out_m[38]<=adder_out_m[31]+adder_out_m[30];
adder_out_m[39]<=adder_out_m[33]+adder_out_m[32];
adder_out_m[40]<=adder_out_m[34];
adder_out_m[41]<=adder_out_m[35]+adder_out_m[36];
adder_out_m[42]<=adder_out_m[37]+adder_out_m[38];
adder_out_m[43]<=adder_out_m[39]+adder_out_m[40];
adder_out_m[44]<=adder_out_m[41]+adder_out_m[42];
adder_out_m[45]<=adder_out_m[43];
adder_out_m[46]<=adder_out_m[44]+adder_out_m[45];
end
assign mult_add_out[2*WIDTH-1:0] =adder_out_m[23];	
assign mult_add_out[2*2*WIDTH-1:2*WIDTH] =adder_out_m[46];
endmodule		 
		 