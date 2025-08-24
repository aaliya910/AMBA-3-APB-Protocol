//apb slave code without wait states with data width = 8 and depth = 256
`timescale 1ns/10ps
module apb_slave (pclk,presetn,pselx,penable,pwrite,paddr,pwdata,prdata,pready);

  parameter ADDR_W = 8, DATA_W = 8; //overridable parameters to define address and data widths
  localparam DEPTH = 2**ADDR_W;  //non overridable parameter to define depth from address

  //inputs
  input pclk,presetn,penable,pwrite,pselx;
  input [ADDR_W-1:0]paddr;
  input	[DATA_W-1:0]pwdata;

  //outputs
  output reg pready;
  output reg [DATA_W-1:0]prdata;
  
  //state registers
  reg [1:0] ps_state; //present state of fsm
  reg [1:0] ns_state; //next state of fsm

  //slave memory
  reg [DATA_W-1:0] apb_mem [0:DEPTH-1];
  
  localparam IDLE = 2'b00, SETUP = 2'b01, ACCESS = 2'b10; //non overridable states
  reg [ADDR_W:0]i; //register 'i' to clear slave memory incase of reset
  
  //procedural block to control reset operations
  always @(posedge pclk or negedge presetn) begin
    //if reset is applied- state->IDLE, clear slave memory, prdata register = 0
    if(!presetn)
      begin
        ps_state<=IDLE;
	prdata<={DATA_W{1'b0}};
	for(i=0;i<DEPTH;i=i+1)
	begin
          apb_mem[i] <= {DATA_W{1'b0}};
	end
      end
    else  //when reset released start checking input signals
    begin
	    i<={DATA_W{1'b1}};
	    ps_state<=ns_state;
    end
end
    //procedural block to control transitions between states
    always @(*)
    begin
	    case(ps_state)
		    IDLE:  //if state is IDLE and pselx is high - SETUP state else remain in IDLE state
		    begin
			    if(pselx) //penable can be 0 or 1
				    ns_state=SETUP;
			    else
				    ns_state=IDLE;
		    end
		    SETUP:  //if pselx is high and in next cycle penable is high - ACCESS state else protocol violation(go to known state - IDLE) 
		    begin
			    if(penable)
				    ns_state=ACCESS;
			    else
			    begin
				    $display("Protocol violation!!");
				    ns_state=IDLE;
			    end
		    end
		    ACCESS:  //if penable=0 and pselx=1 - tranfers remaining - SETUP and if pselx=0 - no transfer remaining - IDLE else remain in ACCESS state
		    begin
			    //pready = 1'b1;
			    if(pselx)
				    ns_state=SETUP;
			    else
				    ns_state=IDLE;
		    end
		    default:
			    ns_state=IDLE;
	    endcase
    end

    //procedural block to control read write operations when in ACCESS state
    always @(*)
    begin
	    if(ps_state == ACCESS)  //if pwrite = 1 - write given data at given address else read data from given address		    
	    begin
		    pready = 1'b1;
		    if(pwrite && penable && pready)
			    apb_mem[paddr] = pwdata;
		    else if(!pwrite && penable && pready)
			    prdata = apb_mem[paddr];
	    end
	    else
		    pready = 1'b0;  //in all other states pready remain 0(to avoid confusion in case of slave error)
    end
endmodule
