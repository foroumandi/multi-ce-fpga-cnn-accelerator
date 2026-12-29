`timescale 1ns / 1ps


module d_buffer_byte#(parameter WIDTH=32,
                   parameter Ni=512)
                 (input clk,
                 input[$clog2(Ni):0] address_in,
                 input[$clog2(Ni):0] address_out,
                 input [WIDTH/4-1:0] data_in,
                 input write,
                 input[1:0] byte_sel,
                 output reg[WIDTH-1:0] data_out);
                 
 reg[WIDTH-1:0] buffer_data [Ni-1:0];                
 
 always@(posedge clk)begin
   data_out = buffer_data[address_out];   

  if (write) begin
            case (byte_sel)
                2'b00: buffer_data[address_in][7:0]   <= data_in; 
                2'b01: buffer_data[address_in][15:8]  <= data_in;
                2'b10: buffer_data[address_in][23:16] <= data_in;
                2'b11: buffer_data[address_in][31:24] <= data_in; 
            endcase
        end       
 
end  
 
endmodule
