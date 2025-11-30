`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 05/29/2025 04:07:45 PM
// Design Name: 
// Module Name: tb_fixed_point_complex_multiplier
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module tb_fixed_point_complex_multiplier;

    reg clk, reset, start_tb;
    reg signed [15:0] a_real_in_tb, a_imag_in_tb;
    reg signed [15:0] b_real_in_tb, b_imag_in_tb;
    wire signed [31:0] result_real_out_tb, result_imag_out_tb;
    wire done_out_tb;

    fixed_point_complex_multiplier_16b_32b_out DUT (
        .clk(clk),
        .reset(reset),
        .start(start_tb),
        .a_real_in(a_real_in_tb),
        .a_imag_in(a_imag_in_tb),
        .b_real_in(b_real_in_tb),
        .b_imag_in(b_imag_in_tb),
        .result_real_out(result_real_out_tb),
        .result_imag_out(result_imag_out_tb),
        .done_out(done_out_tb)
    );

    parameter CLK_PERIOD = 10;

    // Clock generation
    initial begin
        clk = 0;
        forever #(CLK_PERIOD / 2) clk = ~clk;
    end

    // Task to apply inputs and wait for output
    task apply_and_check;
        input signed [15:0] a_real, a_imag, b_real, b_imag;
        begin
            a_real_in_tb = a_real;
            a_imag_in_tb = a_imag;
            b_real_in_tb = b_real;
            b_imag_in_tb = b_imag;

            start_tb = 1;
            #(CLK_PERIOD);
            start_tb = 0;

            // Wait for done
            wait (done_out_tb == 1);
            #(CLK_PERIOD); // Wait one more for stability

            $display("Time %t ns: (%0d + %0di) * (%0d + %0di) = %0d + %0di",
                     $time, a_real, a_imag, b_real, b_imag,
                     result_real_out_tb, result_imag_out_tb);
        end
    endtask

    initial begin
        // Initialize
        a_real_in_tb = 0; a_imag_in_tb = 0;
        b_real_in_tb = 0; b_imag_in_tb = 0;
        start_tb = 0; reset = 1;

        #(CLK_PERIOD * 2);
        reset = 0;
        #(CLK_PERIOD * 2); // <-- Allow time for reset to settle

        $display("Starting simulation...");

        // Test 1: (1 + 2i) * (3 + 4i)
        apply_and_check(16'sd1, 16'sd2, 16'sd3, 16'sd4);
        // Expected result: (1*3 - 2*4) + (1*4 + 2*3)i = -5 + 10i

        // Test 2: (5 - 3i) * (-2 + 7i)
        apply_and_check(16'sd5, -16'sd3, -16'sd2, 16'sd7);
        // Expected result: (5*-2 - -3*7) + (5*7 + -3*-2)i = (-10 + 21) + (35 + 6)i = 11 + 41i

        // Test 3: (0 + 0i) * (100 + 100i)
        apply_and_check(16'sd0, 16'sd0, 16'sd100, 16'sd100);
        // Expected result: 0

        $display("Simulation complete.");
        $finish;
    end

endmodule
