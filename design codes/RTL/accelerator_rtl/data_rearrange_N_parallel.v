`timescale 1ns / 1ps

module data_rearrange_N_parallel#(parameter S=1,
                                parameter WIDTH=4,
                                parameter Ki=3,
                                parameter Wh=4,
                                parameter Hin=10,
                                parameter Ci=4,
                                parameter Hout=10,
                                parameter zeropad=1,
                                parameter Ni=3,
                                parameter Kout=3,
                                parameter Sout=1,
                                parameter pooling_followed=0,
                                parameter Pkout=2,
                                parameter Psout=2,
                                parameter next_zeropad=1,
                                parameter shortcut_con=0,
                                parameter buffer_num=4)
                                
    (input clk,
    input idle,
    input[(Ki+S)*Hin*WIDTH-1:0] Ifmap_from_data_buffer,
    input ready,
   output reg[$clog2 (Ci-1):0] ch_sel=0,    
    output reg[Ki*Ki*WIDTH-1:0] PE_array_data_ping=0,  
    output reg[Ki*Ki*WIDTH-1:0] PE_array_data_pong,
    output reg data_ready=0,
  output reg[$clog2 ((Ni/Wh)+((Ni%Wh)!=0)):0]filter_sel_pre=0,
  output reg signed[($clog2(Ki+S))+1:0] circular_shift_ctrl=0, 
  output reg signed[($clog2(Ki+S))+1:0] circular_shift_ctrl_temp=0,
  output  stall,
  input first_full,
  input first_full_nxt_pooling,
  input [$clog2(Ki+S-1):0] row_count_pre,
  input [($clog2(Kout+Sout))+1:0] circular_shift_ctrl_nxt,
  input[$clog2(Kout+Sout-1):0] next_pooling_row_count,
  output reg[$clog2(((Hin+2*zeropad-Ki)/S)+1):0] row_count=1,
  output reg new_image=0,
  input [($clog2(Ki+S))+1:0] row_count_finish_pre,
  output reg C1_idle=1,
 output reg [$clog2 (Ni)-1:0] ch_sel_dw=0,
  input new_image_nxt,
  input [$clog2((!pooling_followed&&(!shortcut_con))*(Kout+Sout)+(!pooling_followed&&(shortcut_con))*(buffer_num)+pooling_followed*(Pkout)):0] row_count_stall_nxt

);
 
reg ready_reg;
reg stall_reg;
reg [$clog2(Ki+S):0] state_comp;
reg [$clog2(Kout+Sout):0] state_comp_2;
reg stall_pre=0;
reg stall_next=0;
reg write_ping_pong;
reg [$clog2 (Hout-1):0] first_shift_ctrl_reg=0;
reg [$clog2 (Hout-1):0] first_shift_ctrl_reg_2=0;
reg signed[2:0] up_zeropad=zeropad;
reg signed[2:0] up_zeropad_reg=zeropad;
reg signed[2:0] up_zeropad_reg2=zeropad;
reg signed[2:0] up_zeropad_init=zeropad;
reg signed[2:0] bottom_zeropad=0;
reg signed[2:0] bottom_zeropad_reg=0;
reg signed[2:0] bottom_zeropad_reg2=0;
reg[$clog2(Ki):0] local_row_count=1;
wire [Ki*Wh*Ki*WIDTH-1:0] PE_array_data_temp;
reg col_ctrl=0;
reg col_ctrl_reg=0;
reg [1:0] PE_buffer_status=0;
reg  [$clog2 (Hout-1):0] first_shift_ctrl;
reg signed[($clog2(Ki+S))+1:0] circular_shift_ctrl_reg=0;
reg signed[($clog2(Ki+S))+1:0] circular_shift_ctrl_init=0;
wire [Ki*(Ki+S)*WIDTH-1:0] Ifmap;
wire signed [$clog2 (Hout-1):0] col_sel_aux;
wire [Ki*(Ki)*WIDTH-1:0] Input_to_rearrange_temp;
reg  [Ki*(Ki)*WIDTH-1:0] Input_to_rearrange;
wire [Ki*Ki*WIDTH-1:0] PE_array_data;
wire [$clog2 (Hout-1):0] col_sel;
reg  [$clog2 (Hout-1):0] col_sel_reg;
reg signed [($clog2(Ki+S))+1:0] nxt_reading_new_image;
////////////////////////////////////////////////////////////////////////////////////////////
 always@(posedge clk) begin
 
 
 state_comp= (row_count_pre+1);
                if(state_comp==Ki+S)
                state_comp=0;
if((circular_shift_ctrl==state_comp ) && stall_pre==1) begin 
               stall_pre=0;
               new_image=0;
               end
               
               state_comp_2=0;
 state_comp_2= (((!pooling_followed)*(row_count_stall_nxt+1))+(pooling_followed*(next_pooling_row_count+1)));
                if(state_comp_2==Kout+Sout)
                state_comp_2=0;
            if(circular_shift_ctrl_nxt==state_comp_2 && stall_next==1) begin
               stall_next=0;
               end        
if (idle) begin
first_shift_ctrl=first_shift_ctrl;
ch_sel=ch_sel;
C1_idle = ~C1_idle;
end 
else begin


    if ((first_shift_ctrl== Hout-1)&& (ch_sel== Ci-1)) begin
     C1_idle = ~C1_idle;
    first_shift_ctrl=0;
    ch_sel_dw =ch_sel_dw+1;
    ch_sel=0;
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
                new_image=1;    
             end
         if(row_count==(((Hin+zeropad-Ki)/S)+1) )   
         bottom_zeropad=S-((Hin+zeropad-Ki)%S);
         else if(row_count>((Hin+zeropad-Ki)/S)+1) 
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
             if(row_count==2)  begin
             new_image=0;
      end

       state_comp=(row_count_pre+1);
            if(state_comp==Ki+S)
            state_comp=0;
            if((circular_shift_ctrl!=state_comp ) && (!((new_image==1) && (row_count_finish_pre > Ki-zeropad)))) begin
            stall_pre=1;
            end
        
       nxt_reading_new_image = circular_shift_ctrl_nxt - next_zeropad ;
   if (nxt_reading_new_image <0)
   nxt_reading_new_image = nxt_reading_new_image + Kout + Sout; 
  state_comp_2=(((!pooling_followed)*(row_count_stall_nxt+1))+(pooling_followed*(next_pooling_row_count+1)));
                if(state_comp_2==Kout+Sout)
                state_comp_2=0;
            if((circular_shift_ctrl_nxt!=state_comp_2) && ((((!pooling_followed)*(first_full==1))&& ((!pooling_followed)*!(new_image_nxt && (nxt_reading_new_image ==state_comp_2)))) +(pooling_followed*(first_full_nxt_pooling==1))))begin
               stall_next=1;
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

assign  stall = stall_pre | stall_next;


//____________________________________________________________________________
//////////////////////////////////Col selection//////////////////////////////////////
//_______________________________________________________________________________
assign col_sel_aux = first_shift_ctrl*S - zeropad;
assign col_sel = (col_sel_aux > 0) ? col_sel_aux : 0;
genvar m;
generate
for(m=0; m<=Ki+S-1; m=m+1) begin
assign Ifmap[(m+1)*Ki*WIDTH-1:m*Ki*WIDTH] =Ifmap_from_data_buffer[(m+1)*(Hin)*WIDTH-1:m*(Hin)*WIDTH] >>col_sel_reg*WIDTH;
end
endgenerate


//_________________________________________________________________________________________________
/////////////////////////////////circular shift////////////////////////////////////////////
//__________________________________________________________________________________________________

generate

 if(Ki==3 && S==1)


assign Input_to_rearrange_temp= (circular_shift_ctrl_reg==0)? Ifmap:
              (circular_shift_ctrl_reg==1)? Ifmap[4*Ki*WIDTH-1:Ki*WIDTH]:
              (circular_shift_ctrl_reg==2)? {Ifmap,Ifmap[4*Ki*WIDTH-1:2*Ki*WIDTH]}:
              (circular_shift_ctrl_reg==3)? {Ifmap[2*Ki*WIDTH-1:0],Ifmap[4*Ki*WIDTH-1:3*Ki*WIDTH]}:
              0;
              
else if (Ki==3 && S==2)

assign  Input_to_rearrange_temp =   (circular_shift_ctrl_reg==0) ? Ifmap:                  
                                    (circular_shift_ctrl_reg==1) ? Ifmap[4*Ki*WIDTH-1:Ki*WIDTH]:
                                    (circular_shift_ctrl_reg==2) ? Ifmap[5*Ki*WIDTH-1:2*Ki*WIDTH]:
                                    (circular_shift_ctrl_reg==3) ? {Ifmap[Ki*WIDTH-1:0],Ifmap[5*Ki*WIDTH-1:3*Ki*WIDTH]}:
                                    (circular_shift_ctrl_reg==4) ? {Ifmap[2*Ki*WIDTH-1:0],Ifmap[5*Ki*WIDTH-1:4*Ki*WIDTH]}:
                                    0;
                                    
else if (Ki==1 && S==2)

assign  Input_to_rearrange_temp=   (circular_shift_ctrl_reg==0) ?  Ifmap:
                                   (circular_shift_ctrl_reg==1) ?  Ifmap[2*Ki*WIDTH-1:Ki*WIDTH]:
                                   (circular_shift_ctrl_reg==2) ?  Ifmap[3*Ki*WIDTH-1:2*Ki*WIDTH]:
                                   0;

 else if (Ki==1 && S==1)
 
 assign  Input_to_rearrange_temp=   (circular_shift_ctrl_reg==0) ?  Ifmap:
                                    (circular_shift_ctrl_reg==1) ?  Ifmap[2*Ki*WIDTH-1:Ki*WIDTH]:
                                    0;                     
endgenerate


//________________________________________________________________________________________________
/////////////////////////////Zero-Padding//////////////////////////////////
//_______________________________________________________________________________________________

zero_padding  #(.WIDTH(WIDTH),
                .Ki(Ki),
                .Wh(Wh),
                .S(S),
                .Hout(Hout),
                .zeropad(zeropad))
zero_padding_ins(.Input_to_rearrange(Input_to_rearrange),
                 .first_shift_ctrl_reg_2(first_shift_ctrl_reg_2),
                 .up_zeropad_reg2(up_zeropad_reg2),
                 .bottom_zeropad_reg2(bottom_zeropad_reg2),
                 .PE_array_data(PE_array_data));

//////////////////////////////////////////////////////////////////////////////////////
always@(posedge clk)  begin
Input_to_rearrange <= Input_to_rearrange_temp;
 ready_reg <=ready;
 stall_reg <= stall;
 first_shift_ctrl_reg<=first_shift_ctrl;
 first_shift_ctrl_reg_2<= first_shift_ctrl_reg;
circular_shift_ctrl_reg<=circular_shift_ctrl; 
col_ctrl_reg <= col_ctrl;
up_zeropad_reg <=up_zeropad;
up_zeropad_reg2 <= up_zeropad_reg;
bottom_zeropad_reg <=bottom_zeropad;
bottom_zeropad_reg2 <= bottom_zeropad_reg;
col_sel_reg <= col_sel;

if(ready_reg && ~stall_reg) begin
write_ping_pong=write_ping_pong+1;

    if(PE_buffer_status==2'b10) begin
    data_ready=1;
    PE_buffer_status=2'b10;
    end
    else
    PE_buffer_status=PE_buffer_status+1;

//_____________________________________________________________________________________
////////////////////////PE ping pong buffer//////////////////////////////////////////
//_________________________________________________________________________________________
    if((write_ping_pong==0)&&(PE_buffer_status==2'b10))
    PE_array_data_ping<=PE_array_data;
    else if ((write_ping_pong==1)&&(PE_buffer_status==2'b10))
    PE_array_data_pong<=PE_array_data;

end

end

endmodule
////////////////////////////////////////////////////////////////////////
module zero_padding#(parameter WIDTH=4,
                                parameter Ki=3,
                                parameter Wh=4,
                                parameter S=1,
                                parameter Hout=10,
                                parameter zeropad=1
                                )(input [Ki*(Ki)*WIDTH-1:0] Input_to_rearrange,
                                input [$clog2 (Hout-1):0] first_shift_ctrl_reg_2,
                                input [2:0] up_zeropad_reg2,
                                input [2:0] bottom_zeropad_reg2,
                                output reg [Ki*Ki*WIDTH-1:0] PE_array_data);
reg [Ki*(Ki)*WIDTH-1:0] zeropad_data;
reg [Ki*(Ki)*WIDTH-1:0] zeropad_data_up;
reg [Ki*(Ki)*WIDTH-1:0] zeropad_data_bottom;


integer p;
always@(*) begin
for(p=0; p<Ki; p=p+1) begin

case (zeropad - first_shift_ctrl_reg_2*S) 
 1:  zeropad_data[p*(Ki)*WIDTH+:(Ki)*WIDTH]={Input_to_rearrange[p*Ki*WIDTH+:Ki*WIDTH],{WIDTH{1'b0}}};
 2:  zeropad_data[p*(Ki)*WIDTH+:(Ki)*WIDTH]={Input_to_rearrange[p*Ki*WIDTH+:Ki*WIDTH],{2*WIDTH{1'b0}}};
 default : zeropad_data[p*(Ki)*WIDTH+:(Ki)*WIDTH]=Input_to_rearrange[p*Ki*WIDTH+:Ki*WIDTH];
endcase
end
zeropad_data_up= zeropad_data << up_zeropad_reg2*(Ki)*WIDTH;
zeropad_data_bottom= zeropad_data_up << bottom_zeropad_reg2*(Ki)*WIDTH;
PE_array_data= zeropad_data_bottom >> bottom_zeropad_reg2*(Ki)*WIDTH;

end
endmodule