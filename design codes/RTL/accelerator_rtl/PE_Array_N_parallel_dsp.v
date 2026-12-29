`timescale 1ns / 1ps

module PE_Array_N_parallel_dsp#(parameter WIDTH=8,
                 parameter Wh=2,
                 parameter Ki=3,
                 parameter Ci=2,
                 parameter SHIFT=3, // Fw+Fx-Fy
                 parameter ReLU=1)
                  
                 (input clk,  
                 input reset,
                 input  [(Ki*Ki*WIDTH)-1:0]Irp, 
                 input  [(Ki*Ki*Wh*WIDTH)-1:0]wr,
                 input [Wh*WIDTH-1:0] bias,
                 input data_ready_to_read,
                 input ready,
                 input stall,
                output [(Wh*WIDTH)-1:0] PE_array_out,
                output reg PE_reg_ready);
                
wire[2*WIDTH-1:0] reg_out[(2*Wh*Ki)-2:0];
reg[(Wh*2*WIDTH)-1:0] PE_array_out_before_quant=0;
wire [(Wh*2*WIDTH)-1:0] adder_tree_out; 
wire [(Wh*2*WIDTH)-1:0] PE_array_out_temp;
reg [$clog2 (Ci+1):0] data_status=0;
reg[2:0] count=0;

genvar i,j,e;
generate if (Wh==1)
for(j=0; j<=Ki-1; j=j+1) begin
for(i=0; i<=Wh-1; i=i+1) begin    
Precessing_Element_N_parallel_dsp  #(.WIDTH(WIDTH), .Ki(Ki))
         pe_array (.clk(clk),
                   .w(wr[((i*Ki*Ki+Ki+j*Ki)*WIDTH)-1:(i*Ki*Ki+j*Ki)*WIDTH]),
                   .x(Irp[((j+1)*Ki*WIDTH)-1:(j)*Ki*WIDTH]),
                   .mult_add_out(reg_out[i*Ki+j])
                   );
                                                   
 end
 end
 else begin
for(j=0; j<=Ki-1; j=j+1) begin
for(i=0; i<=(Wh/2)-1; i=i+1) begin    
Precessing_Element_N_parallel_dsp  #(.WIDTH(WIDTH), .Ki(Ki))
            pe_array_N_parallel_dsp (.clk(clk),
                                     .w({wr[(((2*i+1)*Ki*Ki+Ki+j*Ki)*WIDTH)-1:((2*i+1)*Ki*Ki+j*Ki)*WIDTH],wr[((2*i*Ki*Ki+Ki+j*Ki)*WIDTH)-1:(2*i*Ki*Ki+j*Ki)*WIDTH]}),
                                     .x(Irp[((j+1)*Ki*WIDTH)-1:(j)*Ki*WIDTH]),
                                     .mult_add_out({reg_out[(2*i+1)*Ki+j],reg_out[2*i*Ki+j]})
                   );
                                   
                 
 end
 end
 if (Wh%2==1)
 for(e=0; e<=Ki-1; e=e+1) begin
 Precessing_Element_N_parallel_dsp  #(.WIDTH(WIDTH), .Ki(Ki))
         pe_array (.clk(clk),
                   .w({0,wr[((((2*((Wh/2)-1)+1)*Ki*Ki+Ki+(Ki-1)*Ki)+Ki+e*Ki)*WIDTH)-1:(((2*((Wh/2)-1)+1)*Ki*Ki+Ki+(Ki-1)*Ki)+e*Ki)*WIDTH]}),
                   .x(Irp[((e+1)*Ki*WIDTH)-1:(e)*Ki*WIDTH]),
                   .mult_add_out(reg_out[(2*(Wh/2-1)+1)*Ki+Ki+e])
                   );
 end
 end
 endgenerate  

genvar m,n,k,p,q,r; 
generate if (Ki>1) begin
for(n=0; n<=Ki*Wh-1; n=n+Ki) begin  
assign reg_out[(n/Ki)*(Ki-1)+Ki*Wh]= reg_out[(n+1)]+reg_out[n];
end
end
endgenerate

generate
if(Ki>2) begin
for(q=0; q<=Wh-1; q=q+1) begin
for(m=2; m<=Ki-1; m=m+1) begin
assign reg_out[(Wh*Ki)+m-1+q*(Ki-1)]= reg_out[m+q*Ki]+reg_out[(Wh*Ki)+m-2+q*(Ki-1)];
end

end
end
endgenerate

generate if (Ki==1)  
for(r=0;r<=Wh-1; r=r+1) begin   
assign adder_tree_out[((r+1)*2*WIDTH)-1:r*2*WIDTH]= (~stall)? reg_out[r]:0 ;  
end
else
for(p=0; p<=Wh-1; p=p+1) begin   
assign adder_tree_out[((p+1)*2*WIDTH)-1:p*2*WIDTH]= (~stall)? reg_out[(Wh*Ki)+Ki-2+(Ki-1)*p]:0 ;  
end
endgenerate

genvar s;
generate
for(s=0; s<=Wh-1; s=s+1) begin   
wire signed [2*WIDTH:0] acc_sum;                       
assign acc_sum =  {PE_array_out_before_quant[((s+1)*2*WIDTH)-1],PE_array_out_before_quant[((s+1)*2*WIDTH)-1:s*2*WIDTH]}+{adder_tree_out[((s+1)*2*WIDTH)-1],adder_tree_out[((s+1)*2*WIDTH)-1:s*2*WIDTH]}  ;

assign PE_array_out_temp[s*2*WIDTH+:2*WIDTH] = (acc_sum[2*WIDTH] != acc_sum[2*WIDTH-1]) ?
                                               (acc_sum[2*WIDTH] ?
                                               {1'b1, {(2*WIDTH-1){1'b0}}} :
                                               {1'b0, {(2*WIDTH-1){1'b1}}}
                                               ):
                                                acc_sum[2*WIDTH-1:0];
end
endgenerate


integer a,b;
always@(posedge clk) begin



PE_array_out_before_quant <= PE_array_out_temp;

if(!reset) begin
for(a=0; a<Wh; a=a+1) begin
PE_array_out_before_quant[a*2*WIDTH+:2*WIDTH]<={{(WIDTH-SHIFT){bias[a*WIDTH+(WIDTH-1)]}},bias[a*WIDTH+:WIDTH],{SHIFT{1'b0}}};
end
data_status=0;
count=0;
end 
else begin
if(ready && ~stall) begin

if(data_status==Ci) begin 
for(b=0; b<Wh; b=b+1) begin
PE_array_out_before_quant[b*2*WIDTH+:2*WIDTH] <={{(WIDTH-SHIFT){bias[b*WIDTH+(WIDTH-1)]}},bias[b*WIDTH+:WIDTH],{SHIFT{1'b0}}}; 
end
data_status=0;
PE_reg_ready=0;
end
else if (data_status==Ci-1 && count==(($clog2 (Ki))+1)) begin  
PE_reg_ready=1;
data_status=data_status+1;
 

end
else if(data_status==Ci-3 && count==(($clog2 (Ki))+1)) begin 
data_status=data_status+1;
end
else if ((data_ready_to_read==1) && (count<(($clog2 (Ki))+1)))begin  
data_status=0;                                    
count=count+1;
end
else if (data_ready_to_read==1 && count==(($clog2 (Ki))+1))begin  
data_status=data_status+1;
PE_reg_ready=0;
end
end
end
end
genvar o,z;
 
////////////////////////////////////ReLU///////////////////////////////////////
 generate if (ReLU==1)
for(o=0; o<Wh; o=o+1) begin 

  assign PE_array_out[(o+1)*WIDTH-1:o*WIDTH]=PE_array_out_before_quant[(o+1)*2*WIDTH-1]? 0 : (PE_array_out_before_quant[(o+1)*2*WIDTH-1:o*2*WIDTH]> {{(WIDTH-SHIFT){1'b0}} ,8'h7f, {SHIFT{1'b0}}}) ? 8'h7f : PE_array_out_before_quant[o*2*WIDTH+SHIFT+WIDTH-1:o*2*WIDTH+SHIFT];

end

else
for(z=0; z<Wh; z=z+1) begin 

assign PE_array_out[(z+1)*WIDTH-1:z*WIDTH]=PE_array_out_before_quant[z*2*WIDTH+15]? (PE_array_out_before_quant[z*2*WIDTH+15:z*2*WIDTH]< {{(WIDTH-SHIFT){1'b1}} ,8'h80, {SHIFT{1'b0}}} ? 8'h80 : {PE_array_out_before_quant[z*2*WIDTH+15],PE_array_out_before_quant[z*2*WIDTH+SHIFT+WIDTH-2:z*2*WIDTH+SHIFT]})
                                            : (PE_array_out_before_quant[z*2*WIDTH+15:z*2*WIDTH]> {{(WIDTH-SHIFT){1'b0}} ,8'h7f, {SHIFT{1'b0}}}) ? 8'h7f : PE_array_out_before_quant[z*2*WIDTH+SHIFT+WIDTH-1:z*2*WIDTH+SHIFT];
end
endgenerate

endmodule
