//testbench to verify operations of apb_slave
module apb_slave_tb();
  parameter ADDR_W = 8, DATA_W = 8;
  reg 	pclk,presetn,pselx,penable,pwrite;
  reg 	[ADDR_W-1:0]paddr;
  reg 	[DATA_W-1:0]pwdata;

  wire 	pready;
  wire 	[DATA_W-1:0]rdata;
  
  //instntiation of apb_slave module
  apb_slave dut(.pclk(pclk),.presetn(presetn),.paddr(paddr),.pselx(pselx),.penable(penable),.pwrite(pwrite),.pwdata(pwdata),.pready(pready),.prdata(prdata));
  
  //clock generation
  initial begin
    pclk=0;
    forever #5 pclk = ~pclk;
  end
  
  //task to apply reset
  task reset();begin
    presetn = 0;
    paddr = 0;
    pwrite = 0;
    pselx = 0;
    penable = 0;
    pwdata = 0;
    repeat (2) @(negedge pclk);
    presetn = 1;
    @(negedge pclk);
  end
  endtask
    
  //task to perform write operation
  task write(input [ADDR_W-1:0]address, input [DATA_W-1:0]datain);
             begin
	       @(negedge pclk);
               pselx = 1;
               pwrite = 1;
               paddr = address;
               pwdata = datain;
               @(negedge pclk);
               penable = 1;
	       @(negedge pclk);
	       penable = 0;
	       pselx = 0;
             end
  endtask
  
  //task to apply read operation
  task read(input [ADDR_W-1:0]address);
             begin
	       @(negedge pclk);
               pselx = 1;
               pwrite = 0;
               paddr = address;
               @(negedge pclk);
               penable = 1;
               @(negedge pclk);
               penable = 0;
	       pselx=0;
             end
  endtask
  
  //procedural block to write test-cases 
  initial begin

    //apply reset
    reset();

    //read any location to verify reset is clearing slave memory
    read(8'h02);

    //write operation
    write(8'hAA,8'hAA);
    write(8'h55,8'h55);

    //read operation
    read(8'hAA);
    read(8'h55);

    //back to back write-read operations
    write(8'h03,8'h73);
    read(8'h03);
    
    //check overwrite 
    write(8'h03,8'hff);
    read(8'h03);
    //protocol violation check(if penable do not come in one cycle in setup
    //state
    @(negedge pclk);
    pselx=1;
    pwrite=1;
    paddr=8'h05;
    pwdata=8'h67;
    penable=0;
    @(negedge pclk);
    pselx=0;

    //protocol violation with read operation without setup
    @(negedge pclk);
    pwrite=0;
    paddr=8'h03;
    @(negedge pclk);
    penable=1;
    @(negedge pclk);
    penable=0;

    //protocol violation with write operation without setup
    @(negedge pclk);
    pwrite=1;
    paddr=8'h03;
    pwdata=8'h98;
    @(negedge pclk);
    penable=0;
    pselx=0;

    //test case for continuous transfer at same location
    @(negedge pclk);
    pselx=1;
    pwrite=1;
    paddr=8'h01;
    pwdata=8'h09;
    @(negedge pclk);
    penable=1;
    @(negedge pclk);
    penable=0;
    @(negedge pclk);
    pwrite=0;
    paddr=8'h01;
    @(negedge pclk);
    penable=1;
    @(negedge pclk);
    penable=0;
    pselx=0;

    //protocol violation no penable
    @(negedge pclk);
    pselx=1;
    pwrite=1;
    paddr=8'h05;
    pwdata=8'h67;
    penable=0;
    repeat(2) @(negedge pclk);
    penable=1;
    @(negedge pclk);

    //read
    pselx=1;
    pwrite=0;
    paddr=8'h01;
    penable=0;
    @(negedge pclk);
   
    //in between reset
    write(8'h08,8'h63);
    read(8'h08);
    @(negedge pclk);
    reset();
    read(8'h08);
    repeat(2) @(negedge pclk);
    $finish;
  end  
endmodule
