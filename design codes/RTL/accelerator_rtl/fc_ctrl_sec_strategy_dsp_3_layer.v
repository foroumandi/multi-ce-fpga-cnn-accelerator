`timescale 1ns / 1ps

module fc_ctrl_sec_strategy_dsp_3_layer#(parameter WIDTH=8,
                                  parameter Nf=5,
                                  parameter row=7,
                                  parameter column=7,
                                  parameter channel=512,
                                  parameter Ni=4096,
                                  parameter Ni2=4096,
                                  parameter Ni3=1000,
                                  parameter SHIFT=3, // Fw+Fx-Fy
                                  parameter batch=3)
                                  
   (input clk, 
    input [row*column*WIDTH-1:0]xin, 
    input ready,
    input reset,
    input [WIDTH*Nf-1:0] bias,
    input [WIDTH*Nf-1:0]w,
    input[$clog2(2*batch*row):0] row_count_pre,
    output reg [($clog2 (channel))-1:0] address=0,
    output reg [$clog2 (Ni)-1:0] col_ctrl_reg=0,
    output reg [$clog2 (Ni)-1:0] col_ctrl_2_reg=0,
    output reg [$clog2 (Ni2)-1:0] col_ctrl_3_reg=0,
    output reg [$clog2 (row):0] row_ctrl_reg=0,
    output reg [$clog2 (((Ni/Nf)+((Ni%Nf)!=0))):0] w_ctrl=0,
    output reg [2*WIDTH*Nf-1:0] fc_out_buffer_temp=0,
    output reg valid=0,
    output reg[1:0] state=2'b00,
    output reg stall=0,
    output reg [WIDTH-1:0] mem_in_out,
    input [$clog2 (Ni3)-1:0] addr_r_out,
    output [WIDTH-1:0] mem_data_out,
    output reg ping_pong=0,
    output reg [WIDTH*Nf-1:0] w_fc,
    output reg [WIDTH-1:0] data_to_fc );

reg load=0;
reg change_state=0;
reg [$clog2 (Ni)-1:0] col_ctrl=0;
reg [$clog2 (row):0] row_ctrl=0;
reg [$clog2 (((Ni/Nf)+((Ni%Nf)!=0))):0] addr_ctrl=0;
reg load_bias=1;
reg change_w=0;
reg[$clog2 (Ni):0] addr_r_1=-1;
reg[$clog2 (Ni):0] addr_w_1=-1;
reg[$clog2 (Ni2)-1:0] addr_w_init=-1;
reg first_fc_layer=1;
reg [1:0] state_temp=2'b00;
wire [WIDTH-1:0] data_to_fc_temp;
wire [2*WIDTH*Nf-1:0] fc_out;
reg start_add_w=0;
reg [$clog2 (Ni)-1:0] col_ctrl_reg2=0;
reg [$clog2 (Ni)-1:0] col_ctrl_2=0;
reg [$clog2 (Ni)-1:0] col_ctrl_2_reg2=0;
reg [$clog2 (Ni2)-1:0] col_ctrl_3=0;
reg [$clog2 (Ni2)-1:0] col_ctrl_3_reg2=0;
reg[$clog2 (Nf+1):0] sel=-1;
wire [2*WIDTH-1:0] mem_data;
wire [WIDTH-1:0] mem_data_RAM;
reg [2*WIDTH-1:0] mem_in;
reg [WIDTH-1:0] mem_in_2;
reg [2*WIDTH-1:0] mem_in_2_temp;
reg[$clog2 (Ni2)-1:0] addr_r_2=0;
reg[$clog2 (Ni2)-1:0] addr_w_2=-1;
reg [2*WIDTH-1:0] mem_in_out_temp;
reg write_mem_out=0;
reg[$clog2 (Ni3)-1:0] addr_w_out=-1;
reg write_mem_1=0;
reg write_mem_2=0;


assign data_to_fc_temp = (state==2'b00)? xin >> ((row_ctrl_reg*column*WIDTH)+(col_ctrl_reg*WIDTH)): 
                    (state==2'b01)? mem_data[2*WIDTH-1]? 0 : mem_data> ({{(WIDTH-SHIFT){1'b0}} ,8'h7f, {SHIFT{1'b0}}}) ? 8'h7f : mem_data[WIDTH+SHIFT-1:SHIFT]:
                    (state==2'b10)? mem_data_RAM[WIDTH-1]? 0 : mem_data_RAM :
                     0;
always@(*) begin

 if (state==2'b10) begin
 mem_in=0;
 end
 
 if (start_add_w==1 ) begin
if (state==2'b00)
mem_in=mem_data+fc_out_buffer_temp[sel*2*WIDTH+:2*WIDTH];
else if (state==2'b01) begin
mem_in_2_temp=fc_out_buffer_temp[sel*2*WIDTH+:2*WIDTH];
mem_in_2=mem_in_2_temp[2*WIDTH-1]?0:mem_in_2_temp> ({{(WIDTH-SHIFT){1'b0}} ,8'h7f, {SHIFT{1'b0}}})  ? 8'h7f : mem_in_2_temp[WIDTH+SHIFT-1:SHIFT];
end
else if (state==2'b10) begin
mem_in_out_temp=fc_out_buffer_temp[sel*2*WIDTH+:2*WIDTH];
mem_in_out=mem_in_out_temp[2*WIDTH-1]?0:mem_in_out_temp>({{(WIDTH-SHIFT){1'b0}} ,8'h7f, {SHIFT{1'b0}}})  ? 8'h7f : mem_in_out_temp[WIDTH+SHIFT-1:SHIFT];
end
end
end

integer j;
always@(posedge clk)  begin
col_ctrl_reg <= col_ctrl;
col_ctrl_reg2 <= col_ctrl_reg;
col_ctrl_2_reg <= col_ctrl_2;
col_ctrl_2_reg2 <= col_ctrl_2_reg;
col_ctrl_3_reg <= col_ctrl_3;
col_ctrl_3_reg2 <= col_ctrl_3_reg;
row_ctrl_reg <= row_ctrl;
w_fc <= w;
data_to_fc <= data_to_fc_temp;
state <= state_temp;

if((ping_pong==0 && (row_count_pre >= batch*row)) || (ping_pong==1 && (row_count_pre < batch*row)))
stall=0;
if (change_w==1) begin
col_ctrl= col_ctrl;
col_ctrl_2= col_ctrl_2;
col_ctrl_3= col_ctrl_3;
change_w=0;
end
else
if(ready && ~stall) begin
col_ctrl=col_ctrl+1;
col_ctrl_2=col_ctrl_2+1;
col_ctrl_3=col_ctrl_3+1;
end

if(state==2'b00) begin
if(col_ctrl==column)begin
address=address+1;
col_ctrl=0;
end

if(start_add_w==1) begin
addr_w_1=addr_r_1;
addr_r_1=addr_r_1+1;
sel=sel+1;
write_mem_1=1;
end

if((Ni/Nf >= addr_ctrl +1)&&(sel==Nf)||(Ni/Nf < addr_ctrl +1)&&(sel==(Ni%Nf))) begin
write_mem_1=0;
sel=-1;
start_add_w=0;
addr_ctrl=addr_ctrl+1;
end

if(addr_ctrl==((Ni/Nf)+((Ni%Nf)!=0))) 
addr_ctrl=0;

if(address==channel) begin
change_w=1;
addr_r_1=w_ctrl*Nf;
w_ctrl = w_ctrl+1;
address=0;
load=1;
end

if(col_ctrl_reg2==0 && load==1) begin  
    for(j=0; j <Nf; j=j+1) begin
    fc_out_buffer_temp[(j*2*WIDTH)+:2*WIDTH] <=fc_out[j*2*WIDTH+:2*WIDTH] ;
    end
start_add_w=1;
load=0;
end


if(w_ctrl==((Ni/Nf)+((Ni%Nf)!=0))) begin
w_ctrl=0;
load_bias=0;
row_ctrl=row_ctrl+1;

end

if(row_ctrl==row)begin
row_ctrl=0;
change_state=1;
end

if(load==0 && start_add_w==0 && change_state==1) begin
state_temp=2'b01;
change_state=0;
addr_r_1=0;
col_ctrl_2=0;
load_bias=1;
change_w=1;

end
end

else if(state==2'b01) begin
addr_w_2=addr_w_init;

if(start_add_w==1) begin
addr_w_init=addr_w_init+1;
sel=sel+1;
 write_mem_2=1;
end

if((Ni2/Nf >= addr_ctrl +1)&&(sel==Nf)||(Ni2/Nf < addr_ctrl +1)&&(sel==(Ni2%Nf))) begin
write_mem_2=0;
sel=-1;
start_add_w=0;
addr_ctrl=addr_ctrl+1;
end

if(addr_ctrl==((Ni2/Nf)+((Ni2%Nf)!=0))) 
addr_ctrl=0;

    if(col_ctrl_2 == Ni) begin
    change_w=1;
    addr_w_init=w_ctrl*Nf;
    w_ctrl = w_ctrl+1;
    col_ctrl_2=0;
    load=1;
    end
    
    if(col_ctrl_2_reg2==0 && load==1)begin
    for(j=0; j <Nf; j=j+1) begin
    fc_out_buffer_temp[(j*2*WIDTH)+:2*WIDTH] <=fc_out[j*2*WIDTH+:2*WIDTH] ;
    end
    start_add_w=1;
    load=0;
    end
    
    if(w_ctrl==((Ni2/Nf)+((Ni2%Nf)!=0)))  begin
    w_ctrl=0;
    change_state=1;
    load_bias=0;
    end
    
    if( start_add_w==0 && change_state==1 && load==0)  begin
    state_temp=2'b10;
    change_state=0;
    change_w=1;
    col_ctrl_3=0;
    load_bias=1;
    end 
    
addr_r_1=col_ctrl_2;
end

else if(state==2'b10)  begin
addr_w_out=addr_w_init;

if(addr_w_1=={($clog2 (Ni)+1){1'b1}})
write_mem_1=0;
else begin
write_mem_1=1;
addr_w_1=addr_w_1-1;
end
if(start_add_w==1) begin
addr_w_init=addr_w_init+1;
sel=sel+1;
write_mem_out=1;
end


if((Ni3/Nf >= addr_ctrl +1)&&(sel==Nf)||(Ni3/Nf < addr_ctrl +1)&&(sel==(Ni3%Nf))) begin
write_mem_out=0;
sel=-1;
start_add_w=0;
addr_ctrl=addr_ctrl+1;
end

if(addr_ctrl==((Ni3/Nf)+((Ni3%Nf)!=0))) begin
addr_ctrl=0;
load_bias=0;
end

    if(col_ctrl_3==Ni2)begin
    change_w=1;
    addr_w_init=w_ctrl*Nf;
    w_ctrl = w_ctrl+1;
    col_ctrl_3=0;
    load=1;
    end
    
    if(col_ctrl_3_reg2==0 && load==1)begin
    for(j=0; j <Nf; j=j+1) begin
    fc_out_buffer_temp[(j*2*WIDTH)+:2*WIDTH] <=fc_out[j*2*WIDTH+:2*WIDTH] ;
    end
    start_add_w=1;
    load=0;
    end

 if(w_ctrl==((Ni3/Nf)+((Ni3%Nf)!=0)))  begin
    w_ctrl=0;
    change_state=1;
    end
    
    if(start_add_w==0 && change_state==1 && load==0)  begin
    state_temp=2'b00;
    change_state=0;
    change_w=1;
    col_ctrl_3=0;
    col_ctrl_2=0;
    col_ctrl=0;
    valid=1;
    load_bias=1;
    ping_pong= ~ ping_pong;
    
    if((ping_pong==0 && (row_count_pre < batch*row)) || (ping_pong==1 && (batch*row < row_count_pre < 2*batch*row)))
    stall=1;
    end

addr_r_2=col_ctrl_3;

end

if (addr_r_out == Ni3)
valid=0;

end
/////////////////////////////////////////////
genvar i;
generate
for(i=0; i<Nf/2; i=i+1) begin
FC_layer_dsp #(.WIDTH(WIDTH),
               .SHIFT(SHIFT))
            FC_layer_ins (.x(data_to_fc),
                          .w(w_fc[2*i*WIDTH+:2*WIDTH]),
                          .clk(clk),
                          .reset(reset),
                          .ready(ready),
                          .bias(bias[2*i*WIDTH+:2*WIDTH]),
                          .load_bias(load_bias),
                          .change_w(change_w),
                          .stall(stall),
                          .fc_out(fc_out[2*i*2*WIDTH+:2*2*WIDTH])); 
                           
end
if (Nf%2 ==1)

FC_layer_dsp #(.WIDTH(WIDTH),
               .SHIFT(SHIFT))
            FC_layer_ins2 (.x(data_to_fc),
                          .w({0,w_fc[2*(Nf/2)*WIDTH+:WIDTH]}),
                          .clk(clk),
                          .reset(reset),
                          .ready(ready),
                          .bias({0,bias[2*(Nf/2)*WIDTH+:WIDTH]}),
                          .load_bias(load_bias),
                          .change_w(change_w),
                          .stall(stall),
                          .fc_out(fc_out[(2*(Nf/2))*2*WIDTH+:2*WIDTH])); 
endgenerate

row_buffer #(.WIDTH(2*WIDTH),
              .Ni(Ni),
              .Ki(1),
              .Hout(1),
              .S(0))    
  row_buffer_fc(.clk(clk),
                .address_in(addr_w_1),
                .address_out(addr_r_1),
                .data_in(mem_in),
                .write(write_mem_1),
                .data_out_row(mem_data));
      
                
                
  row_buffer  #(.WIDTH(WIDTH),
              .Ni(Ni2),
              .Ki(1),
              .Hout(1),
              .S(0))    
  row_buffer_RAM(.clk(clk),
                .address_in(addr_w_2),
                .address_out(addr_r_2),
                .data_in(mem_in_2 ),  
                .write(write_mem_2),
                .data_out_row(mem_data_RAM));    
                
        
                                                  
     row_buffer  #(.WIDTH(WIDTH),
              .Ni(Ni3),
              .Ki(1),
              .Hout(1),
              .S(0))    
  row_buffer_output(.clk(clk),
                .address_in(addr_w_out),
                .address_out(addr_r_out),
                .data_in(mem_in_out ), 
                .write(write_mem_out),
                .data_out_row(mem_data_out));
endmodule
