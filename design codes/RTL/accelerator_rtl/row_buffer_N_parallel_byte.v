`timescale 1ns / 1ps

module row_buffer_N_parallel_byte#(parameter WIDTH=32,
                   parameter Ni=512,
                   parameter Ki=4,
                   parameter Hout=10,
                   parameter S=0 )
                  
                   (input clk,
                   input[$clog2(Ni):0] address_in,
                   input[$clog2(Ni):0] address_out,
                   input [WIDTH/4-1:0] data_in,
                   input[(Hout*(Ki+S)/4)+((Hout*(Ki+S)%4)!=0)-1:0] write,
                   input[1:0] byte_sel,
                   output [((Hout*(Ki+S)/4)+((Hout*(Ki+S)%4)!=0))*WIDTH-1:0] data_out_row);               

genvar i,j,k;
generate
for(i=0; i<(Hout*(Ki+S)/4)+((Hout*(Ki+S)%4)!=0); i=i+1) begin

d_buffer_byte #(.WIDTH(WIDTH),
              .Ni(Ni))
            
input_data_buffer_ins(.clk(clk),
                 .address_in(address_in),
                 .address_out(address_out),
                 .data_in(data_in),
                 .write(write[i]),
                 .byte_sel(byte_sel),
               .data_out(data_out_row[(i+1)*WIDTH-1:(i)*WIDTH]));               

end
endgenerate

endmodule
