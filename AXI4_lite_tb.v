module AXI4_lite_tb();
reg ACLK,ARESETN;
reg [7:0] WRADDR;    
reg [31:0] WRWDATA;      
wire [31:0] WRRDATA;    
reg USR_RD_REQ , USR_WR_REQ;      
wire ERR;                      
reg [3:0]STRB;

AXI4_lite_wrapper AXI4LITE(ACLK,ARESETN,WRADDR,WRWDATA,WRRDATA,USR_RD_REQ , USR_WR_REQ,ERR,STRB);

//cock generation
initial begin
ACLK<=0;
forever 
#1 ACLK=~ACLK;
end

initial begin

ARESETN=0 ;
USR_WR_REQ=0;
USR_RD_REQ=0;
repeat(5) @(posedge ACLK);

ARESETN=1 ;
//write test
USR_WR_REQ=1;
repeat(2)@(negedge ACLK);
USR_WR_REQ=0;
WRADDR=63;
WRWDATA=32'h11000044;
STRB=4'b1001;
repeat(8) @(posedge ACLK);

USR_WR_REQ=1;
repeat(2)@(negedge ACLK);
USR_WR_REQ=0;
WRADDR=63;
WRWDATA=32'h00223300;
STRB=4'b0110;
repeat(8) @(posedge ACLK);

//read test 
USR_RD_REQ=1;
repeat(2)@(negedge ACLK);
USR_RD_REQ=0;
WRADDR=63;
STRB=$random;
repeat(8) @(posedge ACLK);
if(WRRDATA!=32'h11223344) begin 
$display("ERROR! exp=32'h11223344 but out=%h",WRRDATA);
$stop;
end

//err test
USR_WR_REQ=1;
repeat(2)@(negedge ACLK);
USR_WR_REQ=0;
WRADDR=62;
WRWDATA=32'h00223300;
STRB=4'b0000;
repeat(4) @(posedge ACLK);
if(ERR!=1) begin
$display("ERROR! ERR signal must be 1");
$stop;
end

$display("Test passed!");
$stop;
end
endmodule