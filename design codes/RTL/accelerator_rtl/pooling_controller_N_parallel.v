`timescale 1ns / 1ps

module pooling_controller_N_parallel#(parameter WIDTH=4,
                           parameter Ci=3,
                           parameter Pk=2,
                           parameter Ps=2,
                           parameter Hin=5,
                           parameter Hout=3,
                           parameter Kout=3,
                           parameter Sout=1,
                           parameter next_zeropad=1)
                         (input clk, 
                          input [Pk*Hin*WIDTH-1:0] input_from_buffer, 
                          input ready_in,
                          input stall,
                          output reg [$clog2 (Ci-1):0] in_channel=0,
                          output reg[$clog2(Kout+Sout):0] row_count=0,
                          output reg ready_out=0,
                          output [Hout*WIDTH*(Kout+Sout)-1:0] data_out_row,
                          input[$clog2(Ci):0] address_out,
                          output reg first_full=0);


wire [Pk*Hin*WIDTH-1:0] shifted_input_temp;
reg [Pk*Hin*WIDTH-1:0] shifted_input;
reg ready_in_reg;
reg stall_reg;
reg [$clog2 (Ci-1):0] in_channel_reg=0;
wire [(Pk*Pk*Hout)*WIDTH-1:0] input_to_pooling;
reg [$clog2 (Pk):0] in_row_sel=0;
reg [$clog2 (Pk):0] in_row_sel_reg=0;
reg [$clog2 (Ci-1):0] out_channel=0;
reg[((Kout+Sout)*Hout)-1:0] write_to_buffer=0;
reg ping_pong=0;
wire [Hout*WIDTH-1:0] pooling_out;

always@(posedge clk)  begin
  in_row_sel_reg <= in_row_sel;
  in_channel_reg <= in_channel;
  out_channel <= in_channel_reg;
  ready_in_reg <= ready_in;
  stall_reg <= stall;
  
  
  if(ready_in && ~stall) begin
 in_channel=in_channel+1;
  end

    if(out_channel==Ci-1)begin
    row_count=row_count+1;
        if(row_count==Kout-next_zeropad)
        ready_out=1;
        if(row_count==Kout+Sout) begin
        row_count=0;
        first_full=1;
        end
      
end  
  
  if(in_channel==Ci) begin
  in_channel=0;
  in_row_sel=in_row_sel+Ps;
  end
  
   if(in_row_sel>=Pk)
    in_row_sel=in_row_sel-Pk;
end
 
 generate
  if(Pk==3 && Ps==2) 
  
 assign shifted_input_temp = (in_row_sel_reg==0)? input_from_buffer:
                        (in_row_sel_reg==1)? {input_from_buffer[Hin*WIDTH-1:0],input_from_buffer[3*Hin*WIDTH-1:Hin*WIDTH]}:
                        (in_row_sel_reg==2)? {input_from_buffer[2*Hin*WIDTH-1:0],input_from_buffer[3*Hin*WIDTH-1:2*Hin*WIDTH]}:
                   
 0; 
 
 else
  assign shifted_input_temp=input_from_buffer;
  
  endgenerate
 genvar i,j;
 generate
 for(j=0; j<Hout; j=j+1) begin
 for(i=0; i<Pk; i=i+1) begin
 assign input_to_pooling[(i*Pk+j*Pk*Pk)*WIDTH+:WIDTH*Pk] = shifted_input[i*Hin*WIDTH+:Hin*WIDTH]>>j*Ps*WIDTH;
 end
 end
 endgenerate
  
 genvar k; 
 generate 
 for(k=0; k<Hout; k=k+1) begin
 comp_tree #(.WIDTH(WIDTH), .Pk(Pk))
           comp_tree_ins(.pooling_in(input_to_pooling[k*WIDTH*Pk*Pk+:Pk*Pk*WIDTH]),
                         .pooling_out(pooling_out[k*WIDTH+:WIDTH]));
 
 end                        
 endgenerate
 
always@(posedge clk)  begin
shifted_input <= shifted_input_temp;
write_to_buffer=0;
if(ready_in_reg && ~stall_reg)
write_to_buffer[row_count*Hout+:Hout]={Hout{1'b1}};

end    

row_buffer #(.WIDTH(WIDTH),
               .Ni(Ci),
               .Ki(Kout),
               .S(Sout),
               .Hout(Hout))
   row_buffer_ins(.clk(clk),
                  .address_in(out_channel),
                  .address_out(address_out), 
                  .data_in(pooling_out),
                  .write(write_to_buffer), 
                  .data_out_row(data_out_row)); 
                  

endmodule
