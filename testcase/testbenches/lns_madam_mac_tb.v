/*******************************************************************************
 * Testbench: lns_madam_mac_tb
 * 
 * Description:
 *   LNS-Madam Vector MAC Unit 的基础功能测试
 *   
 * Test Cases:
 *   1. 基本向量乘累加测试
 *   2. 累加功能测试
 *   3. 复位测试
 *   4. 流水线连续数据测试
 *
 * Author: Auto-generated
 * Date: 2025-10-15
 ******************************************************************************/

`timescale 1ns / 1ps

module lns_madam_mac_tb;

    //==========================================================================
    // 参数配置 - 支持编译时覆盖
    //==========================================================================
`ifdef VECTOR_SIZE
    parameter VECTOR_SIZE  = `VECTOR_SIZE;
`else
    parameter VECTOR_SIZE  = 16;
`endif

`ifdef DATA_WIDTH
    parameter DATA_WIDTH   = `DATA_WIDTH;
`else
    parameter DATA_WIDTH   = 8;
`endif

`ifdef EXP_WIDTH
    parameter EXP_WIDTH    = `EXP_WIDTH;
`else
    parameter EXP_WIDTH    = 7;
`endif

`ifdef BASE_FACTOR
    parameter BASE_FACTOR  = `BASE_FACTOR;
`else
    parameter BASE_FACTOR  = 4;
`endif

`ifdef ACCUM_WIDTH
    parameter ACCUM_WIDTH  = `ACCUM_WIDTH;
`else
    parameter ACCUM_WIDTH  = 32;
