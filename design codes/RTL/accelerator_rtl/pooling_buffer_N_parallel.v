`timescale 1ns / 1ps

module pooling_buffer_N_parallel#(parameter WIDTH=16,
                   parameter Ni=64,
                   parameter Pk=2,
                   parameter Ps=2,
                   parameter Hout=5
                    )
                  
                   (input clk,
                   input[$clog2(Ni):0] address_in,
                   input[$clog2(Ni):0] address_out,
                   input [WIDTH-1:0] data_in,
                   input[Pk*Hout-1:0] write,
                   output [Hout*WIDTH*Pk-1:0] data_out_row);

genvar i,j,k;
generate
for(j=0; j<Pk; j=j+1) begin 
for(i=0; i<Hout; i=i+1) begin


d_buffer #(.WIDTH(WIDTH),
              .Ni(Ni))
            
pooling_buffer_ins(.clk(clk),
                 .address_in(address_in),
                 .address_out(address_out),
                 .data_in(data_in),
                 .write(write[i+j*Hout]),
                .data_out(data_out_row[(i+1+j*Hout)*WIDTH-1:(i+j*Hout)*WIDTH]));
end
end
endgenerate
endmodule
