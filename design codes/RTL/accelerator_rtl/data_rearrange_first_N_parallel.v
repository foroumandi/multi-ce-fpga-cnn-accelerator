`timescale 1ns / 1ps

module data_rearrange_first_N_parallel#(parameter S=4,
                                parameter WIDTH=8,
                                parameter Ki=11,
                                parameter Wh=4,
                                parameter Hin=113,
                                parameter Ci=3,
                                parameter Hout=55,
                                parameter zeropad=0,
                                parameter Ni=3,
                                parameter Kout=3,
                                parameter Sout=1,
                                parameter pooling_followed=1,
                                parameter Pkout=3,
                                parameter Psout=2,
                                parameter shortcut_con=0,
                                parameter next_zeropad=1,
                                parameter buffer_num=4)
 (input clk,
  input idle,
  input reset,
  input[Ki*Hin*WIDTH-1:0] Ifmap,
  output reg[$clog2 (Ci-1):0] ch_sel=0,   
  input ready,
  output reg[Ki*Ki*WIDTH-1:0] PE_array_data_ping=0,  
  output reg[Ki*Ki*WIDTH-1:0] PE_array_data_pong,
  output reg data_ready=0,
  output reg[$clog2 ((Ni/Wh)+((Ni%Wh)!=0)):0]filter_sel_pre=0,
  output reg signed[($clog2(Ki+S))+1:0] circular_shift_ctrl=0, 
  output reg stall_nxt=0,
  output stall,
  input first_full ,
  input first_full_nxt_pooling,
  input [($clog2(Kout+Sout))+1:0] circular_shift_ctrl_nxt,
  input[$clog2(Pkout+Psout-1):0] next_pooling_row_count,
  output reg[$clog2(((Hin+2*zeropad-Ki)/S)+1):0] row_count=1,
  input new_image_nxt,
  output reg C1_idle=1,
  output reg [$clog2 (Ni)-1:0] ch_sel_dw=0,
  input [$clog2((!pooling_followed&&(!shortcut_con))*(Kout+Sout)+(!pooling_followed&&(shortcut_con))*(buffer_num)+pooling_followed*(Pkout)):0] row_count_stall_nxt
   );

reg write_ping_pong;
reg signed[2:0] up_zeropad=zeropad;
reg signed[2:0] up_zeropad_init=zeropad;
reg signed[2:0] bottom_zeropad=0;
reg[$clog2(Ki):0] local_row_count=1;
reg signed [$clog2 (Hout-1):0] first_shift_ctrl;
reg col_ctrl=0;
reg PE_buffer_status=0;
reg [Ki*(Ki)*WIDTH-1:0] zeropad_data;
wire [Ki*(Ki)*WIDTH-1:0] Input_to_rearrange;
reg [Ki*Ki*WIDTH-1:0] PE_array_data;
wire [$clog2 (Hout-1):0] col_sel;
reg signed[($clog2(Ki+S))+1:0] circular_shift_ctrl_init=0; 
reg signed[($clog2(Ki+S))+1:0] circular_shift_ctrl_temp=0; 
reg  [$clog2(Kout+Sout):0] state_comp_2;
reg [Ki*(Ki)*WIDTH-1:0] zeropad_data_2;
reg signed [($clog2(Ki+S))+1:0] nxt_reading_new_image;


 always@(posedge clk) begin
 
if(reset==0) begin
ch_sel=0;
first_shift_ctrl=0;
circular_shift_ctrl_temp=0;
circular_shift_ctrl_init=0;
col_ctrl=0;
local_row_count=1;
up_zeropad_init=zeropad;
up_zeropad=zeropad;
bottom_zeropad=0;
row_count=1;
stall_nxt=0;
circular_shift_ctrl=0;
filter_sel_pre=0;
end    
else begin
 
 
 
 
 state_comp_2= (((!pooling_followed)*(row_count_stall_nxt+1))+(pooling_followed*(next_pooling_row_count+1)));
                if(state_comp_2==Kout+Sout)
                state_comp_2=0;
            if(circular_shift_ctrl_nxt==state_comp_2 && stall_nxt==1) begin
               stall_nxt=0;
               end 
          
if (idle) begin
first_shift_ctrl=first_shift_ctrl;
ch_sel=ch_sel;
C1_idle = ~C1_idle;
end 

else begin

  if ((first_shift_ctrl==(Hout-1))&& (ch_sel==Ci-1)) begin
    C1_idle = ~C1_idle;
    first_shift_ctrl=0;
    ch_sel=0;
    ch_sel_dw =ch_sel_dw+1;
    col_ctrl=0;
    circular_shift_ctrl_temp=circular_shift_ctrl;
    circular_shift_ctrl=S-up_zeropad; 
        if(circular_shift_ctrl<0) begin 
        circular_shift_ctrl=0;
        end
    circular_shift_ctrl=circular_shift_ctrl+circular_shift_ctrl_temp;  
     if(ch_sel_dw==Ni)
        ch_sel_dw=0;
        
         if(circular_shift_ctrl>=Ki+S) begin
            circular_shift_ctrl=circular_shift_ctrl-(Ki+S);
        end   
    up_zeropad=up_zeropad-S;
    if(up_zeropad<0)
    up_zeropad=0;
    
   
    
    if(filter_sel_pre==((Ni/Wh)+((Ni%Wh)!=0))-1)begin  
        if(row_count==Hout) begin
        row_count=0;
        bottom_zeropad=0;
        up_zeropad=zeropad;
        circular_shift_ctrl=circular_shift_ctrl+Ki-zeropad-S;
         if(circular_shift_ctrl>=Ki+S)
            circular_shift_ctrl=circular_shift_ctrl-(Ki+S);
//        finish=1;
        end
    if(row_count==(((Hin+zeropad-Ki)/S)+2) )   
    bottom_zeropad=S-((Hin+zeropad-Ki)%S);
    else if(row_count>((Hin+zeropad-Ki)/S)+2) 
    bottom_zeropad=bottom_zeropad+S;
    end


   
    if(local_row_count==1 )begin
    local_row_count=0;
    filter_sel_pre=filter_sel_pre+1;


        if (filter_sel_pre==((Ni/Wh)+((Ni%Wh)!=0))) begin
        filter_sel_pre=0;
        up_zeropad_init=up_zeropad;
        
        circular_shift_ctrl_init=circular_shift_ctrl;
        row_count=row_count+1; 

   nxt_reading_new_image = circular_shift_ctrl_nxt - next_zeropad ;
   if (nxt_reading_new_image <0)
   nxt_reading_new_image = nxt_reading_new_image + Kout + Sout; 
  state_comp_2=(((!pooling_followed)*(row_count_stall_nxt+1))+(pooling_followed*(next_pooling_row_count+1)));
                if(state_comp_2==Kout+Sout)
                state_comp_2=0;
            if((circular_shift_ctrl_nxt!=state_comp_2) && ((((!pooling_followed)*(first_full==1))&& ((!pooling_followed)*!(new_image_nxt && (nxt_reading_new_image ==state_comp_2)))) +(pooling_followed*(first_full_nxt_pooling==1))))begin
               stall_nxt=1;
               end  
   
        end
        
        up_zeropad= up_zeropad_init;
      circular_shift_ctrl=  circular_shift_ctrl_init;
     
        end

    local_row_count=local_row_count+1; 
    end

    else if(ch_sel==Ci-1 && ready) begin
    C1_idle = ~C1_idle;
    first_shift_ctrl =first_shift_ctrl+1;
    ch_sel=0;
    col_ctrl=0;
    end

 else if(ready && ~stall) begin
 ch_sel = ch_sel+1;
 end
 end
end
end

assign stall= stall_nxt;
//____________________________________________________________________________
//////////////////////////////////Col selection//////////////////////////////////////
//_______________________________________________________________________________
assign col_sel = (first_shift_ctrl*S - zeropad) > 0 ? (first_shift_ctrl*S - zeropad) : 0;
genvar m;
generate
for(m=0; m<=Ki-1; m=m+1) begin
assign Input_to_rearrange[(m+1)*Ki*WIDTH-1:m*Ki*WIDTH] =Ifmap[(m+1)*(Hin)*WIDTH-1:m*(Hin)*WIDTH] >>col_sel*WIDTH;
end
endgenerate

////________________________________________________________________________________________________
/////////////////////////////Zero-Padding//////////////////////////////////
//_______________________________________________________________________________________________

integer p;
always@(*) begin
for(p=0; p<Ki; p=p+1) begin

case (zeropad - first_shift_ctrl*S) 
 0:  zeropad_data[p*(Ki)*WIDTH+:(Ki)*WIDTH]=Input_to_rearrange[p*Ki*WIDTH+:Ki*WIDTH];
 1:  zeropad_data[p*(Ki)*WIDTH+:(Ki)*WIDTH]={Input_to_rearrange[p*Ki*WIDTH+:Ki*WIDTH],{WIDTH{1'b0}}};
 2:  zeropad_data[p*(Ki)*WIDTH+:(Ki)*WIDTH]={Input_to_rearrange[p*Ki*WIDTH+:Ki*WIDTH],{2*WIDTH{1'b0}}};
 default : zeropad_data[p*(Ki)*WIDTH+:(Ki)*WIDTH]=Input_to_rearrange[p*Ki*WIDTH+:Ki*WIDTH];
endcase
end
zeropad_data_2= zeropad_data << up_zeropad*(Ki)*WIDTH;
PE_array_data= zeropad_data_2 >> bottom_zeropad*(Ki)*WIDTH;
end


always@(posedge clk)  begin
if(reset==0) begin
data_ready=0;
PE_buffer_status=0;
end
else begin
if(~stall) begin
write_ping_pong=write_ping_pong+1;

if(PE_buffer_status==1) begin
data_ready=1;
PE_buffer_status=1;
end
else
PE_buffer_status=PE_buffer_status+1;

//_____________________________________________________________________________________
////////////////////////PE ping pong buffer//////////////////////////////////////////
//_________________________________________________________________________________________
if(write_ping_pong==1)
PE_array_data_ping<=PE_array_data;
else
PE_array_data_pong<=PE_array_data;

end
end
end   
endmodule     

