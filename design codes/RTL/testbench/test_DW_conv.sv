`timescale 1ns / 1ps

module test_DW_conv#(parameter WIDTH=8,
                             parameter SHIFT=3,
                            parameter K1=1,
                            parameter S1=1,
                            parameter Hin1=14,
                            parameter Ci1=10,
                            parameter Hout1=14,
                            parameter Wh1=5,
                            parameter Ni1=10,
                            parameter zeropad1=0,
                            parameter Ci2=1,
                            parameter Hin2=14,
                            parameter Hout2=14,
                            parameter K2=3,
                            parameter S2=1,
                            parameter Wh2=1,
                            parameter Ni2=10,
                            parameter zeropad2=1,
                            parameter K3=1,
                            parameter S3=1,
                            parameter Ci3=10)
                            
    ( );


reg [Hin1*Hin1*WIDTH*Ci1-1:0] Ifmap;
 reg[WIDTH-1:0]temp_data[Ci1-1:0];  
 reg[WIDTH-1:0]temp_weight_layer_1[Ci1-1:0];
 reg[WIDTH-1:0]temp_weight_layer_2[Ci2-1:0]; 
 reg [(K1*K1*WIDTH*Ci1*Ni1)-1:0]all_w_layer_1;
 reg [(K2*K2*WIDTH*Ci2*Ni2)-1:0]all_w_layer_2;
 reg [WIDTH-1:0] all_bias_layer_1[Ni1-1:0];    
 reg [WIDTH-1:0] all_bias_layer_2[Ni2-1:0];
reg [Ni1*WIDTH-1:0] all_bias_layer_1_temp;
reg [Ni2*WIDTH-1:0] all_bias_layer_2_temp;
 reg[($clog2(Hin1))+1:0]shift=0;
 reg signed [($clog2(K1+S1))+1:0]v=0;
 reg[($clog2(K1+S1))+1:0] next_c=0;
 reg signed[($clog2(K1+S1))+1:0] next_i=0;
 reg [($clog2(Hin1))+1:0] shift_ctrl;
 reg [Hin1*Hin1*WIDTH-1:0] shift_out;
 reg [Hin1*Hin1*WIDTH-1:0] ch_selection_mux_out;     
 reg [($clog2(K1+S1))+1:0] circular_shift_ctrl_pre=0;                  
 reg clk;
 reg reset;    
 reg [(K1)*Hin1*WIDTH-1:0] Ifmap_from_data_buffer;
 reg [(K1*K1*Wh1*WIDTH*Ci1)-1:0] w_layer_1_temp;
 reg [Wh1*WIDTH-1:0] bias_layer_1_temp;
 reg [(K1*K1*Wh1*WIDTH*Ci1)-1:0] w_layer_1;
 reg [Wh1*WIDTH-1:0] bias_layer_1;
 wire  ready_sec_layer;
 wire [Hout1*WIDTH*(K2+S2)-1:0] data_out_row_layer_1;
 wire [$clog2 (Ni1):0]filter_sel_act_layer_1;
 wire [(Wh1*WIDTH)-1:0] PE_array_out_reg_layer_1;
 wire PE_reg_ready_layer_1;
 wire [($clog2(K1+S1))+1:0] circular_shift_ctrl;
 wire [$clog2 (Ci1-1):0] ch_sel_layer_1;
 wire [K1*K1*WIDTH-1:0] PE_array_data_1;
 wire [(K1*K1*Wh1*WIDTH)-1:0]weight_1;
 wire [$clog2(K2+S2-1):0] row_count_1;
 wire stall_en_1;
 wire [$clog2(Ci2):0] address_out_layer_1;
 reg [$clog2(Ci3):0] address_out_layer_2=0;
 wire [($clog2(K2+S2))+1:0] circular_shift_ctrl_temp_2;
 reg [(K2*K2*Wh2*WIDTH*Ci2)-1:0] w_layer_2;
 reg [Wh2*WIDTH-1:0] bias_layer_2;
 wire ready_third_layer;
 wire [$clog2 (Ni2):0]filter_sel_layer_2;
 wire [$clog2 (Ni2):0]filter_sel_layer_b_2;
 wire [Hout2*WIDTH*(K3+S3)-1:0] data_out_row_layer_2;
 wire [$clog2(K3+S3):0] row_count_2;
 wire stall_en_2;
 wire [($clog2(K2+S2))+1:0] circular_shift_ctrl_2;
 wire [K2*K2*WIDTH-1:0] PE_array_data_2;
 wire [(K2*K2*Wh2*WIDTH)-1:0] weight_2;
 wire [(Wh2*WIDTH)-1:0] PE_array_out_reg_2;
 wire PE_reg_ready_2;
 
                  DW_conv test_DW_conv (.clk(clk),
                                                      .reset(reset),
                                                      .Ifmap_from_data_buffer(Ifmap_from_data_buffer),
                                                      .w_layer_1(w_layer_1),
                                                      .bias_layer_1(bias_layer_1),
                                                      .ready_sec_layer(ready_sec_layer),
                                                      .data_out_row_layer_1(data_out_row_layer_1),
                                                      .filter_sel_act_layer_1(filter_sel_act_layer_1),
                                                      .PE_array_out_reg_layer_1(PE_array_out_reg_layer_1),
                                                      .PE_reg_ready_layer_1(PE_reg_ready_layer_1),
                                                      .circular_shift_ctrl(circular_shift_ctrl),
                                                      .ch_sel_layer_1(ch_sel_layer_1),
                                                      .PE_array_data_1(PE_array_data_1),
                                                      .weight_1(weight_1),
                                                      .row_count_1(row_count_1),
                                                      .stall_en_1(stall_en_1),
                                                      .address_out_layer_1(address_out_layer_1),
                                                      .address_out_layer_2(address_out_layer_2),
                                                      .circular_shift_ctrl_temp_2(circular_shift_ctrl_temp_2),
                                                      .w_layer_2(w_layer_2),
                                                      .bias_layer_2(bias_layer_2),
                                                      .ready_third_layer(ready_third_layer),
                                                      .filter_sel_layer_2(filter_sel_layer_2),
                                                      .filter_sel_layer_b_2(filter_sel_layer_b_2),
                                                      .data_out_row_layer_2(data_out_row_layer_2),
                                                      .row_count_2(row_count_2),
                                                      .stall_en_2(stall_en_2),
                                                      .PE_array_data_2(PE_array_data_2),
                                                      .weight_2(weight_2),
                                                      .PE_array_out_reg_2(PE_array_out_reg_2),
                                                      .PE_reg_ready_2(PE_reg_ready_2),
                                                      .circular_shift_ctrl_2(circular_shift_ctrl_2));
 
 
 
 
 
 
  integer m,n,o;
  integer p,q,r,s,f,f1;
  integer index, start; 
  integer ain,bin,cin,din; 
  integer rb,ra;
   initial  begin
  clk=0; reset=0; 
  
for(n=0; n<Hin1; n=n+1) begin
for(m=0; m<Hin1; m=m+1) begin
index=n*Hin1+m;
start=index*Ci1;
$readmemh({$sformatf("conv1_input_8_bit_col_%0d_row_%0d.mem", m+1,n+1)},temp_data,0,Ci1-1);
for (o = 0; o < Ci1; o = o + 1) begin
  ////  Ifmap[Hin*Ki*o+n*Hin+m]=temp_data[o];
  ////  $display("Ifmap[%0d] = %h", Hin*Ki*o+n*Hin+m, Ifmap[Hin*Ki*o+n*Hin+m]);
    Ifmap[(Hin1*Hin1*o+n*Hin1+m)*WIDTH+:WIDTH]=temp_data[o];
//    $display("Ifmap_from_data_buffer[%0d] = %h", Hin*Ki*o+n*Hin+m, Ifmap_from_data_buffer[(Hin*Ki*o+n*Hin+m)*WIDTH+:WIDTH]);

end
//    $display("-------------------------");

end
end

////-------------------------------------------------------------------------------------
////-----------------------layer_1_weights----------------------------------------------
////------------------------------------------------------------------------------------
for(s=0; s<Ni1; s=s+1) begin
for(p=0; p<K1; p=p+1) begin
    for(q=0; q<K1; q=q+1) begin
    $readmemh({$sformatf("conv_1_1_8bit_%0d_Row_%0d_Column_%0d.mem",s+1, p+1,q+1)},temp_weight_layer_1,0,Ci1-1);
        for (r = 0; r < Ci1; r = r + 1) begin
        all_w_layer_1[(K1*K1*Ci1*s+K1*K1*r+p*K1+q)*WIDTH+:WIDTH]=temp_weight_layer_1[r];
        end
    end
end
end   

////-------------------------------------------------------------------------------------
////-----------------------layer_2_weights----------------------------------------------
////------------------------------------------------------------------------------------
for(din=0; din<Ni2; din=din+1) begin
for(ain=0; ain<K2; ain=ain+1) begin
    for(bin=0; bin<K2; bin=bin+1) begin
    $readmemh({$sformatf("conv_2_DW_3_3_%0d_Row_%0d_Column_%0d.mem",din+1, ain+1,bin+1)},temp_weight_layer_2,0,Ci2-1);
        for (cin = 0; cin < Ci2; cin = cin + 1) begin
        all_w_layer_2[(K2*K2*Ci2*din+K2*K2*cin+ain*K2+bin)*WIDTH+:WIDTH]=temp_weight_layer_2[cin];
        end
    end
end
end   


$readmemh("conv_1_8bit_bias.mem", all_bias_layer_1); 
$readmemh("conv_2_8bit_bias.mem", all_bias_layer_2);  
#100.2 reset=1;                                                
end  


integer g;  
integer fb, fb1, ra2,rb2;
always@(*) begin
//________________________________________________________________________________________________
//////////////////////////////weight layer 1//////////////////////////////
if(Ni1/Wh1 >= filter_sel_act_layer_1+1) begin
for(f=0; f<K1*K1*Ci1*Wh1; f=f+1) begin
 w_layer_1_temp[f*WIDTH+:WIDTH]=all_w_layer_1[((filter_sel_act_layer_1*K1*K1*Ci1*Wh1)+f)*WIDTH+:WIDTH];
end
end
else
for(f1=0; f1<K1*K1*Ci1*(Ni1%Wh1); f1=f1+1) begin
 w_layer_1_temp[f1*WIDTH+:WIDTH]=all_w_layer_1[((filter_sel_act_layer_1*K1*K1*Ci1*Wh1)+f1)*WIDTH+:WIDTH];
end
//---------------------------------------------------------------------------------------------------
//////////////////////////////weight layer 2//////////////////////////////
if(Ni2/Wh2 >= filter_sel_layer_2+1) begin
for(fb=0; fb<K2*K2*Ci2*Wh2; fb=fb+1) begin
 w_layer_2[fb*WIDTH+:WIDTH]=all_w_layer_2[((filter_sel_layer_2*K2*K2*Ci2*Wh2)+fb)*WIDTH+:WIDTH];
end
end
else
for(fb1=0; fb1<K2*K2*Ci2*(Ni2%Wh2); fb1=fb1+1) begin
 w_layer_2[fb1*WIDTH+:WIDTH]=all_w_layer_2[((filter_sel_layer_2*K2*K2*Ci2*Wh2)+fb1)*WIDTH+:WIDTH];
end
//_______________________________________________________________________________________________________________________________
/////////////////////////////////biases//////////////////////////////////////////////////////////////////
//________________________________________________________________________________________________________________________________
///////////////////////////////bias layer 1////////////////////////////////////////////////////////////
//-------------------------------------------------------------------------------------------------------
for(ra=0; ra<Ni1; ra=ra+1)
all_bias_layer_1_temp[ra*WIDTH+:WIDTH]=all_bias_layer_1[ra];

for(rb=0; rb<Wh1; rb=rb+1) begin
bias_layer_1_temp[rb*WIDTH+:WIDTH]=all_bias_layer_1_temp[(filter_sel_act_layer_1*Wh1+rb)*WIDTH+:WIDTH];
end
//---------------------------------------------------------------------------------
///////////////////////////////bias layer 3////////////////////////////////////////////////////////////
//-------------------------------------------------------------------------------------------------------
for(ra2=0; ra2<Ni2; ra2=ra2+1)
all_bias_layer_2_temp[ra2*WIDTH+:WIDTH]=all_bias_layer_2[ra2];

for(rb2=0; rb2<Wh2; rb2=rb2+1) begin
bias_layer_2[rb2*WIDTH+:WIDTH]=all_bias_layer_2_temp[(filter_sel_layer_b_2*Wh2+rb2)*WIDTH+:WIDTH];
end
end

always #0.1 clk=~clk; 


always@(posedge clk )   begin

if( circular_shift_ctrl != circular_shift_ctrl_pre)begin
v=v+1;
circular_shift_ctrl_pre=circular_shift_ctrl;
if(v==K1+S1) begin
shift=shift+1;
v=0;
end
end
end
always@(*) begin
//_______________________________________________________________________________________________
///////////////////////////input image///////////////////////////////////////////////////
for(g=0; g<=(Hin1*Hin1)-1; g=g+1) begin
 ch_selection_mux_out[g*WIDTH+:WIDTH]=Ifmap[((ch_sel_layer_1*Hin1*Hin1)+g)*WIDTH+:WIDTH];
 end
next_i=circular_shift_ctrl-next_c;
if(next_i<0)
next_i=next_i+(K1+S1);
 shift_ctrl=next_i+(K1+S1)*shift;
 if(shift_ctrl> Hin1-1) begin
 shift_ctrl=0;
 v=-1;
 shift=0;
 next_c=circular_shift_ctrl;
 end
 shift_out= ch_selection_mux_out >>shift_ctrl*Hin1*WIDTH;
Ifmap_from_data_buffer=shift_out[Hin1*K1*WIDTH-1:0];
end
//________________________________________________________________________________
always@(posedge clk) begin
 w_layer_1 <=w_layer_1_temp;
bias_layer_1 <= bias_layer_1_temp;
end  
endmodule
