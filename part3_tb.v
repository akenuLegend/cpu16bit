
`timescale 1ns / 1ps

module part3_tb();

    reg [1:0] KEY;     
    reg [9:0] SW;      // SW[0] = Resetn, SW[9] = Run
    wire [8:0] LEDR;   
    wire LED_DONE;     

    integer i; 

    part3 uut (
        .KEY(KEY), 
        .SW(SW), 
        .LEDR(LEDR),
        .LED_DONE(LED_DONE) 
    );

    // 3. T?o xung Clock (Chu k? 20ns = 50MHz)
    initial KEY[0] = 0;
    always #10 KEY[0] = ~KEY[0]; 

 
    initial begin

        SW = 10'b0;     
        KEY[1] = 1'b0;   // Không xài nh?ng c? ?? m?c cao
        
        #20;             
        SW[0] = 1;       
        
        #20; 

        // Ch?y th? 3 l?nh
        for(i = 0; i < 10; i = i + 1) begin
            
            SW[9] = 1; 
            
            wait(LED_DONE == 1);
            
            #5;        
            SW[9] = 0; // Kéo Run xu?ng 0
            
            #20;       // QUAN TR?NG: ??i ít nh?t 1 chu k? clock ?? FSM k?p nh?n Run=0 và quay v? T0 ch? l?nh ti?p theo
            
        end

        $display("Mô ph?ng hoàn t?t!");
        $stop; // D?ng mô ph?ng
    end
    
endmodule