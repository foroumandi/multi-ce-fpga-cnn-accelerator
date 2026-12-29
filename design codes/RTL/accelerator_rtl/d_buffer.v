`timescale 1ns / 1ps
module d_buffer#(parameter WIDTH=72,
                   parameter Ni=512)
                 (input clk,
                 input[$clog2(Ni):0] address_in,
                 input[$clog2(Ni):0] address_out,
                 input [WIDTH-1:0] data_in,
                 input write,
                 output reg[WIDTH-1:0] data_out);
                 
  (* ram_style = "distributed" *) reg[WIDTH-1:0] buffer_data [Ni-1:0];  
                
 always@(posedge clk)begin
  data_out = buffer_data[address_out];   

  if (write) begin
  buffer_data[address_in] <= data_in;
end  
end 
endmodule

module row_buffer#(parameter WIDTH=8,
                   parameter Ni=256,
                   parameter Ki=3,
                   parameter Hout=10,
                   parameter S=0 )
                  
                   (input clk,
                   input[$clog2(Ni):0] address_in,
                   input[$clog2(Ni):0] address_out,
                   input [Hout*WIDTH-1:0] data_in,
                   input[(Ki+S)*Hout-1:0] write,
                   output [Hout*WIDTH*(Ki+S)-1:0] data_out_row);               

genvar i,j,k;
generate
for(j=0; j<Ki+S; j=j+1) begin
for(i=0; i<Hout; i=i+1) begin


d_buffer #(.WIDTH(WIDTH),
              .Ni(Ni))
            
input_data_buffer_ins(.clk(clk),
                 .address_in(address_in),
                 .address_out(address_out),
                 .data_in(data_in[(i+1)*WIDTH-1:i*WIDTH]),
                 .write(write[i+j*Hout]),
               .data_out(data_out_row[(i+1+j*Hout)*WIDTH-1:(i+j*Hout)*WIDTH]));               
end
end
endgenerate

endmodule