`endif

    parameter CLK_PERIOD   = 10;  // 10ns = 100MHz
    
    //==========================================================================
    // 信号声明
    //==========================================================================
    reg                              clk;
    reg                              rst_n;
    reg                              valid_in;
    reg  [VECTOR_SIZE*DATA_WIDTH-1:0] vec_a;
    reg  [VECTOR_SIZE*DATA_WIDTH-1:0] vec_b;
    reg                              accumulate;
    
    wire [ACCUM_WIDTH-1:0]           result;
    wire                             valid_out;
    wire                             overflow;
    
    //==========================================================================
    // DUT 实例化
    //==========================================================================
    lns_madam_vector_mac #(
        .VECTOR_SIZE  (VECTOR_SIZE),
        .DATA_WIDTH   (DATA_WIDTH),
        .EXP_WIDTH    (EXP_WIDTH),
        .BASE_FACTOR  (BASE_FACTOR),
        .ACCUM_WIDTH  (ACCUM_WIDTH)
    ) u_dut (
        .clk          (clk),
        .rst_n        (rst_n),
        .valid_in     (valid_in),
        .vec_a        (vec_a),
        .vec_b        (vec_b),
        .accumulate   (accumulate),
        .result       (result),
        .valid_out    (valid_out),
        .overflow     (overflow)
    );
    
    //==========================================================================
    // 时钟生成
    //==========================================================================
    initial begin
        clk = 0;
        forever #(CLK_PERIOD/2) clk = ~clk;
    end
    
    //==========================================================================
    // 测试序列
    //==========================================================================
    integer i;
    initial begin
        // 初始化信号
        rst_n      = 0;
        valid_in   = 0;
        vec_a      = 0;
        vec_b      = 0;
        accumulate = 0;
        
        // 打印测试信息
        $display("========================================");
        $display("LNS-Madam Vector MAC Unit Testbench");
        $display("========================================");
        $display("Configuration:");
        $display("  VECTOR_SIZE  = %0d", VECTOR_SIZE);
        $display("  DATA_WIDTH   = %0d", DATA_WIDTH);
        $display("  BASE_FACTOR  = %0d", BASE_FACTOR);
        $display("  ACCUM_WIDTH  = %0d", ACCUM_WIDTH);
        $display("========================================\n");
        
        // 复位
        #(CLK_PERIOD*5);
        rst_n = 1;
        #(CLK_PERIOD*2);
        
        //======================================================================
        // Test Case 1: 基本 MAC 测试
        //======================================================================
        $display("[%0t] Test Case 1: Basic MAC Operation", $time);
        
        // 准备测试向量 (简单的 LNS 值)
        for (i = 0; i < VECTOR_SIZE; i = i + 1) begin
            vec_a[i*DATA_WIDTH +: DATA_WIDTH] = 8'h05;  // LNS: sign=0, exp=5
            vec_b[i*DATA_WIDTH +: DATA_WIDTH] = 8'h03;  // LNS: sign=0, exp=3
        end
        
        valid_in   = 1;
        accumulate = 0;  // 第一次不累加，清零
        #CLK_PERIOD;
        
        valid_in = 0;
        
        // 等待结果
        wait(valid_out == 1);
        #CLK_PERIOD;
        $display("  Result = %0d (0x%h)", $signed(result), result);
        $display("  Overflow = %b\n", overflow);
        
        //======================================================================
        // Test Case 2: 累加测试
        //======================================================================
        $display("[%0t] Test Case 2: Accumulation Test", $time);
        
        // 第一次 MAC (清零模式)
        for (i = 0; i < VECTOR_SIZE; i = i + 1) begin
            vec_a[i*DATA_WIDTH +: DATA_WIDTH] = 8'h04;
            vec_b[i*DATA_WIDTH +: DATA_WIDTH] = 8'h02;
        end
        
        valid_in   = 1;
        accumulate = 0;
        #CLK_PERIOD;
        valid_in = 0;
        
        wait(valid_out == 1);
        #CLK_PERIOD;
        $display("  First MAC Result = %0d", $signed(result));
        
        // 第二次 MAC (累加模式)
        #(CLK_PERIOD*5);
        for (i = 0; i < VECTOR_SIZE; i = i + 1) begin
            vec_a[i*DATA_WIDTH +: DATA_WIDTH] = 8'h03;
            vec_b[i*DATA_WIDTH +: DATA_WIDTH] = 8'h03;
        end
        
        valid_in   = 1;
        accumulate = 1;  // 累加模式
        #CLK_PERIOD;
        valid_in = 0;
        
        wait(valid_out == 1);
        #CLK_PERIOD;
        $display("  Accumulated Result = %0d", $signed(result));
        $display("  Overflow = %b\n", overflow);
        
        //======================================================================
        // Test Case 3: 连续数据流测试
        //======================================================================
        $display("[%0t] Test Case 3: Pipeline Continuous Data", $time);
        
        for (i = 0; i < 5; i = i + 1) begin
            vec_a = {VECTOR_SIZE{8'h06}};
            vec_b = {VECTOR_SIZE{8'h04}};
            valid_in = 1;
            accumulate = (i > 0);  // 第一次清零，后续累加
            #CLK_PERIOD;
        end
        
        valid_in = 0;
        
        // 等待所有结果
        repeat(10) begin
            if (valid_out) begin
                $display("  Pipeline Result = %0d", $signed(result));
            end
            #CLK_PERIOD;
        end
        
        //======================================================================
        // Test Case 4: 符号测试 (负数)
        //======================================================================
        $display("\n[%0t] Test Case 4: Signed Operation", $time);
        
        // 混合正负数
        for (i = 0; i < VECTOR_SIZE; i = i + 1) begin
            if (i < VECTOR_SIZE/2)
                vec_a[i*DATA_WIDTH +: DATA_WIDTH] = 8'h85;  // 负数: sign=1
            else
                vec_a[i*DATA_WIDTH +: DATA_WIDTH] = 8'h05;  // 正数: sign=0
            vec_b[i*DATA_WIDTH +: DATA_WIDTH] = 8'h03;
        end
        
        valid_in   = 1;
        accumulate = 0;
        #CLK_PERIOD;
        valid_in = 0;
        
        wait(valid_out == 1);
        #CLK_PERIOD;
        $display("  Signed Result = %0d (should be near zero)", $signed(result));
        $display("  Overflow = %b\n", overflow);
        
        //======================================================================
        // 测试完成
        //======================================================================
        #(CLK_PERIOD*20);
        $display("========================================");
        $display("All Tests Completed!");
        $display("========================================");
        $finish;
    end
    
    //==========================================================================
    // 波形转储
    //==========================================================================
    initial begin
        $dumpfile("../output/lns_madam_mac_tb.vcd");
        $dumpvars(0, lns_madam_mac_tb);
    end
    
    //==========================================================================
    // 超时保护
    //==========================================================================
    initial begin
        #100000;  // 100us timeout
        $display("\n[ERROR] Simulation timeout!");
        $finish;
    end

endmodule

