`timescale 1ns / 1ps

module comp_tree#(
       parameter WIDTH=10,
	   parameter Pk=2)
(input signed [Pk*Pk:1][WIDTH-1:0] pooling_in,
 output signed [WIDTH-1:0] pooling_out

    );
wire [WIDTH-1:0]temp[(2*Pk*Pk)-1:1] ;    

   
genvar i,j;

generate

for(j=1; j<=(Pk*Pk); j=j+1) begin

assign temp[j]=pooling_in[j];

end
endgenerate


generate

for(i=2; i<=(2*Pk*Pk)-1; i=i+2) begin

assign temp[(Pk*Pk)+i/2]=(temp[i]>temp[i-1])? temp[i]:temp[i-1];

assign pooling_out= temp[(2*Pk*Pk)-1];


end

endgenerate    
    
endmodule




