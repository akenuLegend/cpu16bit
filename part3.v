module part3 (
    input  [1:0] KEY,    
    input  [9:0] SW,     
    input        CLOCK_50,
    output [9:0] LEDR,
	 output [6:0] hex0, 
	 output [6:0] hex1, 
	 output [6:0] hex2, 
	 output [6:0] hex3, 
	 output [6:0] hex4, 
	 output [6:0] hex5
);

    wire [15:0] DIN, ADDR, DOUT;
    wire        W, Done;
    wire [15:0] inst_mem_q;
    wire        inst_mem_cs, LED_reg_cs, HEX_reg_cs, SW_cs;


    wire Clock  = CLOCK_50;
    wire Resetn = SW[0]; 
    wire Run    = SW[9]; 

    proc U3 (
        .DIN(DIN), 
        .Resetn(Resetn), 
        .Clock(Clock), 
        .Run(Run),
        .DOUT(DOUT), 
        .ADDR(ADDR), 
        .W(W), 
        .Done(Done)
    );


    assign inst_mem_cs = (ADDR[15:12] == 4'h0); // 0x0... d nh cho RAM
    assign LED_reg_cs  = (ADDR[15:12] == 4'h1); // 0x1... d nh cho LED
	 assign SW_cs 		  = (ADDR[15:12] == 4'h3);
	 assign HEX_reg_cs  = (ADDR[15:12] == 4'h2);

    // RAM 
    inst_mem U4 (
        .address(ADDR[7:0]),
        .clock(Clock), 
        .data(DOUT),
        .wren(inst_mem_cs & W),
        .q(inst_mem_q)
    );


    assign DIN = inst_mem_cs ? inst_mem_q : 
						SW_cs       ? {8'b0, SW[8:1]} : 16'b0;


						
    reg [8:0] LED_reg_q;
    always @(posedge Clock or negedge Resetn) begin
        if (!Resetn) 
            LED_reg_q <= 9'b0;
        else if (LED_reg_cs & W) 
            LED_reg_q <= DOUT[8:0];
    end
	 
	 integer i;
	
	 reg [6:0] hex_reg[5:0];
	     always @(posedge Clock or negedge Resetn) begin
        if (!Resetn) begin
            for ( i =0; i< 6; i = i+ 1) hex_reg[i] <= 7'b1111111;
        end else if (HEX_reg_cs & W) 
            hex_reg[ADDR[2:0]] <= DOUT[6:0];
    end
	 
	 
	 
    assign LEDR[8:0] = LED_reg_q;
    assign LEDR[9]   = Done; 
	 
	 assign hex0 = ~hex_reg[0];
    assign hex1 = ~hex_reg[1];
    assign hex2 = ~hex_reg[2];
    assign hex3 = ~hex_reg[3];
    assign hex4 = ~hex_reg[4];
    assign hex5 = ~hex_reg[5];

endmodule
