`timescale 1ns / 1ps

module test_conv_pooling_fc_dsp#(parameter WIDTH=8,
                            parameter K1=3,
                            parameter S1=1,
                            parameter Hin1=14,
                            parameter Ci1=10,
                            parameter Hout1=14,
                            parameter Wh1=2,
                            parameter Ni1=10,
                            parameter zeropad1=1,
                            parameter K2=3,
                            parameter S2=1,
                            parameter Hin2=14,
                            parameter Ci2=10,
                            parameter Hout2=14,
                            parameter Wh2=2,
                            parameter Ni2=10,
                            parameter zeropad2=1,
                            parameter Hout3=7,
                            parameter Pk=2,
                            parameter Ps=2,
                            parameter Nf=3,
                            parameter row=7,
                            parameter column=7,
                            parameter channel=10,
                            parameter Nifc1=10,
                            parameter Nifc2=10,
                            parameter Nifc3=6,
                            parameter batch=3)(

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
 reg[($clog2(Hin1))+1:0]shift=0;
 reg signed [($clog2(K1+S1))+1:0]v=0;
 reg[($clog2(K1+S1))+1:0] next_c=0;
 reg signed[($clog2(K1+S1))+1:0] next_i=0;
 reg [($clog2(Hin1))+1:0] shift_ctrl;
 reg [Hin1*Hin1*WIDTH-1:0] shift_out;
 reg [Hin1*Hin1*WIDTH-1:0] ch_selection_mux_out;     
 reg[WIDTH-1:0]temp_weight_fc_1[channel-1:0];
 reg[WIDTH-1:0]temp_weight_fc_2[Nifc1-1:0];
 reg[WIDTH-1:0]temp_weight_fc_3[Nifc2-1:0];
 reg [(row*column*WIDTH*channel*Nifc1)-1:0]all_w_fc_1;
 reg [(Nifc1*WIDTH*Nifc2)-1:0]all_w_fc_2;
 reg [(Nifc2*WIDTH*Nifc3)-1:0]all_w_fc_3;
 reg [(row*column*WIDTH*channel*Nf)-1:0]selected_w_fc_1;
 reg [(Nifc1*WIDTH*Nf)-1:0]selected_w_fc_2;
 reg [(Nifc1*WIDTH*Nf)-1:0]selected_w_fc_reg_2;
 reg [(Nifc2*WIDTH*Nf)-1:0]selected_w_fc_3;
 reg [(Nifc2*WIDTH*Nf)-1:0]selected_w_fc_reg_3; 
 reg [Nf*row*column*WIDTH-1:0]w_ch_fc1;
 reg [Nf*row*column*WIDTH-1:0]w_ch_fc1_reg;
 reg [WIDTH-1:0] all_bias_fc1_temp[Nifc1-1:0];
 reg [Nifc1*WIDTH-1:0] all_bias_fc1;
 reg [WIDTH-1:0] all_bias_fc2_temp[Nifc2-1:0];
 reg [Nifc2*WIDTH-1:0] all_bias_fc2;
 reg [WIDTH-1:0] all_bias_fc3_temp[Nifc3-1:0];
 reg [Nifc3*WIDTH-1:0] all_bias_fc3;
 reg [WIDTH*Nifc1-1:0] bias_temp;
 reg [WIDTH*Nifc2-1:0] bias_temp_2;
 reg [WIDTH*Nifc3-1:0] bias_temp_3;
 reg [WIDTH*Nifc1-1:0] bias_temp_pre;
 reg [WIDTH*Nifc2-1:0] bias_temp_2_pre;
 reg [WIDTH*Nifc3-1:0] bias_temp_3_pre;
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
 wire stall_en_1;
 wire [$clog2(Ci2):0] address_out_layer_1;
 reg [(K2*K2*Wh2*WIDTH*Ci2)-1:0] w_layer_2;
 reg [Wh2*WIDTH-1:0] bias_layer_2;
 wire [($clog2(K2+S2))+1:0] circular_shift_ctrl_temp_2;
 wire [$clog2(Ni2):0] address_out_layer_2;
 wire [$clog2 (Ni2):0]filter_sel_layer_2;
 wire [Hout2*WIDTH*(Pk+Ps)-1:0] data_out_row_layer_2;
 wire [$clog2(Pk+Ps-1):0] row_count_2;
 wire stall_en_2;
 wire [K2*K2*WIDTH-1:0] PE_array_data_2;
 wire [(K2*K2*Wh2*WIDTH)-1:0]weight_2;
 wire [(Wh2*WIDTH)-1:0] PE_array_out_reg_layer_2;
 wire PE_reg_ready_layer_2;
 wire [($clog2(Ni2))-1:0] address_out_layer_3;
 wire [Hout3*WIDTH*(2*batch*row)-1:0] data_out_row_pooling;
 wire [$clog2(2*batch*row):0] pooling_row_count;
 wire ready_forth_layer;
 reg [Nf*WIDTH-1:0] fc_bias;
 reg [Nf*WIDTH-1:0] fc_weight;
 reg [WIDTH*Nf-1:0]w1;
 reg [WIDTH*Nf-1:0]w2;
 reg [WIDTH*Nf-1:0]w3;
 wire [WIDTH*Nf-1:0] w_fc;
 wire [$clog2 (((Nifc1/Nf)+((Nifc1%Nf)!=0))):0] w_ctrl;
 wire [batch*WIDTH-1:0] data_to_fc;
 wire [$clog2 (Nifc1):0] col_ctrl_reg;
 wire [$clog2 (Nifc1)-1:0] col_ctrl_2_reg;
 wire  [$clog2 (Nifc2)-1:0] col_ctrl_3_reg;
 wire [$clog2 (row):0] row_ctrl_reg;
 wire [1:0] state;
 wire fc_stall;
 wire [2*WIDTH*Nf-1:0] fc_out_buffer_temp;
 wire [WIDTH-1:0] mem_in_out;
 wire [batch*WIDTH-1:0] mem_data_out;
 reg [$clog2 (Nifc3)-1:0] addr_r_out=0;
 wire valid; 

 conv_pooling_fc_dsp test_conv_pooling_fc_dsp(.clk(clk),
                                                      .reset(reset),
                                                      .Ifmap_from_data_buffer(Ifmap_from_data_buffer),
                                                      .w_layer_1(w_layer_1),
                                                      .fc_bias(fc_bias),
                                                      .fc_weight(fc_weight),
                                                      .w_ctrl(w_ctrl),
                                                      .fc_stall(fc_stall),
                                                      .mem_in_out(mem_in_out),
                                                      .mem_data_out(mem_data_out),
                                                      .addr_r_out(addr_r_out),
                                                      .valid(valid),
                                                      .w_fc(w_fc),
                                                      .col_ctrl_reg(col_ctrl_reg),
                                                      .col_ctrl_2_reg(col_ctrl_2_reg),
                                                      .col_ctrl_3_reg(col_ctrl_3_reg),
                                                      .data_to_fc(data_to_fc),
                                                      .fc_out_buffer_temp(fc_out_buffer_temp),
                                                      .state(state),
                                                      .row_ctrl_reg(row_ctrl_reg),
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
                                                      .stall_en_1(stall_en_1),
                                                      .address_out_layer_2(address_out_layer_2),
                                                      .w_layer_2(w_layer_2),
                                                      .bias_layer_2(bias_layer_2),
                                                      .filter_sel_layer_2(filter_sel_layer_2),
                                                      .data_out_row_layer_2(data_out_row_layer_2),
                                                      .stall_en_2(stall_en_2),
                                                      .PE_array_data_2(PE_array_data_2),
                                                      .weight_2(weight_2),
                                                      .PE_array_out_reg_layer_2(PE_array_out_reg_layer_2),
                                                      .PE_reg_ready_layer_2(PE_reg_ready_layer_2),
                                                      .row_count_2(row_count_2),
                                                      .circular_shift_ctrl_temp_2(circular_shift_ctrl_temp_2),
                                                      .address_out_layer_3(address_out_layer_3),
                                                      .data_out_row_pooling(data_out_row_pooling),
                                                      .pooling_row_count(pooling_row_count),
                                                      .ready_forth_layer(ready_forth_layer));
 
 
 integer m,n,o;
  integer p,q,r,s,f,f1;
  integer index, start; 
  integer s1,s2,s3,p1,q1,r1,r2,r3,e1,e2,e3,rb,ra,sc2,pc2,qc2,rc2;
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
    $readmemh({$sformatf("conv_1_8bit_%0d_Row_%0d_Column_%0d.mem",s+1, p+1,q+1)},temp_weight_layer_1,0,Ci1-1);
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

//////////////////////////////////////////////////////////////////////////
/////////////////////////////////FC1_weights///////////////////////////////
////////////////////////////////////////////////////////////////////////////////
for(s1=0; s1<Nifc1; s1=s1+1) begin
for(p1=0; p1<row; p1=p1+1) begin
    for(q1=0; q1<column; q1=q1+1) begin
    $readmemh({$sformatf("fc1_weight_%0d_Row_%0d_Column_%0d.mem",s1+1, p1+1,q1+1)},temp_weight_fc_1,0,channel-1);
        for (r1 = 0; r1 < channel; r1 = r1 + 1) begin
        all_w_fc_1[(row*column*channel*s1+row*column*r1+p1*column+q1)*WIDTH+:WIDTH]=temp_weight_fc_1[r1];
        end
    end
end
end


//////////////////////////////////////////////////////////////////////////
/////////////////////////////////FC2_weights///////////////////////////////
////////////////////////////////////////////////////////////////////////////////
for(s2=0; s2<Nifc2; s2=s2+1) begin
    $readmemh({$sformatf("fc2_w_%0d.mem",s2+1)},temp_weight_fc_2,0,Nifc1-1);
        for (r2 = 0; r2 < Nifc1; r2 = r2 + 1) begin
        all_w_fc_2[(s2*Nifc1+r2)*WIDTH+:WIDTH]=temp_weight_fc_2[r2];
        end
    end

//////////////////////////////////////////////////////////////////////////
/////////////////////////////////FC3_weights///////////////////////////////
////////////////////////////////////////////////////////////////////////////////
for(s3=0; s3<Nifc3; s3=s3+1) begin
    $readmemh({$sformatf("fc3_w_%0d.mem",s3+1)},temp_weight_fc_3,0,Nifc2-1);
        for (r3 = 0; r3 < Nifc2; r3 = r3 + 1) begin
        all_w_fc_3[(s3*Nifc2+r3)*WIDTH+:WIDTH]=temp_weight_fc_3[r3];
        end
    end

$readmemh("fc1_b.mem", all_bias_fc1_temp);
$readmemh("fc2_b.mem", all_bias_fc2_temp);
$readmemh("fc3_b.mem", all_bias_fc3_temp);

//////////////////////////////////////////////FC1_biases//////////////////////////
for(e1=0; e1<Nifc1; e1=e1+1)
all_bias_fc1[e1*WIDTH+:WIDTH]=all_bias_fc1_temp[e1];
//////////////////////////////////////////////FC2_biases//////////////////////////
for(e2=0; e2<Nifc2; e2=e2+1)
all_bias_fc2[e2*WIDTH+:WIDTH]=all_bias_fc2_temp[e2];
//////////////////////////////////////////////FC3_biases//////////////////////////
for(e3=0; e3<Nifc3; e3=e3+1)
all_bias_fc3[e3*WIDTH+:WIDTH]=all_bias_fc3_temp[e3];
#100.2 reset=1;                                                
end  


integer g;  
integer afc, dfc, bfc, hbc, cbc,x1, a2, a3, c2, c3, d2, d3, fc2,f1c2,rac2,rbc2;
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


////////////////////////////////FC_1 weights////////////////
 if(Nifc1/Nf >= w_ctrl+1) begin
 for(afc=0; afc<row*column*channel*Nf; afc=afc+1) begin
 selected_w_fc_1[afc*WIDTH+:WIDTH]=all_w_fc_1[((w_ctrl*row*column*channel*Nf)+afc)*WIDTH+:WIDTH];
end
end
else 
for(dfc=0; dfc<row*column*channel*(Nifc1%Nf); dfc=dfc+1) begin
selected_w_fc_1[dfc*WIDTH+:WIDTH]=all_w_fc_1[((w_ctrl*row*column*channel*Nf)+dfc)*WIDTH+:WIDTH];
end
 
 for(bfc=0; bfc<Nf; bfc=bfc+1) begin
 for(hbc=0; hbc<=(row*column)-1; hbc=hbc+1) begin
 w_ch_fc1[(bfc*row*column+hbc)*WIDTH+:WIDTH]=selected_w_fc_1[((bfc*row*column*channel)+(address_out_layer_3*row*column)+hbc)*WIDTH+:WIDTH];
 end
 end
 for(cbc=0; cbc<Nf; cbc=cbc+1) begin
 w1[cbc*WIDTH+:WIDTH]=w_ch_fc1_reg[((cbc*row*column*WIDTH)+(row_ctrl_reg*column*WIDTH)+(col_ctrl_reg*WIDTH))+:WIDTH];
 end

 /////////////////////////////////FC_2 weights////////////////
 if(Nifc2/Nf >= w_ctrl+1) begin
 for(a2=0; a2<Nifc1*Nf; a2=a2+1) begin
 selected_w_fc_2[a2*WIDTH+:WIDTH]=all_w_fc_2[((w_ctrl*Nifc1*Nf)+a2)*WIDTH+:WIDTH];
end
end
else 
for(d2=0; d2<Nifc1*(Nifc2%Nf); d2=d2+1) begin
selected_w_fc_2[d2*WIDTH+:WIDTH]=all_w_fc_2[((w_ctrl*Nifc1*Nf)+d2)*WIDTH+:WIDTH];
end
 

 for(c2=0; c2<Nf; c2=c2+1) begin
 w2[c2*WIDTH+:WIDTH]=selected_w_fc_reg_2[(c2*Nifc1*WIDTH+(col_ctrl_2_reg*WIDTH))+:WIDTH];
 end
 
 
 /////////////////////////////////FC_3 weights////////////////
 if(Nifc3/Nf >= w_ctrl+1) begin
 for(a3=0; a3<Nifc2*Nf; a3=a3+1) begin
 selected_w_fc_3[a3*WIDTH+:WIDTH]=all_w_fc_3[((w_ctrl*Nifc2*Nf)+a3)*WIDTH+:WIDTH];
end
end
else 
for(d3=0; d3<Nifc2*(Nifc3%Nf); d3=d3+1) begin
selected_w_fc_3[d3*WIDTH+:WIDTH]=all_w_fc_3[((w_ctrl*Nifc2*Nf)+d3)*WIDTH+:WIDTH];
end
 

 for(c3=0; c3<Nf; c3=c3+1) begin
 w3[c3*WIDTH+:WIDTH]=selected_w_fc_reg_3[(c3*Nifc2*WIDTH+(col_ctrl_3_reg*WIDTH))+:WIDTH];
 end
 
 //////////////////FC wight MUX//////////////
if (state==2'b00)
fc_weight = w1;
else if(state==2'b01)
fc_weight = w2;
else if(state==2'b10)
fc_weight = w3;

//////////////////////////////////////////////////////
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

 bias_temp_pre <= all_bias_fc1;
 bias_temp_2_pre <= all_bias_fc2;
 bias_temp_3_pre <= all_bias_fc3;
 bias_temp <= bias_temp_pre;
 bias_temp_2 <= bias_temp_2_pre;
 bias_temp_3 <= bias_temp_3_pre;
 w_ch_fc1_reg <= w_ch_fc1;
selected_w_fc_reg_2 <= selected_w_fc_2;
selected_w_fc_reg_3 <= selected_w_fc_3;
if(valid)
addr_r_out=addr_r_out+1;
else
addr_r_out=0;
 //////////////////////////////////////////////////////////////////////////////////////////
 /////////////////////////////////////////biases//////////////////////////////////
 /////////////////////////////////////////////////////////////////////
 for(x1=0; x1<Nf; x1=x1+1) begin
 if(state==2'b00)
fc_bias[x1*WIDTH+:WIDTH]<=bias_temp[(w_ctrl*Nf+x1)*WIDTH+:WIDTH]; 
 else if (state==2'b01)
 fc_bias[x1*WIDTH+:WIDTH]<=bias_temp_2[(w_ctrl*Nf+x1)*WIDTH+:WIDTH];
 else if(state==2'b10)
  fc_bias[x1*WIDTH+:WIDTH]<=bias_temp_3[(w_ctrl*Nf+x1)*WIDTH+:WIDTH];
  end
  //////////////////////////////////////////////////////////////////////////////////////////
end       
endmodule

