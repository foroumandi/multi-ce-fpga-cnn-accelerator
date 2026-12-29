`timescale 1ns / 1ps

module CCM_N_parallel_dsp_pre_monitoring#(parameter WIDTH=8,
                 parameter SHIFT=3, // Fw+Fx-Fy
                 parameter Wh=2,
                 parameter Ki=3,
                 parameter Kout=3,
                 parameter Sout=1,
                 parameter S=1,
                 parameter Hin=12,
                 parameter Ci=3,
                 parameter Hout=12,
                 parameter Ni=64,
                 parameter zeropad=1,
                 parameter next_zeropad=1,
                 parameter pooling_followed=0,
                 parameter Pkout=2,
                 parameter Psout=2,
                 parameter ReLU=1,
                 parameter shortcut_con=0,
                 parameter buffer_num=4,
                 parameter last_main=0
                 )
                 (input clk,
                  input reset,
                  input [(Ki+S)*Hin*WIDTH-1:0] Ifmap_from_data_buffer,
                  input [(Ki*Ki*Wh*WIDTH*Ci)-1:0]wr,
                  input[Wh*WIDTH-1:0] bias,
                  input ready_in,
                  output reg ready_out=0,
                 output [$clog2 (Ci-1):0] ch_sel,
                 output [$clog2 (Ni)-1:0] ch_sel_dw,
                 output [Hout*WIDTH*((!pooling_followed&&(!shortcut_con))*(Kout+Sout)+(!pooling_followed&&(shortcut_con))*(buffer_num)+pooling_followed*(Pkout))-1:0] data_out_row,
                 output reg [$clog2 ((Ni/Wh)+((Ni%Wh)!=0)):0]filter_sel=0,
                 output reg [$clog2 ((Ni/Wh)+((Ni%Wh)!=0)):0]filter_sel_b,
                 output [($clog2(Ki+S))+1:0] circular_shift_ctrl,
                 input[$clog2(Ni):0] address_out,
                 output stall_en,
                 input [$clog2(Ki+S-1):0] row_count_pre,
                 input [($clog2(Kout+Sout))+1:0] circular_shift_ctrl_nxt,
                 input [$clog2(Kout+Sout-1):0] next_pooling_row_count,
                 input first_full_nxt_pooling,
                 output [(Wh*WIDTH)-1:0] PE_array_out_reg,
                 output PE_reg_ready,
                 output reg[Ki*Ki*WIDTH-1:0] PE_array_data,
                 output  reg [(Ki*Ki*Wh*WIDTH)-1:0]weight,
                 output reg [$clog2((!pooling_followed&&(!shortcut_con))*(Kout+Sout)+(!pooling_followed&&(shortcut_con))*(buffer_num)+pooling_followed*(Pkout)):0] row_count=0,
                 output new_image,
                 output [$clog2(((Hin+2*zeropad-Ki)/S)+1):0] row_count_finish,
                 input [($clog2(Ki+S))+1:0] row_count_finish_pre,
                 output [($clog2(Ki+S))+1:0] circular_shift_ctrl_temp

    );
    
 
reg [$clog2 (Ci-1):0] ch_sel_reg_1;
reg [$clog2 ((Ni/Wh)+((Ni%Wh)!=0)):0]filter_sel_1;
reg [$clog2 ((Ni/Wh)+((Ni%Wh)!=0)):0]filter_sel_2;
reg [$clog2 ((Ni/Wh)+((Ni%Wh)!=0)):0]filter_sel_3;
reg [$clog2 ((Ni/Wh)+((Ni%Wh)!=0)):0]filter_sel_4;
reg [$clog2 ((Ni/Wh)+((Ni%Wh)!=0)):0]filter_sel_5;
wire [Ki*Wh*Ki*WIDTH-1:0] PE_array_data_ping;
wire [Ki*Wh*Ki*WIDTH-1:0] PE_array_data_pong;
reg read_ping_pong;
wire PE_data_ready_to_read;
wire [$clog2 ((Ni/Wh)+((Ni%Wh)!=0)):0]filter_sel_pre;
wire PE_data_ready_to_read_temp;
reg[$clog2 (Hout):0] col_count=0;
reg[WIDTH-1:0] data_to_data_buffer;
reg idle;
reg [$clog2 (Ci-1):0] ch_sel_reg_4;
reg [$clog2 (Ci-1):0] ch_sel_reg_3;
reg [$clog2 (Ci-1):0] ch_sel_reg_2;
reg[Hout-1:0] write_temp;
reg[$clog2 (((Ni/Wh)+((Ni%Wh)!=0))+1):0] ch_sel_count=1;
reg row_count_increase;
reg[((!pooling_followed&&(!shortcut_con))*(Kout+Sout)+(!pooling_followed&&(shortcut_con))*(buffer_num)+pooling_followed*(Pkout))*Hout-1:0] write_to_buffer;
reg[$clog2 (((Hout/Wh)+((Hout%Wh)!=0))):0] i=0;
reg [$clog2(Wh):0] j=-1;
reg [$clog2 (Ni):0] out_ch_sel=-1;
reg [$clog2((!pooling_followed)*(Kout+Sout)+pooling_followed*(Pkout)):0] row_count_aux=0;
reg[$clog2 (Ni+1):0]row_sel_start_count=0;
reg start_count_ch_sel=0;
reg ready_in_reg;
reg pooling_cycle_count=0;
reg [$clog2 (Ni):0] pooling_cycle=0;
reg first_full=0;
reg[($clog2 (Ki))+2:0] stall_reg;
reg first_ready_out=0;
reg[($clog2 (Pkout)):0] count_pooling_ready=0;
reg [$clog2 (Psout):0] row_count_aux_2=0;
reg [(Wh*WIDTH)-1:0] PE_array_out_temp;
reg start_write=0;
wire [(Ki*Ki*Wh*WIDTH)-1:0] weight_temp;
wire C1_idle;

         DPU_pre_monitoring #(.S(S),
                                   .WIDTH(WIDTH),
                                   .Ki(Ki),
                                   .Wh(Wh),
                                   .Hin(Hin),
                                   .Ci(Ci),
                                   .Hout(Hout),
                                   .Ni(Ni),
                                   .zeropad(zeropad),
                                   .Kout(Kout),
                                   .Sout(Sout),
                                   .pooling_followed(pooling_followed),
                                   .Pkout(Pkout),
                                   .Psout(Psout),
                                   .shortcut_con(shortcut_con),
                                   .buffer_num(buffer_num))
                                        data_rearrange_parallel_ins(.clk(clk), 
                                                                    .Ifmap_from_data_buffer(Ifmap_from_data_buffer),
                                                                    .ready(ready_in),
                                                                    .PE_array_data_ping(PE_array_data_ping),
                                                                    .PE_array_data_pong(PE_array_data_pong),
                                                                    .data_ready(PE_data_ready_to_read),
                                                                    .idle(idle),
                                                                    .next_pooling_row_count(next_pooling_row_count),
                                                                    .ch_sel(ch_sel),
                                                                    .ch_sel_dw(ch_sel_dw),
                                                                    .filter_sel_pre(filter_sel_pre),
                                                                    .circular_shift_ctrl(circular_shift_ctrl),
                                                                    .circular_shift_ctrl_temp(circular_shift_ctrl_temp),
                                                                    .C1_idle(C1_idle),
                                                                   .stall(stall_en),
                                                                   .first_full(first_full),
                                                                   .first_full_nxt_pooling(first_full_nxt_pooling),
                                                                   .row_count_pre(row_count_pre),
                                                                   .circular_shift_ctrl_nxt(circular_shift_ctrl_nxt),
                                                                   .new_image(new_image),
                                                                   .row_count(row_count_finish),
                                                                   .row_count_finish_pre(row_count_finish_pre),
                                                                   .row_count_stall_nxt(row_count)  );
 

integer m;
always @(posedge clk) begin
stall_reg[0]<=stall_en;

for(m=1; m<($clog2 (Ki))+2; m=m+1) begin
stall_reg[m]<=stall_reg[m-1];
end

ready_in_reg <=ready_in;


if(ready_in && ~stall_en) begin
ch_sel_reg_1 <= ch_sel;

ch_sel_reg_2 <= ch_sel_reg_1;
ch_sel_reg_3 <=ch_sel_reg_2;
ch_sel_reg_4 <= ch_sel_reg_3;
filter_sel_1 <= filter_sel_pre;
filter_sel_2 <= filter_sel_1;
filter_sel <= filter_sel_2;
filter_sel_3 <= filter_sel;
filter_sel_4 <= filter_sel_3;
filter_sel_5 <= filter_sel_4;
filter_sel_b <= filter_sel_5;
//________________________________________________________________________________________
////////////////////////////Idle control///////////////////////////////////////////////
//__________________________________________________________________________________________
///////////////////////////////////////////////////////////////////

if(((ch_sel==Ci-1)&&!(Ci==1))|| ((C1_idle==1)&&(Ci==1)))
idle=1;
else                  
idle=0;
end
/////////////////////////////////////////////////////////////////////////
if(ready_in && ~stall_reg[0]) begin
    if (PE_data_ready_to_read==1) begin
    read_ping_pong=read_ping_pong+1;

    end
end
end
always@(*) begin

if ((PE_data_ready_to_read==1)&&(read_ping_pong==0))                                                                   
PE_array_data = PE_array_data_ping;
else if ((PE_data_ready_to_read==1)&&(read_ping_pong==1))                               
PE_array_data = PE_array_data_pong;     
else
PE_array_data= 32'hxxxxxxxx; 

end                                        
                 
 PE_Array_N_parallel_dsp #(.WIDTH(WIDTH),
            .SHIFT(SHIFT),
            .Wh(Wh),
            .Ki(Ki),
            .Ci(Ci),
            .ReLU(ReLU)) 
     PE_Array_N_parallel_dsp_ins(.clk(clk),
            .reset(reset),
            .Irp(PE_array_data),
            .wr(weight),
            .bias(bias),
            .data_ready_to_read(PE_data_ready_to_read),
            .PE_array_out(PE_array_out_reg),
            .PE_reg_ready(PE_reg_ready),
            .ready(ready_in_reg),
            .stall(stall_reg[($clog2 (Ki))+1]));
 
genvar h,g;                                            
generate
 for(g=0; g<Wh; g=g+1) begin
 for(h=0; h<=(Ki*Ki)-1; h=h+1) begin
 assign weight_temp[(g*Ki*Ki+h)*WIDTH+:WIDTH]=wr[((g*Ki*Ki*Ci+(ch_sel_reg_3*Ki*Ki))+h)*WIDTH+:WIDTH];
 end
 end
 endgenerate          

always@(posedge clk) begin
weight <= weight_temp;
if(new_image)
count_pooling_ready=0;

if(pooling_cycle_count)
pooling_cycle=pooling_cycle+1;
if(pooling_cycle==Ni) begin
pooling_cycle_count=0;
pooling_cycle=0;
ready_out=0;
end

if(start_write)  begin
j=j+1;
    if(j==Wh)
    j=-1; 
    if(row_count_increase)  begin
    row_count_increase=0;
    row_count=row_count+1;
                 if(last_main==1)
                  row_count=0;
                else if(pooling_followed==0 && shortcut_con==0)begin
                if(row_count>=(Kout+Sout))
                row_count=0;
                end
                else if(pooling_followed==0 && shortcut_con==1)begin
                if(row_count==buffer_num)
                row_count=0;
                end
                else if(pooling_followed==1) begin
                if(row_count>=Pkout)
                row_count=0;
           end
    row_count_aux=row_count_aux+1; 
         if(row_count_aux==1) begin 
         row_sel_start_count=row_sel_start_count+1;
       
              row_count_aux_2=row_count_aux_2+1; 

              if(row_count==Kout+Sout-1)
              first_full=1;
             if(last_main==1) begin
              ready_out=1;
              pooling_cycle_count=1;
              end
             
             else if(pooling_followed==0 && shortcut_con==0) begin
                     if(row_count==Kout-next_zeropad) 
                      ready_out=1;
                end
                
               else if(pooling_followed==0 && shortcut_con==1) begin
                     if(row_count==buffer_num-1) 
                      ready_out=1;
                end
                   
               else if(pooling_followed==1) begin
                 
                      if(count_pooling_ready < Pkout-1)
                      count_pooling_ready= count_pooling_ready+1;
                      else if(count_pooling_ready == Pkout-1) begin
                      first_ready_out=1;
                      row_count_aux_2=0;
                      count_pooling_ready=Pkout;
                      end
                 
                      if(((Pkout==Psout) &&(row_count==0)) || ((!(Pkout==Psout)) && (((row_count_aux_2==Psout)&&(count_pooling_ready==Pkout)) || (first_ready_out==1))) ) begin
                      ready_out=1;
                      pooling_cycle_count=1;
                   end
       end

  row_sel_start_count=0;       
   
             row_count_aux=0;
             first_ready_out=0;
             
             if (row_count_aux_2==Psout)
             row_count_aux_2=0;
             end              
    end 
      
write_to_buffer[row_count*Hout+col_count]=1'b1;
data_to_data_buffer =PE_array_out_temp[j*WIDTH+:WIDTH];
   
out_ch_sel =out_ch_sel+1;
   
    if(out_ch_sel==ch_sel_count*Wh) begin
    start_write=0;
    write_to_buffer=0;
    col_count =col_count+1; 
    if(col_count==Hout) begin
    ch_sel_count=ch_sel_count+1;
    col_count=0;
    end
    if(ch_sel_count==((Ni/Wh)+((Ni%Wh)!=0))+1) begin
    ch_sel_count=1;
    row_count_increase=1;
    end
    out_ch_sel=(ch_sel_count-1)*Wh-1;
   end
   
end


 if(PE_reg_ready && ~stall_reg[($clog2 (Ki))+2]) begin 
 
PE_array_out_temp <= PE_array_out_reg;
start_write=1;


end

end 



generate 
if(last_main==1) 
row_buffer_N_parallel #(.WIDTH(WIDTH),
               .Ni(Ni),
               .Ki(1),
               .S(0),
               .Hout(Hout))
   row_buffer_ins(.clk(clk),
                  .address_in(out_ch_sel),
                  .address_out(address_out),  
                  .data_in(data_to_data_buffer),
                  .write(write_to_buffer), 
                  .data_out_row(data_out_row));
                  
else if(pooling_followed==0 && shortcut_con==0)
  row_buffer_N_parallel #(.WIDTH(WIDTH),
               .Ni(Ni),
               .Ki(Kout),
               .S(Sout),
               .Hout(Hout))
   row_buffer_ins(.clk(clk),
                  .address_in(out_ch_sel),
                  .address_out(address_out),  
                  .data_in(data_to_data_buffer),
                  .write(write_to_buffer), 
                  .data_out_row(data_out_row)); 
                  
 else if (pooling_followed==0 && shortcut_con==1)
  row_buffer_N_parallel #(.WIDTH(WIDTH),
               .Ni(Ni),
               .Ki(buffer_num),
               .S(0),
               .Hout(Hout))
   row_buffer_ins(.clk(clk),
                  .address_in(out_ch_sel),
                  .address_out(address_out),  
                  .data_in(data_to_data_buffer),
                  .write(write_to_buffer), 
                  .data_out_row(data_out_row));                  
 else
 pooling_buffer_N_parallel #(.WIDTH(WIDTH),
                  .Ni(Ni),
                  .Pk(Pkout),
                  .Ps(Psout),
                  .Hout(Hout))
    input_pooling_buffer (.clk(clk),
                         .address_in(out_ch_sel),
                         .address_out(address_out), 
                         .data_in(data_to_data_buffer),
                         .write(write_to_buffer), 
                        .data_out_row(data_out_row));                             
 endgenerate               
endmodule
