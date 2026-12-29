`timescale 1ns / 1ps

module test_shortcut_connection#(parameter WIDTH=8,
                            parameter SHIFT=3, // Fw+Fx-Fy
                            parameter K1=1,
                            parameter S1=2,
                            parameter Hin1=14,
                            parameter Ci1=10,
                            parameter Hout1=7,
                            parameter Wh1=4,
                            parameter Ni1=10,
                            parameter zeropad1=0,
                            parameter K2=3,
                            parameter S2=1,
                            parameter Hin2=7,
                            parameter Ci2=10,
                            parameter Hout2=7,
                            parameter Wh2=4,
                            parameter Ni2=10,
                            parameter zeropad2=1,
                            parameter K3=1,
                            parameter S3=1,
                            parameter Hin3=7,
                            parameter Ci3=10,
                            parameter Hout3=7,
                            parameter Wh3=7,
                            parameter Ni3=20,
                            parameter zeropad3=0,
                            parameter Ks1=1,
                            parameter Ss1=2,
                            parameter Hins1=14,
                            parameter Cis1=10,
                            parameter Houts1=7,
                            parameter Whs1=7,
                            parameter Nis1=20,
                            parameter zeropads1=0,
                            parameter buffer_num_s1=5,
                            parameter out_buf_num_add1=5,
                            parameter K4=1,
                            parameter S4=1)(

    );
 reg [Hin1*Hin1*WIDTH*Ci1-1:0] Ifmap;
 reg[WIDTH-1:0]temp_data[Ci1-1:0];  
 reg[WIDTH-1:0]temp_weight_layer_1[Ci1-1:0];
 reg [(K1*K1*WIDTH*Ci1*Ni1)-1:0]all_w_layer_1;
 reg [WIDTH-1:0] all_bias_layer_1[Ni1-1:0];    
 reg [Ni1*WIDTH-1:0] all_bias_layer_1_temp;
 reg[WIDTH-1:0]temp_weight_layer_2[Ci2-1:0];
 reg [(K2*K2*WIDTH*Ci2*Ni2)-1:0]all_w_layer_2;
 reg [WIDTH-1:0] all_bias_layer_2[Ni2-1:0];    
 reg [Ni2*WIDTH-1:0] all_bias_layer_2_temp;
 reg[WIDTH-1:0]temp_weight_layer_3[Ci3-1:0];
 reg [(K3*K3*WIDTH*Ci3*Ni3)-1:0]all_w_layer_3;
 reg [WIDTH-1:0] all_bias_layer_3[Ni3-1:0];    
 reg [Ni3*WIDTH-1:0] all_bias_layer_3_temp;
 reg[WIDTH-1:0]temp_weight_layer_s1[Cis1-1:0];
 reg [(Ks1*Ks1*WIDTH*Cis1*Nis1)-1:0]all_w_layer_s1;
 reg [WIDTH-1:0] all_bias_layer_s1[Nis1-1:0];    
 reg [Nis1*WIDTH-1:0] all_bias_layer_s1_temp;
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
 wire [$clog2(((Hin1+2*zeropad1-K1)/S1)+1):0] row_count_finish_1;
 wire stall_en_1;
 wire [$clog2(Ci2):0] address_out_layer_1;
 reg [(K2*K2*Wh2*WIDTH*Ci2)-1:0] w_layer_2;
 reg [Wh2*WIDTH-1:0] bias_layer_2;
 wire [$clog2(Ni2):0] address_out_layer_2;
 wire [$clog2 (Ni2):0]filter_sel_layer_2;
 wire [Hout2*WIDTH*(K3+S3)-1:0] data_out_row_layer_2;
 wire [$clog2(K3+S3-1):0] row_count_2;
 wire stall_en_2;
 wire new_image_2;
 wire [K2*K2*WIDTH-1:0] PE_array_data_2;
 wire [(K2*K2*Wh2*WIDTH)-1:0]weight_2;
 wire [(Wh2*WIDTH)-1:0] PE_array_out_reg_layer_2;
 wire PE_reg_ready_layer_2;
 wire ready_third_layer;
 reg [(K3*K3*Wh3*WIDTH*Ci3)-1:0] w_layer_3;
 reg [Wh3*WIDTH-1:0] bias_layer_3;
 wire ready_4th_layer;
 wire [$clog2 (Ni3):0]filter_sel_layer_3;
 wire [Hout3*WIDTH*(1)-1:0] data_out_row_layer_3;
 wire [$clog2(Ni3):0] address_out_layer_3;
 wire [$clog2(K4+S4-1):0] row_count_3;
 wire stall_en_3;
 wire new_image_3;
 wire [($clog2(K3+S3))+1:0] circular_shift_ctrl_3;
 wire [K3*K3*WIDTH-1:0] PE_array_data_3;
 wire [(K3*K3*Wh3*WIDTH)-1:0]weight_3;
 wire [(Wh3*WIDTH)-1:0] PE_array_out_reg_layer_3;
 wire PE_reg_ready_layer_3;
 reg [(Ks1*Ks1*Whs1*WIDTH*Cis1)-1:0] w_layer_s1;
 reg [Whs1*WIDTH-1:0] bias_layer_s1;
 wire ready_short1_layer;
 wire [Houts1*WIDTH*buffer_num_s1-1:0] data_out_row_layer_s1;
 wire [$clog2 (Nis1):0]filter_sel_act_layer_s1;
 wire [(Whs1*WIDTH)-1:0] PE_array_out_reg_layer_s1;
 wire PE_reg_ready_layer_s1;
 wire [$clog2(buffer_num_s1-1):0] row_count_s1;
 wire stall_en_s1;
 wire [Houts1*WIDTH*(K4+S4)-1:0] data_out_row_layer_add1;
 wire [$clog2(K4+S4-1):0] row_count_add1;
 wire ready_out_add1;
 reg [$clog2(Nis1):0] address_out_layer_add1=0;
 reg [$clog2(Nis1):0] address_out_2_layer_add1=0;
 wire [Houts1*WIDTH*(out_buf_num_add1)-1:0] data_out_row_2_layer_add1;
 wire [$clog2(out_buf_num_add1-1):0] row_count_2_add1;
 
 shortcut_connection test_shortcut_connection(.clk(clk),
                                                      .reset(reset),
                                                      .Ifmap_from_data_buffer(Ifmap_from_data_buffer),
                                                      .w_layer_1(w_layer_1),
                                                      .w_layer_s1(w_layer_s1),
                                                      .bias_layer_s1(bias_layer_s1),
                                                      .ready_short1_layer(ready_short1_layer),
                                                      .data_out_row_layer_s1(data_out_row_layer_s1),
                                                      .filter_sel_act_layer_s1(filter_sel_act_layer_s1),
                                                      .PE_array_out_reg_layer_s1(PE_array_out_reg_layer_s1),
                                                      .PE_reg_ready_layer_s1(PE_reg_ready_layer_s1),
                                                      .row_count_s1(row_count_s1),
                                                      .stall_en_s1(stall_en_s1),
                                                      .data_out_row_layer_add1(data_out_row_layer_add1),
                                                      .row_count_add1(row_count_add1),
                                                      .ready_out_add1(ready_out_add1),
                                                      .address_out_layer_add1(address_out_layer_add1),
                                                      .address_out_2_layer_add1(address_out_2_layer_add1),
                                                      .data_out_row_2_layer_add1(data_out_row_2_layer_add1),
                                                      .row_count_2_add1(row_count_2_add1),
                                                      .w_layer_3(w_layer_3),
                                                      .bias_layer_3(bias_layer_3),
                                                      .ready_4th_layer(ready_4th_layer),
                                                      .filter_sel_layer_3(filter_sel_layer_3),
                                                      .data_out_row_layer_3(data_out_row_layer_3),
                                                      .address_out_layer_3(address_out_layer_3),
                                                      .row_count_3(row_count_3),
                                                      .stall_en_3(stall_en_3),
                                                      .new_image_3(new_image_3),
                                                      .circular_shift_ctrl_3(circular_shift_ctrl_3),
                                                      .PE_array_data_3(PE_array_data_3),
                                                      .weight_3(weight_3),
                                                      .PE_array_out_reg_layer_3(PE_array_out_reg_layer_3),
                                                      .PE_reg_ready_layer_3(PE_reg_ready_layer_3),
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
                                                      .address_out_layer_1(address_out_layer_1),
                                                      .row_count_1(row_count_1),
                                                      .row_count_finish_1(row_count_finish_1),
                                                      .stall_en_1(stall_en_1),
                                                      .address_out_layer_2(address_out_layer_2),
                                                      .w_layer_2(w_layer_2),
                                                      .bias_layer_2(bias_layer_2),
                                                      .filter_sel_layer_2(filter_sel_layer_2),
                                                      .data_out_row_layer_2(data_out_row_layer_2),
                                                      .stall_en_2(stall_en_2),
                                                      .new_image_2(new_image_2),
                                                      .PE_array_data_2(PE_array_data_2),
                                                      .weight_2(weight_2),
                                                      .PE_array_out_reg_layer_2(PE_array_out_reg_layer_2),
                                                      .PE_reg_ready_layer_2(PE_reg_ready_layer_2),
                                                      .row_count_2(row_count_2),
                                                      .ready_third_layer(ready_third_layer)
 );
 
 integer m,n,o;
  integer p,q,r,s,f,f1,pin,qin,rin,sin;
  integer index, start; 
  integer rb,ra,sc2,pc2,qc2,rc2,sc3,pc3,qc3,rc3;
   initial  begin
  clk=0; reset=0; 
  
for(n=0; n<Hin1; n=n+1) begin
for(m=0; m<Hin1; m=m+1) begin
index=n*Hin1+m;
start=index*Ci1;
$readmemh({$sformatf("conv1_input_8_bit_col_%0d_row_%0d.mem", m+1,n+1)},temp_data,0,Ci1-1);
for (o = 0; o < Ci1; o = o + 1) begin
    Ifmap[(Hin1*Hin1*o+n*Hin1+m)*WIDTH+:WIDTH]=temp_data[o];

end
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

 


$readmemh("conv_1_8bit_bias.mem", all_bias_layer_1); 

////-------------------------------------------------------------------------------------
////-----------------------layer_2_weights----------------------------------------------
////------------------------------------------------------------------------------------
for(sc2=0; sc2<Ni2; sc2=sc2+1) begin
for(pc2=0; pc2<K2; pc2=pc2+1) begin
    for(qc2=0; qc2<K2; qc2=qc2+1) begin
    $readmemh({$sformatf("conv_2_8bit_%0d_Row_%0d_Column_%0d.mem",sc2+1, pc2+1,qc2+1)},temp_weight_layer_2,0,Ci2-1);
        for (rc2 = 0; rc2 < Ci2; rc2 = rc2 + 1) begin
        all_w_layer_2[(K2*K2*Ci2*sc2+K2*K2*rc2+pc2*K2+qc2)*WIDTH+:WIDTH]=temp_weight_layer_2[rc2];
        end
    end
end
end   

 


$readmemh("conv_2_8bit_bias.mem", all_bias_layer_2); 

////-------------------------------------------------------------------------------------
////-----------------------layer_3_weights----------------------------------------------
////------------------------------------------------------------------------------------
for(sc3=0; sc3<Ni3; sc3=sc3+1) begin
for(pc3=0; pc3<K3; pc3=pc3+1) begin
    for(qc3=0; qc3<K3; qc3=qc3+1) begin
    $readmemh({$sformatf("conv_3_1_1_8bit_%0d_Row_%0d_Column_%0d.mem",sc3+1, pc3+1,qc3+1)},temp_weight_layer_3,0,Ci3-1);
        for (rc3 = 0; rc3 < Ci3; rc3 = rc3 + 1) begin
        all_w_layer_3[(K3*K3*Ci3*sc3+K3*K3*rc3+pc3*K3+qc3)*WIDTH+:WIDTH]=temp_weight_layer_3[rc3];
        end
    end
end
end   

 


$readmemh("conv_3_8bit_bias.mem", all_bias_layer_3); 

////-------------------------------------------------------------------------------------
////-----------------------layer_shortcut_1_weights----------------------------------------------
////------------------------------------------------------------------------------------
for(sin=0; sin<Nis1; sin=sin+1) begin
for(pin=0; pin<Ks1; pin=pin+1) begin
    for(qin=0; qin<Ks1; qin=qin+1) begin
    $readmemh({$sformatf("conv_3_1_1_8bit_%0d_Row_%0d_Column_%0d.mem",sin+1, pin+1,qin+1)},temp_weight_layer_s1,0,Cis1-1);
        for (rin = 0; rin < Cis1; rin = rin + 1) begin
        all_w_layer_s1[(Ks1*Ks1*Cis1*sin+Ks1*Ks1*rin+pin*Ks1+qin)*WIDTH+:WIDTH]=temp_weight_layer_s1[rin];
        end
    end
end
end

$readmemh("conv_3_8bit_bias.mem", all_bias_layer_s1);


#100.2 reset=1;                                                
end  


integer g;  
integer fs1,f1s1,ras1,rbs1,fc2,f1c2,rac2,rbc2,fc3,f1c3,rac3,rbc3;
always@(*) begin
//________________________________________________________________________________________________
//////////////////////////////weight layer 1//////////////////////////////
if(Ni1/Wh1 >= filter_sel_act_layer_1+1) begin
for(f=0; f<K1*K1*Ci1*Wh1; f=f+1) begin
 w_layer_1[f*WIDTH+:WIDTH]=all_w_layer_1[((filter_sel_act_layer_1*K1*K1*Ci1*Wh1)+f)*WIDTH+:WIDTH];
end
end
else
for(f1=0; f1<K1*K1*Ci1*(Ni1%Wh1); f1=f1+1) begin
 w_layer_1[f1*WIDTH+:WIDTH]=all_w_layer_1[((filter_sel_act_layer_1*K1*K1*Ci1*Wh1)+f1)*WIDTH+:WIDTH];
end
//________________________________________________________________________________________________
//////////////////////////////weight layer 2//////////////////////////////
if(Ni2/Wh2 >= filter_sel_layer_2+1) begin
for(fc2=0; fc2<K2*K2*Ci2*Wh2; fc2=fc2+1) begin
 w_layer_2[fc2*WIDTH+:WIDTH]=all_w_layer_2[((filter_sel_layer_2*K2*K2*Ci2*Wh2)+fc2)*WIDTH+:WIDTH];
end
end
else
for(f1c2=0; f1c2<K2*K2*Ci2*(Ni2%Wh2); f1c2=f1c2+1) begin
 w_layer_2[f1c2*WIDTH+:WIDTH]=all_w_layer_2[((filter_sel_layer_2*K2*K2*Ci2*Wh2)+f1c2)*WIDTH+:WIDTH];
end
//________________________________________________________________________________________________
//////////////////////////////weight layer 3//////////////////////////////
if(Ni3/Wh3 >= filter_sel_layer_3+1) begin
for(fc3=0; fc3<K3*K3*Ci3*Wh3; fc3=fc3+1) begin
 w_layer_3[fc3*WIDTH+:WIDTH]=all_w_layer_3[((filter_sel_layer_3*K3*K3*Ci3*Wh3)+fc3)*WIDTH+:WIDTH];
end
end
else
for(f1c3=0; f1c3<K3*K3*Ci3*(Ni3%Wh3); f1c3=f1c3+1) begin
 w_layer_3[f1c3*WIDTH+:WIDTH]=all_w_layer_3[((filter_sel_layer_3*K3*K3*Ci3*Wh3)+f1c3)*WIDTH+:WIDTH];
end
//________________________________________________________________________________________________
//////////////////////////////weight layer shortcut_1//////////////////////////////
if(Nis1/Whs1 >= filter_sel_act_layer_s1+1) begin
for(fs1=0; fs1<Ks1*Ks1*Cis1*Whs1; fs1=fs1+1) begin
 w_layer_s1[fs1*WIDTH+:WIDTH]=all_w_layer_s1[((filter_sel_act_layer_s1*Ks1*Ks1*Cis1*Whs1)+fs1)*WIDTH+:WIDTH];
end
end
else
for(f1s1=0; f1s1<Ks1*Ks1*Cis1*(Nis1%Whs1); f1s1=f1s1+1) begin
 w_layer_s1[f1s1*WIDTH+:WIDTH]=all_w_layer_s1[((filter_sel_act_layer_s1*Ks1*Ks1*Cis1*Whs1)+f1s1)*WIDTH+:WIDTH];
end
//_______________________________________________________________________________________________________________________________
/////////////////////////////////biases//////////////////////////////////////////////////////////////////
//________________________________________________________________________________________________________________________________
///////////////////////////////bias layer 1////////////////////////////////////////////////////////////
//-------------------------------------------------------------------------------------------------------
for(ra=0; ra<Ni1; ra=ra+1)
all_bias_layer_1_temp[ra*WIDTH+:WIDTH]=all_bias_layer_1[ra];

for(rb=0; rb<Wh1; rb=rb+1) begin
bias_layer_1[rb*WIDTH+:WIDTH]=all_bias_layer_1_temp[(filter_sel_act_layer_1*Wh1+rb)*WIDTH+:WIDTH];
end
//________________________________________________________________________________________________________________________________
///////////////////////////////bias layer 2////////////////////////////////////////////////////////////
//-------------------------------------------------------------------------------------------------------
for(rac2=0; rac2<Ni2; rac2=rac2+1)
all_bias_layer_2_temp[rac2*WIDTH+:WIDTH]=all_bias_layer_2[rac2];

for(rbc2=0; rbc2<Wh2; rbc2=rbc2+1) begin
bias_layer_2[rbc2*WIDTH+:WIDTH]=all_bias_layer_2_temp[(filter_sel_layer_2*Wh2+rbc2)*WIDTH+:WIDTH];
end

//________________________________________________________________________________________________________________________________
///////////////////////////////bias layer 3////////////////////////////////////////////////////////////
//-------------------------------------------------------------------------------------------------------
for(rac3=0; rac3<Ni3; rac3=rac3+1)
all_bias_layer_3_temp[rac3*WIDTH+:WIDTH]=all_bias_layer_3[rac3];

for(rbc3=0; rbc3<Wh3; rbc3=rbc3+1) begin
bias_layer_3[rbc3*WIDTH+:WIDTH]=all_bias_layer_3_temp[(filter_sel_layer_3*Wh3+rbc3)*WIDTH+:WIDTH];
end
///////////////////////////////bias layer shortcut_1////////////////////////////////////////////////////////////
//-------------------------------------------------------------------------------------------------------
for(ras1=0; ras1<Nis1; ras1=ras1+1)
all_bias_layer_s1_temp[ras1*WIDTH+:WIDTH]=all_bias_layer_s1[ras1];

for(rbs1=0; rbs1<Whs1; rbs1=rbs1+1) begin
bias_layer_s1[rbs1*WIDTH+:WIDTH]=all_bias_layer_s1_temp[(filter_sel_act_layer_s1*Whs1+rbs1)*WIDTH+:WIDTH];
end
//////////////////////////////////////////////////////////////////////////////////////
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
shift_ctrl= (row_count_finish_1 *2) -2;
 shift_out= ch_selection_mux_out >>shift_ctrl*Hin1*WIDTH;
Ifmap_from_data_buffer=shift_out[Hin1*K1*WIDTH-1:0];
end
//________________________________________________________________________________
      
endmodule
