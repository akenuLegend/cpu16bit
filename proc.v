module proc (
    input  [15:0] DIN,
    input         Resetn, Clock, Run,
    output [15:0] DOUT, ADDR,
    output        W, Done
);

    localparam T0 = 3'd0, T1 = 3'd1, T2 = 3'd2, T3 = 3'd3, T4 = 3'd4, T5 = 3'd5;


    localparam MV = 3'b000, MVT = 3'b001, ADD = 3'b010, SUB = 3'b011, 
               LD = 3'b100, ST = 3'b101, ANDI = 3'b110, BCOND = 3'b111;


    localparam Sel_R0 = 4'd0, Sel_R1 = 4'd1, Sel_R2 = 4'd2, Sel_R3 = 4'd3,
               Sel_R4 = 4'd4, Sel_R5 = 4'd5, Sel_R6 = 4'd6, Sel_R7 = 4'd7,
               Sel_G  = 4'd8, Sel_D  = 4'd9, Sel_D8 = 4'd10, Sel_DIN = 4'd11;

    reg [2:0] Tstep_Q, Tstep_D;
    reg [3:0] Sel;
    reg [7:0] Rin;
    reg Ain, Gin, IRin, pc_inc, ADDRin, DOUTin, W_reg, Done_reg, Fregin;
    reg [1:0] ALUop;
    reg [15:0] BusWires, A, G, IR, ADDR_reg, DOUT_reg;
    reg [15:0] R0, R1, R2, R3, R4, R5, R6, R7;
    reg C, Z; 

    assign W = W_reg;
    assign Done = Done_reg;
    assign ADDR = (Tstep_Q == T0 || Tstep_Q == T1) ? R7 : ADDR_reg;
    assign DOUT = DOUT_reg;

    wire [2:0] III = IR[15:13];
    wire       IMM = IR[12];
    wire [2:0] X   = IR[11:9];
    wire [2:0] Y   = IR[2:0];
    wire [7:0] Xreg;
    dec3to8 Udec (.W(X), .Y(Xreg));


    reg cond_true;
    always @(*) begin
        case (X) 
            3'b000: cond_true = 1'b1;       // b (luôn nhảy)
            3'b001: cond_true = (Z == 1);   // beq
            3'b010: cond_true = (Z == 0);   // bne
            3'b011: cond_true = (C == 0);   // bcc
            3'b100: cond_true = (C == 1);   // bcs
            default: cond_true = 1'b0;
        endcase
    end

    // ALU
    reg [16:0] alu_result;
    always @(*) begin
        case (ALUop)
            2'b00: alu_result = {1'b0, A} + {1'b0, BusWires}; // add
            2'b01: alu_result = {1'b0, A} - {1'b0, BusWires}; // sub
            2'b10: alu_result = {1'b0, (A & BusWires)};       // and
            default: alu_result = {1'b0, A} + {1'b0, BusWires};
        endcase
    end


    always @(*) begin
        case (Tstep_Q)
            T0: Tstep_D = (Run) ? T1 : T0;
            T1: Tstep_D = T2;
            T2: begin
                case (III)
                    MV, MVT, BCOND: Tstep_D = T0;
                    default: Tstep_D = T3;
						  
						  
                endcase
            end
            T3: Tstep_D = T4;
				T4: Tstep_D = T0;
            default: Tstep_D = T0;
        endcase
    end

    // Control Signals
    always @(*) begin
        Done_reg = 1'b0; W_reg = 1'b0; Ain = 1'b0; Gin = 1'b0; IRin = 1'b0;
        pc_inc = 1'b0; ADDRin = 1'b0; DOUTin = 1'b0; Rin = 8'b0; Fregin = 1'b0;
        Sel = Sel_R0; ALUop = 2'b00;

        case (Tstep_Q)
            T0: begin
                Sel = Sel_R7; ADDRin = 1'b1; pc_inc = Run;
            end
            T1: begin
                IRin = 1'b1;
            end
            T2: begin
                case (III)
                    MV: begin
                        Sel = (IMM) ? Sel_D : {1'b0, Y};
                        Rin = Xreg; Done_reg = 1'b1;
                    end
                    MVT: begin
                        Sel = Sel_D8; Rin = Xreg; Done_reg = 1'b1;
                    end
                    ADD, SUB, ANDI: begin
                        Sel = {1'b0, X}; Ain = 1'b1;
                    end
                    LD, ST: begin
                        Sel = {1'b0, Y}; ADDRin = 1'b1;
                    end
                    BCOND: begin
                        if (cond_true) begin
                            Sel = Sel_D; Rin = 8'b1000_0000;
                        end
                        Done_reg = 1'b1;
                    end
                endcase
            end
            T3: begin
                case (III)
                    ADD, SUB, ANDI: begin
                        Sel = (IMM) ? Sel_D : {1'b0, Y};
                        ALUop = (III == ADD) ? 2'b00 : (III == SUB) ? 2'b01 : 2'b10;
                        Gin = 1'b1; Fregin = 1'b1;
                    end
                    ST: begin
                        Sel = {1'b0, X}; DOUTin = 1'b1;
                    end
                endcase
            end
            T4: begin
                case (III)
                    ADD, SUB, ANDI: begin
                        Sel = Sel_G; Rin = Xreg; Done_reg = 1'b1;
                    end
                    LD: begin
                        Sel = Sel_DIN; Rin = Xreg; Done_reg = 1'b1;
                    end
                    ST: begin
								W_reg = 1'b1;
								Done_reg = 1'b1;
			end
                endcase
            end
        endcase
    end


    always @(posedge Clock or negedge Resetn) begin
        if (!Resetn) begin
            Tstep_Q <= T0; R0 <= 0; R1 <= 0; R2 <= 0; R3 <= 0; R4 <= 0; R5 <= 0; R6 <= 0; R7 <= 0;
            C <= 0; Z <= 0; 
		ADDR_reg <= 16'b0;  
        	DOUT_reg <= 16'b0;
        end else begin
            Tstep_Q <= Tstep_D;
            if (IRin) IR <= DIN;
            if (Ain)  A  <= BusWires;
            if (Gin)  G  <= alu_result[15:0];
            if (Fregin) begin
                Z <= (alu_result[15:0] == 0);
                if (III == ADD || III == SUB) C <= alu_result[16];
            end
            if (ADDRin) ADDR_reg <= BusWires;
            if (DOUTin) DOUT_reg <= BusWires;

            if (Rin[0]) R0 <= BusWires;
            if (Rin[1]) R1 <= BusWires;
            if (Rin[2]) R2 <= BusWires;
            if (Rin[3]) R3 <= BusWires;
            if (Rin[4]) R4 <= BusWires;
            if (Rin[5]) R5 <= BusWires;
            if (Rin[6]) R6 <= BusWires;
            
            if (Rin[7]) 
                R7 <= BusWires;
            else if (pc_inc)
                R7 <= R7 + 1;
        end
    end

    // Bus Mux
    always @(*) begin
        case (Sel)
            Sel_R0: BusWires = R0; Sel_R1: BusWires = R1;
            Sel_R2: BusWires = R2; Sel_R3: BusWires = R3;
            Sel_R4: BusWires = R4; Sel_R5: BusWires = R5;
            Sel_R6: BusWires = R6; Sel_R7: BusWires = R7;
            Sel_G:  BusWires = G;
            Sel_D:  BusWires = {7'b0, IR[8:0]};
            Sel_D8: BusWires = {IR[7:0], 8'b0};
            Sel_DIN:BusWires = DIN;
            default: BusWires = 16'hxxxx;
        endcase
    end
endmodule


// Helper Modules
module dec3to8 (W, Y);
    input [2:0] W;
    output reg [7:0] Y;
    always @(*) begin
        case (W)
            3'b000: Y = 8'b00000001; 
            3'b001: Y = 8'b00000010; 
            3'b010: Y = 8'b00000100; 
            3'b011: Y = 8'b00001000; 
            3'b100: Y = 8'b00010000; 
            3'b101: Y = 8'b00100000; 
            3'b110: Y = 8'b01000000; 
            3'b111: Y = 8'b10000000; 
            default: Y = 8'b00000000;
        endcase
    end
endmodule
