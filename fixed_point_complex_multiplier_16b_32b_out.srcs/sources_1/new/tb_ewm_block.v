`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 06/01/2025 06:23:25 AM
// Design Name: 
// Module Name: tb_ewm_block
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


//======================================================================
// Testbench for ewm_block
//======================================================================
module tb_ewm_block;

    // Parameters
    parameter CLK_PERIOD = 10; // ns

    // ewm_block internal parameters (must match the DUT)
    localparam EWM_NUM_FILTERS_PARAM = 6;
    localparam EWM_KERNEL_VALUES_PARAM = 16; // KERNEL_VALUES_PER_FILTER_COMPLEX

    // SRAM Parameters
    localparam FFT_SRAM_ADDR_WIDTH = 4;
    localparam FFT_SRAM_DEPTH = 1 << FFT_SRAM_ADDR_WIDTH; // Should be 16
    localparam FFT_SRAM_DATA_WIDTH = 32;

    localparam KERNEL_SRAM_ADDR_WIDTH = 7;
    localparam KERNEL_SRAM_DEPTH = EWM_NUM_FILTERS_PARAM * EWM_KERNEL_VALUES_PARAM; // 6 * 16 = 96
    localparam KERNEL_SRAM_DATA_WIDTH = 32;

    // Testbench signals
    reg clk_tb;
    reg reset_tb;
    reg start_ewm_process_tb;

    // Connections to ewm_block inputs that are SRAM outputs
    reg signed [FFT_SRAM_DATA_WIDTH-1:0] fft_sram_data_out_tb;
    reg signed [KERNEL_SRAM_DATA_WIDTH-1:0] kernel_sram_data_out_tb;

    // Connections to ewm_block outputs that are SRAM controls
    wire fft_sram_read_en_dut;
    wire [FFT_SRAM_ADDR_WIDTH-1:0] fft_sram_addr_dut;
    wire kernel_sram_read_en_dut;
    wire [KERNEL_SRAM_ADDR_WIDTH-1:0] kernel_sram_addr_dut;

    // Other ewm_block outputs
    wire ewm_data_out_valid_dut;
    wire signed [31:0] ewm_result_real_out_dut;
    wire signed [31:0] ewm_result_imag_out_dut;
    wire ewm_overall_done_dut;

    // Behavioral SRAMs (memory arrays)
    reg [FFT_SRAM_DATA_WIDTH-1:0] fft_sram_mem [0:FFT_SRAM_DEPTH-1];
    reg [KERNEL_SRAM_DATA_WIDTH-1:0] kernel_sram_mem [0:KERNEL_SRAM_DEPTH-1];

    // Instantiate the DUT (ewm_block)
    // Ensure you have the ewm_block.v file (from ewm_block_synth_fix artifact)
    // compiled alongside this testbench.
    ewm_block dut (
        .clk(clk_tb),
        .reset(reset_tb),
        .start_ewm_process(start_ewm_process_tb),

        .fft_sram_read_en(fft_sram_read_en_dut),
        .fft_sram_addr(fft_sram_addr_dut),
        .fft_sram_data_in(fft_sram_data_out_tb), // DUT input

        .kernel_sram_read_en(kernel_sram_read_en_dut),
        .kernel_sram_addr(kernel_sram_addr_dut),
        .kernel_sram_data_in(kernel_sram_data_out_tb), // DUT input

        .ewm_data_out_valid(ewm_data_out_valid_dut),
        .ewm_result_real_out(ewm_result_real_out_dut),
        .ewm_result_imag_out(ewm_result_imag_out_dut),
        .ewm_overall_done(ewm_overall_done_dut)
    );

    // SRAM Read Logic (Clocked - simulates 1 cycle read latency)
    always @(posedge clk_tb) begin : sram_read_logic_block // NAMED BLOCK
        if (reset_tb) begin
            fft_sram_data_out_tb <= 32'sd0;
            kernel_sram_data_out_tb <= 32'sd0;
        end else begin
            if (fft_sram_read_en_dut) begin
                fft_sram_data_out_tb <= fft_sram_mem[fft_sram_addr_dut];
            end else begin
                 fft_sram_data_out_tb <= 32'hzzzzzzzz; // High-impedance when not reading
            end

            if (kernel_sram_read_en_dut) begin
                kernel_sram_data_out_tb <= kernel_sram_mem[kernel_sram_addr_dut];
            end else begin
                kernel_sram_data_out_tb <= 32'hzzzzzzzz; // High-impedance when not reading
            end
        end
    end // : sram_read_logic_block


    // Clock generation
    initial begin : clock_gen_block // NAMED BLOCK
        clk_tb = 1'b0;
        forever #(CLK_PERIOD/2) clk_tb = ~clk_tb;
    end // : clock_gen_block

    // Task to initialize SRAMs
    task initialize_srams;
        // Declarations at the beginning of the task block
        integer i, k;
        reg signed [15:0] temp_real, temp_imag;
        begin : initialize_srams_body // NAMED BLOCK for task body
            $display("[%0t ns] Initializing SRAMs...", $time);
            // Initialize FFT SRAM (16 complex values)
            for (i = 0; i < FFT_SRAM_DEPTH; i = i + 1) begin
                temp_real = i + 1;
                temp_imag = i + 1;
                fft_sram_mem[i] = {temp_imag, temp_real};
            end

            // Initialize Kernel SRAM (6 filters * 16 complex values = 96 complex values)
            for (k = 0; k < EWM_NUM_FILTERS_PARAM; k = k + 1) begin
                for (i = 0; i < EWM_KERNEL_VALUES_PARAM; i = i + 1) begin
                    temp_real = k + 1;
                    temp_imag = 1;
                    kernel_sram_mem[(k * EWM_KERNEL_VALUES_PARAM) + i] = {temp_imag, temp_real};
                end
            end
            $display("[%0t ns] SRAMs Initialized.", $time);
        end // : initialize_srams_body
    endtask

    // Main test sequence
    initial begin : main_test_sequence_block // NAMED BLOCK
        // All declarations for this initial block must come first
        integer result_count;
        integer k_idx_tb, el_idx_tb;
        integer loop_done_flag;
        reg signed [31:0] expected_real, expected_imag;
        reg signed [15:0] fft_r, fft_i, kern_r, kern_i;

        // First procedural statement
        $display("====================================================");
        $display("Starting Simulation of ewm_block");
        $display("====================================================");

        // Initialize signals
        reset_tb             = 1'b1;
        start_ewm_process_tb = 1'b0;
        result_count         = 0;
        loop_done_flag       = 0;

        // Apply reset
        #(CLK_PERIOD * 5);
        reset_tb = 1'b0;
        #(CLK_PERIOD * 2);
        $display("[%0t ns] Reset Released.", $time);

        // Initialize SRAM contents
        initialize_srams();
        #(CLK_PERIOD * 2);

        // Start EWM process
        $display("[%0t ns] Asserting start_ewm_process_tb.", $time);
        start_ewm_process_tb = 1'b1;
        @(posedge clk_tb);
        start_ewm_process_tb = 1'b0;
        $display("[%0t ns] De-asserted start_ewm_process_tb. Waiting for EWM completion...", $time);

        k_idx_tb = 0;
        el_idx_tb = 0;

        while (result_count < (EWM_NUM_FILTERS_PARAM * EWM_KERNEL_VALUES_PARAM) && !loop_done_flag) begin
            @(posedge clk_tb);
            if (ewm_data_out_valid_dut) begin
                result_count = result_count + 1;
                $display("[%0t ns] Valid Output #%0d (TB Kernel: %0d, TB Element: %0d): Real = %0d (%h), Imag = %0d (%h)",
                         $time, result_count, k_idx_tb, el_idx_tb,
                         ewm_result_real_out_dut, ewm_result_real_out_dut,
                         ewm_result_imag_out_dut, ewm_result_imag_out_dut);

                if (k_idx_tb == 0 && el_idx_tb < 4) begin
                    fft_r = el_idx_tb + 1;
                    fft_i = el_idx_tb + 1;
                    kern_r = k_idx_tb + 1;
                    kern_i = 1;

                    expected_real = (fft_r * kern_r) - (fft_i * kern_i);
                    expected_imag = (fft_r * kern_i) + (fft_i * kern_r);

                    if (ewm_result_real_out_dut != expected_real || ewm_result_imag_out_dut != expected_imag) begin
                        $error("[%0t ns] MISMATCH! TB Kernel %0d, TB Element %0d: Got R=%0d, I=%0d. Expected R=%0d, I=%0d",
                               $time, k_idx_tb, el_idx_tb,
                               ewm_result_real_out_dut, ewm_result_imag_out_dut,
                               expected_real, expected_imag);
                    end else begin
                         $display("[%0t ns] MATCH! TB Kernel %0d, TB Element %0d: Expected R=%0d, I=%0d",
                               $time, k_idx_tb, el_idx_tb, expected_real, expected_imag);
                    end
                end

                if (el_idx_tb == EWM_KERNEL_VALUES_PARAM - 1) begin
                    el_idx_tb = 0;
                    if (k_idx_tb == EWM_NUM_FILTERS_PARAM - 1) begin
                        // Last element of last kernel
                    end else begin
                        k_idx_tb = k_idx_tb + 1;
                    end
                end else begin
                    el_idx_tb = el_idx_tb + 1;
                end
            end

            if (ewm_overall_done_dut) begin
                $display("[%0t ns] ewm_overall_done asserted by DUT.", $time);
                if (result_count == (EWM_NUM_FILTERS_PARAM * EWM_KERNEL_VALUES_PARAM)) begin
                    $display("[%0t ns] SUCCESS: All %0d results received and ewm_overall_done asserted.",
                             $time, result_count);
                end else begin
                    $error("[%0t ns] ERROR: ewm_overall_done asserted but only %0d results received (expected %0d).",
                           $time, result_count, (EWM_NUM_FILTERS_PARAM * EWM_KERNEL_VALUES_PARAM));
                end
                loop_done_flag = 1;
            end
        end

        if (!ewm_overall_done_dut && result_count < (EWM_NUM_FILTERS_PARAM * EWM_KERNEL_VALUES_PARAM)) begin
             #(CLK_PERIOD * 2000);
             if (!ewm_overall_done_dut) begin
                $error("[%0t ns] TIMEOUT: ewm_overall_done did not assert. Results received: %0d", $time, result_count);
             end
        end


        #(CLK_PERIOD * 10);
        $display("====================================================");
        $display("Simulation Finished for ewm_block.");
        $display("====================================================");
        $finish;
    end // : main_test_sequence_block

endmodule

