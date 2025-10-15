/*******************************************************************************
 * Testbench: lns_madam_mac_tb_verified
 * 
 * Description:
 *   LNS-Madam Vector MAC Unit 的带正确性验证的测试
 *   
 * LNS Format: [sign(1-bit) | exponent(EXP_WIDTH-bits)]
 *   实际值 = (-1)^sign × 2^exp
 *   
 * LNS Multiplication:
 *   (2^ea) × (2^eb) = 2^(ea+eb)
 *   
 * Expected Result:
 *   result = Σ[i=0 to VS-1] sign[i] × 2^exp[i]
 *
 * Author: Verified version with correctness checking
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
    // 验证用变量
    //==========================================================================
    integer expected_result;
    integer error_count;
    integer test_count;
    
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
    // 辅助函数: 构造 LNS 数据
    //==========================================================================
    function [DATA_WIDTH-1:0] make_lns;
        input sign;
        input [EXP_WIDTH-1:0] exp;
        begin
            make_lns = {sign, exp};
        end
    endfunction
    
    //==========================================================================
    // 辅助函数: 计算期望值 (软件参考模型)
    //==========================================================================
    function integer calc_expected_mac;
        input [VECTOR_SIZE*DATA_WIDTH-1:0] a;
        input [VECTOR_SIZE*DATA_WIDTH-1:0] b;
        integer i;
        integer sign_a, sign_b, sign_prod;
        integer exp_a, exp_b, exp_prod;
        integer value;
        integer sum;
        begin
            sum = 0;
            for (i = 0; i < VECTOR_SIZE; i = i + 1) begin
                // 提取符号和指数
                sign_a = a[i*DATA_WIDTH + DATA_WIDTH - 1];
                sign_b = b[i*DATA_WIDTH + DATA_WIDTH - 1];
                exp_a  = a[i*DATA_WIDTH +: EXP_WIDTH];
                exp_b  = b[i*DATA_WIDTH +: EXP_WIDTH];
                
                // LNS 乘法
                sign_prod = sign_a ^ sign_b;
                exp_prod  = exp_a + exp_b;
                
                // 转换为整数: value = (-1)^sign × 2^exp
                value = (1 << exp_prod);  // 2^exp
                if (sign_prod) value = -value;
                
                sum = sum + value;
            end
            calc_expected_mac = sum;
        end
    endfunction
    
    //==========================================================================
    // 辅助任务: 发送测试向量并验证结果
    //==========================================================================
    task send_and_verify;
        input [VECTOR_SIZE*DATA_WIDTH-1:0] test_a;
        input [VECTOR_SIZE*DATA_WIDTH-1:0] test_b;
        input do_accum;
        input integer prev_result;
        integer exp_val;
        begin
            // 计算期望值
            exp_val = calc_expected_mac(test_a, test_b);
            if (do_accum) begin
                exp_val = exp_val + prev_result;
            end
            
            // 发送数据
            vec_a      = test_a;
            vec_b      = test_b;
            accumulate = do_accum;
            valid_in   = 1;
            #CLK_PERIOD;
            valid_in   = 0;
            
            // 等待结果
            wait(valid_out == 1);
            #CLK_PERIOD;
            
            // 验证结果
            test_count = test_count + 1;
            if (result == exp_val) begin
                $display("  ✓ Test %0d PASSED: Result=%0d, Expected=%0d", 
                         test_count, $signed(result), exp_val);
            end else begin
                $display("  ✗ Test %0d FAILED: Result=%0d, Expected=%0d, Error=%0d", 
                         test_count, $signed(result), exp_val, $signed(result)-exp_val);
                error_count = error_count + 1;
            end
            
            expected_result = result;
        end
    endtask
    
    //==========================================================================
    // 测试序列
    //==========================================================================
    integer i;
    reg [DATA_WIDTH-1:0] test_val;
    
    initial begin
        // 初始化
        rst_n      = 0;
        valid_in   = 0;
        vec_a      = 0;
        vec_b      = 0;
        accumulate = 0;
        error_count = 0;
        test_count = 0;
        expected_result = 0;
        
        // 打印配置
        $display("========================================================================");
        $display("LNS-Madam Vector MAC Unit - Verified Testbench");
        $display("========================================================================");
        $display("Configuration:");
        $display("  VECTOR_SIZE  = %0d", VECTOR_SIZE);
        $display("  DATA_WIDTH   = %0d", DATA_WIDTH);
        $display("  EXP_WIDTH    = %0d", EXP_WIDTH);
        $display("  BASE_FACTOR  = %0d", BASE_FACTOR);
        $display("  ACCUM_WIDTH  = %0d", ACCUM_WIDTH);
        $display("");
        $display("LNS Format: [sign(1) | exponent(%0d)]", EXP_WIDTH);
        $display("  Value = (-1)^sign × 2^exp");
        $display("  MAX_EXP = %0d (max value = 2^%0d)", (1<<EXP_WIDTH)-1, (1<<EXP_WIDTH)-1);
        $display("========================================================================\n");
        
        // 复位
        #(CLK_PERIOD*5);
        rst_n = 1;
        #(CLK_PERIOD*2);
        
        //======================================================================
        // Test Case 1: 简单正数乘法
        //======================================================================
        $display("[%0t] Test Case 1: Simple Positive Multiplication", $time);
        $display("  Testing: All elements = 2^2 × 2^1 = 2^3 = 8");
        
        for (i = 0; i < VECTOR_SIZE; i = i + 1) begin
            vec_a[i*DATA_WIDTH +: DATA_WIDTH] = make_lns(0, 2);  // +2^2 = +4
            vec_b[i*DATA_WIDTH +: DATA_WIDTH] = make_lns(0, 1);  // +2^1 = +2
        end
        // Expected: 16 × 8 = 128
        
        send_and_verify(vec_a, vec_b, 0, 0);
        #(CLK_PERIOD*5);
        
        //======================================================================
        // Test Case 2: 不同指数值
        //======================================================================
        $display("\n[%0t] Test Case 2: Different Exponents", $time);
        $display("  Testing: Mixed exponent values");
        
        for (i = 0; i < VECTOR_SIZE; i = i + 1) begin
            // 交替使用不同的指数值
            if (i % 4 == 0) begin
                vec_a[i*DATA_WIDTH +: DATA_WIDTH] = make_lns(0, 1);
                vec_b[i*DATA_WIDTH +: DATA_WIDTH] = make_lns(0, 1);
            end else if (i % 4 == 1) begin
                vec_a[i*DATA_WIDTH +: DATA_WIDTH] = make_lns(0, 2);
                vec_b[i*DATA_WIDTH +: DATA_WIDTH] = make_lns(0, 1);
            end else if (i % 4 == 2) begin
                vec_a[i*DATA_WIDTH +: DATA_WIDTH] = make_lns(0, 1);
                vec_b[i*DATA_WIDTH +: DATA_WIDTH] = make_lns(0, 2);
            end else begin
                vec_a[i*DATA_WIDTH +: DATA_WIDTH] = make_lns(0, 3);
                vec_b[i*DATA_WIDTH +: DATA_WIDTH] = make_lns(0, 0);
            end
        end
        
        send_and_verify(vec_a, vec_b, 0, 0);
        #(CLK_PERIOD*5);
        
        //======================================================================
        // Test Case 3: 带符号测试
        //======================================================================
        $display("\n[%0t] Test Case 3: Signed Values", $time);
        $display("  Testing: Positive and negative values");
        
        for (i = 0; i < VECTOR_SIZE; i = i + 1) begin
            if (i < VECTOR_SIZE/2) begin
                // 前半部分: 正×正 = 正
                vec_a[i*DATA_WIDTH +: DATA_WIDTH] = make_lns(0, 3);  // +2^3
                vec_b[i*DATA_WIDTH +: DATA_WIDTH] = make_lns(0, 1);  // +2^1
            end else begin
                // 后半部分: 负×正 = 负
                vec_a[i*DATA_WIDTH +: DATA_WIDTH] = make_lns(1, 3);  // -2^3
                vec_b[i*DATA_WIDTH +: DATA_WIDTH] = make_lns(0, 1);  // +2^1
            end
        end
        // Expected: 8×(+16) + 8×(-16) = 0
        
        send_and_verify(vec_a, vec_b, 0, 0);
        #(CLK_PERIOD*5);
        
        //======================================================================
        // Test Case 4: 累加功能测试
        //======================================================================
        $display("\n[%0t] Test Case 4: Accumulation", $time);
        
        // 第一次: 不累加
        $display("  4a) First MAC (clear accumulator)");
        for (i = 0; i < VECTOR_SIZE; i = i + 1) begin
            vec_a[i*DATA_WIDTH +: DATA_WIDTH] = make_lns(0, 2);
            vec_b[i*DATA_WIDTH +: DATA_WIDTH] = make_lns(0, 2);
        end
        send_and_verify(vec_a, vec_b, 0, 0);
        #(CLK_PERIOD*5);
        
        // 第二次: 累加
        $display("  4b) Second MAC (accumulate)");
        for (i = 0; i < VECTOR_SIZE; i = i + 1) begin
            vec_a[i*DATA_WIDTH +: DATA_WIDTH] = make_lns(0, 1);
            vec_b[i*DATA_WIDTH +: DATA_WIDTH] = make_lns(0, 1);
        end
        send_and_verify(vec_a, vec_b, 1, expected_result);
        #(CLK_PERIOD*5);
        
        //======================================================================
        // Test Case 5: 边界值测试
        //======================================================================
        if (EXP_WIDTH >= 3) begin
            $display("\n[%0t] Test Case 5: Boundary Values", $time);
            $display("  Testing: Small exponents (near zero)");
            
            for (i = 0; i < VECTOR_SIZE; i = i + 1) begin
                vec_a[i*DATA_WIDTH +: DATA_WIDTH] = make_lns(0, 0);  // 2^0 = 1
                vec_b[i*DATA_WIDTH +: DATA_WIDTH] = make_lns(0, 0);  // 2^0 = 1
            end
            // Expected: 16 × 1 = 16
            
            send_and_verify(vec_a, vec_b, 0, 0);
            #(CLK_PERIOD*5);
        end
        
        //======================================================================
        // 测试总结
        //======================================================================
        #(CLK_PERIOD*10);
        $display("\n========================================================================");
        $display("Test Summary");
        $display("========================================================================");
        $display("Total Tests: %0d", test_count);
        $display("Passed:      %0d", test_count - error_count);
        $display("Failed:      %0d", error_count);
        
        if (error_count == 0) begin
            $display("\n✓✓✓ ALL TESTS PASSED! ✓✓✓");
        end else begin
            $display("\n✗✗✗ %0d TESTS FAILED ✗✗✗", error_count);
        end
        $display("========================================================================\n");
        
        $finish;
    end
    
    //==========================================================================
    // 波形转储
    //==========================================================================
    initial begin
        $dumpfile("../output/lns_madam_mac_tb_verified.vcd");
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

