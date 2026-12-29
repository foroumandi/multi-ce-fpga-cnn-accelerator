`timescale 1ns / 1ps

module shortcut_add#(parameter WIDTH=4,
                     parameter Hin=10,
                     parameter Ci=3,
                     parameter buffer_num=4,
                     parameter Kout=1,
                     parameter Sout=1,
                     parameter next_zeropad=0,
                     parameter identity_followed=0,
                     parameter out_buf_num=5,
                     parameter gap_followed=0)
                    (input clk,
                     input[buffer_num*Hin*WIDTH-1:0] x1,
                     input[Hin*WIDTH-1:0] x2,
                     input ready_in_shortcut,
                     input ready_in_main,
                     input[$clog2(Ci):0] address_out,
                     input[$clog2(Ci):0] address_out_2,
                     output reg [$clog2 (Ci-1):0] in_channel=0,
                     output [Hin*WIDTH*(Kout+Sout)-1:0] data_out_row,
                     output [Hin*WIDTH*(out_buf_num)-1:0] data_out_row_2,
                     output reg[$clog2(Kout+Sout):0] row_count=0,
                     output reg[$clog2(out_buf_num):0] row_count_2=0,
                     output reg ready_out=0
                    );

 reg ready_in_reg;
 reg [$clog2 (buffer_num-1):0] row_sel=0;
 reg  [$clog2 (buffer_num-1):0] row_sel_reg;
 reg [$clog2 (Ci-1):0] in_channel_reg=0;
 reg[((out_buf_num)*Hin)-1:0] write_to_buffer_2=0;
 wire ready_in = ready_in_shortcut & ready_in_main;
 wire [Hin*WIDTH-1:0] result;
 wire [Hin*WIDTH-1:0] result_ReLU_Q;
 reg [Hin*WIDTH-1:0] x1_sel;
 reg [Hin*WIDTH-1:0] x2_sel;
 reg [$clog2((Hin*Hin*Ci)+ Ci):0] count_ready_out=0;
 reg [$clog2 (Ci):0] out_channel=0;
 reg[((Kout+Sout)*Hin)-1:0] write_to_buffer=0;
 
 
 always@(posedge clk)   begin
 in_channel_reg <= in_channel;
 out_channel <= in_channel_reg;
 row_sel_reg <= row_sel;
 ready_in_reg <= ready_in;
 
 if(gap_followed==1 && ready_out==1)
 count_ready_out= count_ready_out+1;
 if (count_ready_out==( Hin* Hin * Ci) + Ci)  begin
 count_ready_out=0;
 ready_out =0;
 end
 
 if(ready_in==1)
 in_channel=in_channel+1;
 if(in_channel==Ci) begin
  in_channel=0;
  row_sel=row_sel+1;
 end
 if(row_sel==buffer_num)
 row_sel=0;
 if(out_channel==Ci-1)begin
    row_count=row_count+1;
    row_count_2=row_count_2+1;
    if(row_count==Kout-next_zeropad || row_count==2*Hin)
    ready_out=1;
    if(row_count==Kout+Sout)  
        row_count=0;
        
    if(row_count_2==out_buf_num)  
        row_count_2=0;    
   end 
   x1_sel = x1>>row_sel_reg*Hin*WIDTH;
   x2_sel = x2;
       
 end
 
 genvar i;
 generate
 for(i=0; i<Hin; i=i+1) begin
 assign result[(i+1)*WIDTH-1:i*WIDTH]= x1_sel[(i+1)*WIDTH-1:i*WIDTH] + x2_sel[(i+1)*WIDTH-1:i*WIDTH];

 end
 endgenerate
 
 always@(posedge clk)  begin
write_to_buffer=0;
write_to_buffer_2=0;
if(ready_in_reg==1) begin
write_to_buffer[row_count*Hin+:Hin]={Hin{1'b1}};
write_to_buffer_2[row_count_2*Hin+:Hin]={Hin{1'b1}};
end 
end 
 
 ////////////////////////////////////////////////////////////////////////////////////////
 //****************************ReLU and overflow check*********************************
 //////////////////////////////////////////////////////////////////////////////////////
 genvar j;
 
 generate
 for(j=0; j<Hin; j=j+1)  begin
 assign result_ReLU_Q [(j+1)*WIDTH-1:j*WIDTH]= result[j*WIDTH+(WIDTH-1)] ? ((x1_sel[j*WIDTH+(WIDTH-1)]==0) && (x2_sel[j*WIDTH+(WIDTH-1)]==0))? 8'h7f : 0
                        :((x1_sel[j*WIDTH+(WIDTH-1)]==1) && (x2_sel[j*WIDTH+(WIDTH-1)]==1)) ? 0: result[(j+1)*WIDTH-1:j*WIDTH] ;
 end
 endgenerate
 ////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
 
 generate if (identity_followed==0)
 row_buffer #(.WIDTH(WIDTH),
               .Ni(Ci),
               .Ki(Kout), 
               .S(Sout),
               .Hout(Hin))
   row_buffer_ins_add(.clk(clk),
                  .address_in(out_channel),
                  .address_out(address_out), 
                  .data_in(result_ReLU_Q),
                  .write(write_to_buffer), 
                  .data_out_row(data_out_row)); 
                  
else

 row_buffer #(.WIDTH(WIDTH),
               .Ni(Ci),
               .Ki(Kout), 
               .S(Sout),
               .Hout(Hin))
   row_buffer_ins_add1(.clk(clk),
                  .address_in(out_channel),
                  .address_out(address_out), 
                  .data_in(result_ReLU_Q),
                  .write(write_to_buffer), 
                  .data_out_row(data_out_row));
                  
                  
  row_buffer #(.WIDTH(WIDTH),
               .Ni(Ci),
               .Ki(out_buf_num),
               .S(0),
               .Hout(Hin))
   row_buffer_ins_add2(.clk(clk),
                  .address_in(out_channel),
                  .address_out(address_out_2), 
                  .data_in(result_ReLU_Q),
                  .write(write_to_buffer_2), 
                  .data_out_row(data_out_row_2));
  
endgenerate                                 
endmodule
