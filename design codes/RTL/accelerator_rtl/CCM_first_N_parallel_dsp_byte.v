`timescale 1ns / 1ps

module CCM_first_N_parallel_dsp_byte#(parameter WIDTH=8,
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
                 parameter pooling_followed=0, //Is the layer followed by pooling  1:YES, 0:NO
                 parameter Pkout=2, //Pk value of the next pooling if present
                 parameter Psout=2,
                 parameter ReLU=1, //Is the layer followed by ReLU 1:YES, 0:NO
                 parameter shortcut_con=0,// Is the layer a shortcut connection convolutional layer
                 parameter buffer_num=5 ) //R_extra
                 (input clk,
                 input reset,
                 input [Ki*Hin*WIDTH-1:0] Ifmap_from_data_buffer,
                 input [(Ki*Ki*Wh*WIDTH*Ci)-1:0]wr,
                 input[Wh*WIDTH-1:0] bias,
                 output reg ready_out=0,
                 output [$clog2 (Ci-1):0] ch_sel,
                 output [$clog2 (Ni)-1:0] ch_sel_dw,
                 output [Hout*WIDTH*((!pooling_followed&&(!shortcut_con))*(Kout+Sout)+(!pooling_followed&&(shortcut_con))*(buffer_num)+pooling_followed*(Pkout))-1:0] data_out_row,
                 output reg [$clog2 ((Ni/Wh)+((Ni%Wh)!=0)):0]filter_sel=0,
                 output reg  [$clog2 ((Ni/Wh)+((Ni%Wh)!=0)):0]filter_sel_1,
                 input[$clog2(Ni):0] address_out,
                 output signed[($clog2(Ki+S))+1:0] circular_shift_ctrl,
                 output reg first_full=0,
                 input new_image_nxt,
                 output [(Wh*WIDTH)-1:0] PE_array_out_reg,
                 output PE_reg_ready,
                 output stall_en,
                 input [($clog2(Kout+Sout))+1:0] circular_shift_ctrl_nxt,
                 input [$clog2(Kout+Sout-1):0] next_pooling_row_count,
                 input first_full_nxt_pooling,
                 output reg[Ki*Ki*WIDTH-1:0] PE_array_data,
                 output reg [(Ki*Ki*Wh*WIDTH)-1:0]weight,
                 output reg [$clog2((!pooling_followed&&(!shortcut_con))*(Kout+Sout)+(!pooling_followed&&(shortcut_con))*(buffer_num)+pooling_followed*(Pkout)):0] row_count=0,
                 output  [$clog2(((Hin+2*zeropad-Ki)/S)+1):0] row_count_finish
    );
    
wire [Ki*Wh*Ki*WIDTH-1:0] PE_array_data_ping;
wire [Ki*Wh*Ki*WIDTH-1:0] PE_array_data_pong;
reg read_ping_pong; 
reg [$clog2 (Ci-1):0] ch_sel_reg_1;
wire PE_data_ready_to_read;
reg idle;
reg [$clog2 (Ci-1):0] ch_sel_reg_2;
reg [$clog2 (Ci-1):0] ch_sel_reg_3;
wire [$clog2 ((Ni/Wh)+((Ni%Wh)!=0)):0]filter_sel_pre;
reg [(Wh*WIDTH)-1:0] PE_array_out_temp;
reg [(Wh*WIDTH)-1:0] PE_array_out_temp_2;
reg [$clog2(Wh):0] j=-1;
reg first_ready_out=0;
reg pooling_cycle_count=0;
reg [$clog2 (Ni):0] pooling_cycle=0;
reg[WIDTH-1:0] data_to_data_buffer;
reg[($clog2 (Pkout)):0] count_pooling_ready=0;
reg [$clog2((!pooling_followed)*(Kout+Sout)+pooling_followed*(Pkout)):0] row_count_aux=0;
reg[$clog2 (Ni+1):0]row_sel_start_count=0;
reg start_count_ch_sel=0;
reg [$clog2 (Ni)-1:0] out_ch_sel=-1;
reg start_write_buffer=0;
reg start_write_reg=0;
reg write_progress=0;
reg [1:0] byte_sel;
reg[$clog2 (Hout):0] col_count=0;
reg[$clog2 (((Ni/Wh)+((Ni%Wh)!=0))+1):0] ch_sel_count=1;
reg[((!pooling_followed&&(!shortcut_con))*(Kout+Sout)+(!pooling_followed&&(shortcut_con))*(buffer_num)+pooling_followed*(Pkout))*Hout-1:0] write_to_buffer;
reg row_count_increase;
reg [($clog2 (Ki))+2:0] stall_reg;
reg [$clog2 (Psout):0] row_count_aux_2=0;
reg ping_pong_w=0;
reg [$clog2 (((!pooling_followed&&(!shortcut_con))*(Kout+Sout)+(!pooling_followed&&(shortcut_con))*(buffer_num)+pooling_followed*(Pkout))*Hout+Hout):0] bit_selector;
wire [(Ki*Ki*Wh*WIDTH)-1:0] weight_temp;
wire C1_idle;

data_rearrange_first_N_parallel #(.S(S),
                                   .WIDTH(WIDTH),
                                   .Ki(Ki),
                                   .Wh(Wh),
                                   .Hin(Hin),
                                   .Ci(Ci),
                                   .Hout(Hout),
                                   .Kout(Kout),
                                   .Sout(Sout),
                                   .Ni(Ni),
                                   .zeropad(zeropad),
                                   .pooling_followed(pooling_followed),
                                   .Pkout(Pkout),
                                   .Psout(Psout),
                                   .next_zeropad(next_zeropad),
                                   .shortcut_con(shortcut_con),
                                   .buffer_num(buffer_num))
                             data_rearrange_first_layer_ins(.clk(clk),
                                                             .Ifmap(Ifmap_from_data_buffer),
                                                             .reset(reset),
                                                              .PE_array_data_ping(PE_array_data_ping),
                                                              .PE_array_data_pong(PE_array_data_pong),
                                                               .data_ready(PE_data_ready_to_read),
                                                               .idle(idle),
                                                                .ch_sel(ch_sel),
                                                                 .ready(1),
                                                                  .next_pooling_row_count(next_pooling_row_count),
                                                                  .first_full_nxt_pooling(first_full_nxt_pooling),
                                                                    .filter_sel_pre(filter_sel_pre),
                                                                    .circular_shift_ctrl(circular_shift_ctrl),
                                                                   .stall(stall_en),
                                                                   .ch_sel_dw(ch_sel_dw),
                                                                   .C1_idle(C1_idle),
                                                                   .new_image_nxt(new_image_nxt),
                                                                   .first_full(first_full),
                                                                   .circular_shift_ctrl_nxt(circular_shift_ctrl_nxt),
                                                                   .row_count(row_count_finish),
                                                                   .row_count_stall_nxt(row_count)
                                                                   );

integer m;
always @(posedge clk) begin
stall_reg[0]<=stall_en;

for(m=1; m<($clog2 (Ki))+2; m=m+1) begin
stall_reg[m]<=stall_reg[m-1];
end

if(~stall_en) begin
ch_sel_reg_1 <= ch_sel;
ch_sel_reg_2<= ch_sel_reg_1;
ch_sel_reg_3 <=ch_sel_reg_2;

filter_sel_1 <= filter_sel_pre;
filter_sel <= filter_sel_1;
//________________________________________________________________________________________
////////////////////////////Idle control///////////////////////////////////////////////
//__________________________________________________________________________________________
if(((ch_sel==Ci-1)&&!(Ci==1))|| ((C1_idle==1)&&(Ci==1)))
idle=1;
else                  
idle=0;
////////////////////////////////////////////////////////////////////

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
            .ready(1));
     
genvar h,g;                                            
generate
 for(g=0; g<Wh; g=g+1) begin
 for(h=0; h<=(Ki*Ki)-1; h=h+1) begin
 assign weight_temp[(g*Ki*Ki+h)*WIDTH+:WIDTH]=wr[((g*Ki*Ki*Ci+(ch_sel_reg_1*Ki*Ki))+h)*WIDTH+:WIDTH];
 end
 end
 endgenerate           

always@(posedge clk) begin
weight <= weight_temp;
if(reset==0) begin
ready_out=0;
out_ch_sel=-1;
row_count=0;
col_count=0;
j=-1;
row_count_aux=0;
row_sel_start_count=0;
start_count_ch_sel=0;
ch_sel_count=1;
first_full=0;
pooling_cycle_count=0;
pooling_cycle=0;
count_pooling_ready=0;
row_count_aux_2=0;
first_ready_out=0;
end
else begin

if(pooling_cycle_count)
pooling_cycle=pooling_cycle+1;
if(pooling_cycle==Ni) begin
pooling_cycle_count=0;
pooling_cycle=0;
ready_out=0;
end


PE_array_out_temp <= PE_array_out_temp_2;

if(start_write_buffer)  begin
j=j+1;
    if(j==Wh)  begin
     if(write_progress)
     j=0;
     else  begin
     j=-1; 
     end
    end
    if(row_count_increase)  begin
    row_count_increase=0;
    row_count=row_count+1;
         if(pooling_followed==0 && shortcut_con==0)begin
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

              if(row_count==0)
              first_full=1;
             
             if(pooling_followed==0 && shortcut_con==0) begin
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
byte_sel= row_count*Hout+col_count;      
bit_selector = row_count*Hout+col_count;
write_to_buffer[bit_selector >> 2] = 1'b1;
data_to_data_buffer =PE_array_out_temp[j*WIDTH+:WIDTH];


out_ch_sel =out_ch_sel+1;
   
    if(out_ch_sel==ch_sel_count*Wh) begin
    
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
   
    
      if(write_progress) begin
    write_progress=0;
byte_sel= (row_count_increase+row_count)*Hout+col_count;      
bit_selector = (row_count_increase+row_count)*Hout+col_count;
write_to_buffer[bit_selector >> 2] = 1'b1;
     out_ch_sel=(ch_sel_count-1)*Wh;
    end
    else  begin
    start_write_buffer=0;
     out_ch_sel=(ch_sel_count-1)*Wh-1;
    end
   end
   
end


if (start_write_reg)  begin
start_write_buffer=1;
start_write_reg=0;
end

 if(PE_reg_ready && ~stall_reg[($clog2 (Ki))+2]) begin 
PE_array_out_temp_2 <= PE_array_out_reg;
start_write_reg=1;
if (start_write_buffer)
write_progress=1;

end


end


end 




generate 
if(pooling_followed==0 && shortcut_con==0)
  row_buffer_N_parallel_byte #(.WIDTH(4*WIDTH),
               .Ni(Ni),
               .Ki(Kout),
               .S(Sout),
               .Hout(Hout))
   row_buffer_ins(.clk(clk),
                  .address_in(out_ch_sel),
                  .address_out(address_out), 
                  .data_in(data_to_data_buffer),
                  .write(write_to_buffer),
                  .byte_sel(byte_sel), 
                  .data_out_row(data_out_row)); 
                  
 else if (pooling_followed==0 && shortcut_con==1)
  row_buffer_N_parallel_byte #(.WIDTH(4*WIDTH),
               .Ni(Ni),
               .Ki(buffer_num),
               .S(0),
               .Hout(Hout))
   row_buffer_ins(.clk(clk),
                  .address_in(out_ch_sel),
                  .address_out(address_out), 
                  .data_in(data_to_data_buffer),
                  .write(write_to_buffer), 
                  .byte_sel(byte_sel),
                  .data_out_row(data_out_row));                   
 else
 pooling_buffer_N_parallel_byte #(.WIDTH(4*WIDTH),
                  .Ni(Ni),
                  .Pk(Pkout),
                  .Ps(Psout),
                  .Hout(Hout))
    input_pooling_buffer (.clk(clk),
                         .address_in(out_ch_sel),
                         .address_out(address_out), 
                         .data_in(data_to_data_buffer),
                         .write(write_to_buffer), 
                         .byte_sel(byte_sel),
                        .data_out_row(data_out_row));                             
 endgenerate                 
              
endmodule
