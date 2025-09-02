module AXI4_lite_master(ACLK,ARESETN, ARADDR,ARCACHE,ARPROT,ARVALID,ARREADY, AWADDR,AWCACHE,AWPROT,AWVALID,AWREADY, RDATA,RRESP,RVALID,RREADY,
 WDVALID,WDREADY,WDATA,WSTRB, BRESP,BVALID,BREADY, WRADDR,WRWDATA,WRRDATA,USR_RD_REQ,USR_WR_REQ,ERR,STRB);

parameter ADDR_WIDTH =8 ,DATA_WIDTH=32 ;

//Global signal
input ACLK,ARESETN;

//Read Address Channel
input ARREADY;
output reg [ADDR_WIDTH-1:0] ARADDR;
output reg [3:0]ARCACHE;
output reg [2:0]ARPROT;
output reg ARVALID;

//Read Data Channel
input [DATA_WIDTH-1:0] RDATA;
input [1:0] RRESP;
input RVALID;
output reg RREADY;

//Write Address Channel
input AWREADY;
output reg [ADDR_WIDTH-1:0]AWADDR;
output reg [3:0]AWCACHE;
output reg [2:0]AWPROT;
output reg AWVALID;

//Write Data Channel
input WDREADY;
output reg WDVALID;
output reg [DATA_WIDTH-1:0] WDATA;
output reg [(DATA_WIDTH/8)-1:0] WSTRB; 

//Write Response Channel
input [1:0]BRESP;
input BVALID; 
output reg BREADY;

//WRAPPER
input [ADDR_WIDTH-1:0] WRADDR;       //WRAPPER ADDRESS
input [DATA_WIDTH-1:0] WRWDATA;      //WRAPPER WRITE DATA
output reg [DATA_WIDTH-1:0] WRRDATA; //WRAPPER READ DATA
input USR_RD_REQ , USR_WR_REQ;       //USER READ/WRITE REQUEST
output reg ERR;                      //if 1 there is an error and 0 if not 
input [(DATA_WIDTH/8)-1:0]STRB;

//__FSM parameter__//
parameter IDLE=2'b00, READ=2'b01, WRITE=2'b10, ACK=2'b11;
reg [1:0] cs, ns;
reg [1:0]cntr;
//state memory
always @(posedge ACLK or negedge ARESETN)begin         
    begin                                        
        if(!ARESETN)                               
           cs <=IDLE;                                    
        else                                 
           cs<=ns;                                                                          
    end                                          
end

//state logic
always @(*) begin           
   case (cs)
    IDLE: begin
      if (USR_RD_REQ) ns<= READ;
      else if(USR_WR_REQ) ns<= WRITE;
      else ns<=IDLE;
    end
    WRITE: begin
      if(BVALID && BREADY) ns<=ACK;
      else ns<=WRITE;
    end
    READ: begin
      if(RVALID && RREADY) ns<=ACK;
      else if(ERR) ns<=IDLE;
      else ns<=READ;
    end
    ACK:begin
        if(cntr==2)ns<=IDLE; 
        else ns<=ACK;
    end 
    default: ns<=IDLE; 
   endcase
end

//output_logic
always @(posedge ACLK or negedge ARESETN)  begin 
    if(!ARESETN) begin
        ERR     <= 0;
        BREADY  <= 0;
        AWVALID <= 0;
        WDVALID <= 0;
        ARVALID <= 0;
        RREADY  <= 0;
        cntr<=0;
    end else begin
        // defaults
        BREADY  <= 0;
        case (cs)
            IDLE:begin
              AWVALID<=0; WDVALID<=0; ARVALID<=0; RREADY<=0; cntr<=0;
              AWPROT<=3'b000; AWCACHE<=4'b0000; ERR<=0;
              ARPROT<=3'b000; ARCACHE<=4'b0011;
            end 
            WRITE:begin
                //write address
                 if(!AWVALID) begin
                    AWVALID<=1;
                    AWADDR<=WRADDR;
                    AWCACHE<=4'b0011;
                    AWPROT<=3'b000;
                 end
                 else if (AWVALID && AWREADY) AWVALID <= 0; // address accepted

                //write data
                 if(!WDVALID) begin
                    WDVALID<=1;
                    WSTRB<=STRB;
                    WDATA <= WRWDATA;
                 end
                 else if (WDVALID && WDREADY) WDVALID <= 0; // data accepted
            
                //To transfer for ACK state
                BREADY<=1;
            end
            READ:begin
                //read addres
                if(!ARVALID) begin
                   ARCACHE<=4'b0011;
                   ARPROT<=3'b000;
                   ARADDR<=WRADDR;
                   ARVALID<=1;
                end
                else if (ARVALID && ARREADY) ARVALID <= 0; // address accepted
                
                RREADY<=1;
              
                //read data
                if(RVALID)begin
                  WRRDATA<=RDATA;
                end
            end
            ACK: begin
              //write response
              cntr<=cntr+1;
              if(BVALID) begin
                if(BRESP != 2'b00) ERR <= 1;
              end
              //read response
              if (RRESP != 2'b00) ERR <= 1;
            end
            default:begin
              AWVALID<=0; WDVALID<=0; ARVALID<=0; RREADY<=0; ERR<=0;
            end
        endcase
    end
end
endmodule
