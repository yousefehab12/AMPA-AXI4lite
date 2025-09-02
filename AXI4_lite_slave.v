module AXI4_lite_slave(ACLK,ARESETN, ARADDR,ARCACHE,ARPROT,ARVALID,ARREADY, AWADDR,AWCACHE,AWPROT,
    AWVALID,AWREADY, RDATA,RRESP,RVALID,RREADY, WDVALID,WDREADY,WDATA,WSTRB, BRESP,BVALID,BREADY);

parameter ADDR_WIDTH =8 ,DATA_WIDTH=32, MEM_WIDTH=32, MEM_DEPTH=64;

//Global signal
input ACLK,ARESETN;

//Read Address Channel
output reg ARREADY;
input [ADDR_WIDTH-1:0] ARADDR;
input [3:0]ARCACHE;
input [2:0]ARPROT;
input ARVALID;

//Read Data Channel
output  reg [DATA_WIDTH-1:0] RDATA;
output  reg [1:0] RRESP;
output  reg RVALID;
input RREADY;

//Write Address Channel
output reg AWREADY;
input [ADDR_WIDTH-1:0] AWADDR;
input [3:0]AWCACHE;
input [2:0]AWPROT;
input AWVALID;

//Write Data Channel
output reg WDREADY;
input WDVALID;
input [DATA_WIDTH-1:0] WDATA;
input [(DATA_WIDTH/8)-1:0] WSTRB; 

//Write Response Channel
output reg [1:0]BRESP;
output reg BVALID; 
input BREADY;

reg [MEM_WIDTH-1:0] MEM [MEM_DEPTH-1:0] ;
reg [ADDR_WIDTH-1:0] RAM_ADDR;
reg [DATA_WIDTH-1:0] temp;

//Internal registers to delay read response and write response
reg read_pending;
reg write_done;

    always @(posedge ACLK or negedge ARESETN) begin                                              
            if(!ARESETN)begin
              ARREADY<=0; 
              RVALID<=0; 
              RRESP<=2'b00;
              AWREADY<=0;
              WDREADY<=0;
              BRESP<=2'b00;
              BVALID<=0;
              RDATA<=0;
              RAM_ADDR<=0;
              read_pending<=0;
              write_done<=0;
            end                                                                   
            else begin
            RVALID <=0;
            //Write Address
            if(AWVALID && !AWREADY) begin
                AWREADY<=1;
                if (AWCACHE==4'b0011 && AWPROT==3'b000) begin
                    RAM_ADDR<=AWADDR;
                end
            end else begin
                AWREADY<=0;
            end  
            //Write Data
            if(WDVALID && !WDREADY) begin
                WDREADY<=1;
                if(RAM_ADDR < MEM_DEPTH) begin
                    temp={{8{WSTRB[3]}},{8{WSTRB[2]}},{8{WSTRB[1]}},{8{WSTRB[0]}}};
                    if (WSTRB != 0) begin
                        MEM[RAM_ADDR] <= ((WDATA & temp) | (MEM[RAM_ADDR] & ~temp));
                        BRESP <= 2'b00;  // OKAY
                    end else begin
                        BRESP <= 2'b10;  // SLVERR (strobe error)
                    end
                end else begin
                    BRESP <= 2'b11;// DECERR (invalid address)
                end
            end else begin
                WDREADY<=0;
                write_done <= 1;
            end

            //Write Response
            if(write_done) begin
              BVALID <= 1;
              write_done <= 0;  // clear after sending
            end else if(BVALID && BREADY) begin
              BVALID <= 0;
            end

            //Read Address
            if(ARVALID && !ARREADY) begin
                ARREADY<=1;
                if (ARCACHE==4'b0011 && ARPROT==3'b000) begin
                    if (ARADDR < MEM_DEPTH) begin
                        RAM_ADDR<=ARADDR;
                        read_pending<=1; 
                    end else begin
                        // invalid address
                        RRESP <= 2'b11; 
                        RVALID <= 1;
                    end
                end else begin
                    RRESP <= 2'b10; 
                    RVALID <= 1;
                end
            end else begin
                ARREADY<=0;
            end 

            //Read Data
            if(read_pending) begin
                RDATA <= MEM[RAM_ADDR];
                RRESP<= 2'b00;
                RVALID<=1;
                read_pending<=0; // clear pending flag after serving
            end 
            if(RVALID && RREADY) RVALID<=0;
            end                                     
        end                                          

endmodule
