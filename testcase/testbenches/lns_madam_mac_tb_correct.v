/*******************************************************************************
 * Testbench: lns_madam_mac_tb_correct
 * 
 * Description:
 *   LNS-Madam Vector MAC Unit 的正确验证测试
 *   使用正确的 LNS-Madam 算法参考模型
 *   
 * LNS-Madam Algorithm:
 *   1. LNS Multiplication: exp_prod = exp_a + exp_b, sign_prod = sign_a XOR sign_b
 *   2. Quotient-Remainder: q = floor(exp / B), r = exp mod B
 *   3. Sign Handling: if (sign) q = -q
 *   4. Shifting: shifted_q = q << r
 *   5. Result: Σ shifted_q
 *
 * 注意: LNS-Madam 不是精确的 2^exp 计算，而是近似算法！
 *
 * Author: Correct verification version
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
    // 辅助函数: 计算安全的指数范围（避免溢出）
    //==========================================================================
    // 返回可安全使用的最大单个指数值
    // 确保两个这样的指数相加后不会超出 EXP_WIDTH 的范围
    function integer get_safe_max_exp;
        integer max_exp_value;
        integer max_safe_sum;
        begin
            // EXP_WIDTH 位可表示的最大值
            max_exp_value = (1 << EXP_WIDTH) - 1;
            
            // 为了安全，两个指数相加不能超过 max_exp_value
            // 所以单个指数最大值应该是 max_exp_value / 2
            max_safe_sum = max_exp_value / 2;
            
            // 额外保守一点，留一些余量
            if (max_safe_sum > 2)
                get_safe_max_exp = max_safe_sum - 1;
            else
                get_safe_max_exp = max_safe_sum;
        end
    endfunction
    
    // 生成小、中、大三个级别的安全指数
    function integer get_exp_small;
        begin
            if (EXP_WIDTH <= 3)
                get_exp_small = 1;  // 对于 EW=3，使用 exp=1
            else
                get_exp_small = 2;  // 其他情况使用 exp=2
        end
    endfunction
    
    function integer get_exp_medium;
        integer max_safe;
        begin
            max_safe = get_safe_max_exp();
            get_exp_medium = max_safe / 2;
            if (get_exp_medium < 2)
                get_exp_medium = 2;
        end
    endfunction
    
    function integer get_exp_large;
        begin
            get_exp_large = get_safe_max_exp();
        end
    endfunction
    
    //==========================================================================
    // 正确的参考模型: LNS-Madam 算法
    //==========================================================================
    function integer lns_madam_reference;
        input [VECTOR_SIZE*DATA_WIDTH-1:0] a;
        input [VECTOR_SIZE*DATA_WIDTH-1:0] b;
        integer i;
        integer sign_a, sign_b, sign_prod;
        integer exp_a, exp_b, exp_prod;
        integer quotient, remainder;
        integer shifted_q;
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
                
                // 商-余数分解
                quotient  = exp_prod / BASE_FACTOR;
                remainder = exp_prod % BASE_FACTOR;
                
                // 符号处理
                if (sign_prod) quotient = -quotient;
                
                // 移位
                shifted_q = quotient << remainder;
                
                sum = sum + shifted_q;
            end
            lns_madam_reference = sum;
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
        input [80*8-1:0] test_name;  // 测试名称字符串
        integer exp_val;
        integer tolerance;
        integer ii;
        integer sign_a, sign_b, exp_a, exp_b;
        begin
            $display("");
            $display("  ─────────────────────────────────────────────────────");
            $display("  Test #%0d: %s", test_count + 1, test_name);
            $display("  ─────────────────────────────────────────────────────");
            
            // 打印输入向量（只显示前4个元素作为示例）
            $display("  Input Vectors (showing first 4 of %0d elements):", VECTOR_SIZE);
            for (ii = 0; ii < 4 && ii < VECTOR_SIZE; ii = ii + 1) begin
                sign_a = test_a[ii*DATA_WIDTH + DATA_WIDTH - 1];
                exp_a  = test_a[ii*DATA_WIDTH +: EXP_WIDTH];
                sign_b = test_b[ii*DATA_WIDTH + DATA_WIDTH - 1];
                exp_b  = test_b[ii*DATA_WIDTH +: EXP_WIDTH];
                $display("    [%0d] vec_a=%s2^%0d, vec_b=%s2^%0d", 
                         ii, sign_a ? "-" : "+", exp_a, sign_b ? "-" : "+", exp_b);
            end
            if (VECTOR_SIZE > 4) $display("    ... (remaining %0d elements)", VECTOR_SIZE - 4);
            
            $display("  Accumulate: %s", do_accum ? "Yes (add to previous)" : "No (clear)");
            if (do_accum) $display("  Previous Result: %0d", prev_result);
            
            // 计算期望值
            exp_val = lns_madam_reference(test_a, test_b);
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
            
            // 等待结果 (流水线深度为6，需要确保数据稳定)
            wait(valid_out == 1);
            @(posedge clk);  // 等待下一个时钟上升沿，此时result已稳定
            #1;  // 小延迟以避免采样竞争
            
            // 验证结果
            test_count = test_count + 1;
            tolerance = 0;  // LNS-Madam should be exact for its own algorithm
            
            $display("  ─────────────────────────────────────────────────────");
            $display("  Results:");
            $display("    DUT Output    : %0d (0x%h)", $signed(result), result);
            $display("    Expected      : %0d (0x%h)", exp_val, exp_val);
            $display("    Difference    : %0d", $signed(result) - exp_val);
            $display("    Overflow Flag : %b", overflow);
            
            if (result == exp_val || 
                ((result >= (exp_val - tolerance)) && (result <= (exp_val + tolerance)))) begin
                $display("    Status        : ✓ PASSED");
            end else begin
                $display("    Status        : ✗ FAILED");
                error_count = error_count + 1;
            end
            $display("  ─────────────────────────────────────────────────────");
            
            expected_result = result;
        end
    endtask
    
    //==========================================================================
    // 测试序列
    //==========================================================================
    integer i;
    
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
        $display("LNS-Madam Vector MAC Unit - Correct Verification");
        $display("========================================================================");
        $display("Configuration:");
        $display("  VECTOR_SIZE  = %0d", VECTOR_SIZE);
        $display("  DATA_WIDTH   = %0d", DATA_WIDTH);
        $display("  EXP_WIDTH    = %0d", EXP_WIDTH);
        $display("  BASE_FACTOR  = %0d (B)", BASE_FACTOR);
        $display("  ACCUM_WIDTH  = %0d", ACCUM_WIDTH);
        $display("");
        $display("Algorithm: result = Σ[(floor(exp_prod/B) << (exp_prod mod B))]");
        $display("========================================================================\n");
        
        // 复位
        #(CLK_PERIOD*5);
        rst_n = 1;
        #(CLK_PERIOD*2);
        
        //======================================================================
        // Test Case 1: 简单测试 - 所有元素相同
        //======================================================================
        $display("[%0t] Test Case 1: Uniform Values", $time);
        
        for (i = 0; i < VECTOR_SIZE; i = i + 1) begin
            vec_a[i*DATA_WIDTH +: DATA_WIDTH] = make_lns(0, get_exp_medium());
            vec_b[i*DATA_WIDTH +: DATA_WIDTH] = make_lns(0, get_exp_small());
        end
        
        send_and_verify(vec_a, vec_b, 0, 0, "Test 1.1: Uniform values (medium+small exp)");
        #(CLK_PERIOD*10);  // 增加测试间隔，确保流水线清空
        
        //======================================================================
        // Test Case 2: 不同指数值
        //======================================================================
        $display("\n[%0t] Test Case 2: Different Exponents", $time);
        
        for (i = 0; i < VECTOR_SIZE; i = i + 1) begin
            if (i < 4) begin
                vec_a[i*DATA_WIDTH +: DATA_WIDTH] = make_lns(0, get_exp_medium());
                vec_b[i*DATA_WIDTH +: DATA_WIDTH] = make_lns(0, get_exp_medium());
            end else if (i < 8) begin
                vec_a[i*DATA_WIDTH +: DATA_WIDTH] = make_lns(0, get_exp_large());
                vec_b[i*DATA_WIDTH +: DATA_WIDTH] = make_lns(0, get_exp_small());
            end else if (i < 12) begin
                vec_a[i*DATA_WIDTH +: DATA_WIDTH] = make_lns(0, get_exp_medium());
                vec_b[i*DATA_WIDTH +: DATA_WIDTH] = make_lns(0, get_exp_small());
            end else begin
                vec_a[i*DATA_WIDTH +: DATA_WIDTH] = make_lns(0, get_exp_large());
                vec_b[i*DATA_WIDTH +: DATA_WIDTH] = make_lns(0, 1);
            end
        end
        
        send_and_verify(vec_a, vec_b, 0, 0, "Test 2.1: Mixed exponents");
        #(CLK_PERIOD*10);
        
        //======================================================================
        // Test Case 3: 符号测试
        //======================================================================
        $display("\n[%0t] Test Case 3: Signed Values", $time);
        
        // 3a: 全正数
        for (i = 0; i < VECTOR_SIZE; i = i + 1) begin
            vec_a[i*DATA_WIDTH +: DATA_WIDTH] = make_lns(0, get_exp_large());  // +
            vec_b[i*DATA_WIDTH +: DATA_WIDTH] = make_lns(0, get_exp_small());  // +
        end
        send_and_verify(vec_a, vec_b, 0, 0, "Test 3.1: All positive");
        #(CLK_PERIOD*10);
        
        // 3b: 半正半负（应该接近零）
        for (i = 0; i < VECTOR_SIZE; i = i + 1) begin
            if (i < VECTOR_SIZE/2)
                vec_a[i*DATA_WIDTH +: DATA_WIDTH] = make_lns(0, get_exp_large());  // +
            else
                vec_a[i*DATA_WIDTH +: DATA_WIDTH] = make_lns(1, get_exp_large());  // -
            vec_b[i*DATA_WIDTH +: DATA_WIDTH] = make_lns(0, get_exp_small());
        end
        send_and_verify(vec_a, vec_b, 0, 0, "Test 3.2: Half positive, half negative");
        #(CLK_PERIOD*10);
        
        // 3c: 负数乘法
        for (i = 0; i < VECTOR_SIZE; i = i + 1) begin
            vec_a[i*DATA_WIDTH +: DATA_WIDTH] = make_lns(1, get_exp_medium());  // -
            vec_b[i*DATA_WIDTH +: DATA_WIDTH] = make_lns(1, get_exp_small());  // -
        end
        send_and_verify(vec_a, vec_b, 0, 0, "Test 3.3: Negative × Negative = Positive");
        #(CLK_PERIOD*10);
        
        //======================================================================
        // Test Case 4: 累加功能
        //======================================================================
        $display("\n[%0t] Test Case 4: Accumulation", $time);
        
        // 第一次: 不累加
        for (i = 0; i < VECTOR_SIZE; i = i + 1) begin
            vec_a[i*DATA_WIDTH +: DATA_WIDTH] = make_lns(0, get_exp_medium());
            vec_b[i*DATA_WIDTH +: DATA_WIDTH] = make_lns(0, get_exp_medium());
        end
        send_and_verify(vec_a, vec_b, 0, 0, "Test 4.1: First MAC (clear)");
        #(CLK_PERIOD*10);
        
        // 第二次: 累加
        for (i = 0; i < VECTOR_SIZE; i = i + 1) begin
            vec_a[i*DATA_WIDTH +: DATA_WIDTH] = make_lns(0, get_exp_small());
            vec_b[i*DATA_WIDTH +: DATA_WIDTH] = make_lns(0, get_exp_small());
        end
        send_and_verify(vec_a, vec_b, 1, expected_result, "Test 4.2: Second MAC (accumulate)");
        #(CLK_PERIOD*10);
        
        // 第三次: 再次累加
        for (i = 0; i < VECTOR_SIZE; i = i + 1) begin
            vec_a[i*DATA_WIDTH +: DATA_WIDTH] = make_lns(0, get_exp_medium());
            vec_b[i*DATA_WIDTH +: DATA_WIDTH] = make_lns(0, 1);
        end
        send_and_verify(vec_a, vec_b, 1, expected_result, "Test 4.3: Third MAC (accumulate)");
        #(CLK_PERIOD*10);
        
        //======================================================================
        // Test Case 5: 边界值
        //======================================================================
        $display("\n[%0t] Test Case 5: Boundary Values", $time);
        
        // 5a: 小指数 (可能导致 q=0)
        for (i = 0; i < VECTOR_SIZE; i = i + 1) begin
            vec_a[i*DATA_WIDTH +: DATA_WIDTH] = make_lns(0, 1);
            vec_b[i*DATA_WIDTH +: DATA_WIDTH] = make_lns(0, 1);
        end
        send_and_verify(vec_a, vec_b, 0, 0, "Test 5.1: Small exponents (exp=2)");
        #(CLK_PERIOD*10);
        
        // 5b: 零指数
        for (i = 0; i < VECTOR_SIZE; i = i + 1) begin
            vec_a[i*DATA_WIDTH +: DATA_WIDTH] = make_lns(0, 0);
            vec_b[i*DATA_WIDTH +: DATA_WIDTH] = make_lns(0, 0);
        end
        send_and_verify(vec_a, vec_b, 0, 0, "Test 5.2: Zero exponents");
        #(CLK_PERIOD*10);
        
        // 5c: 大指数值（但不溢出）
        if (EXP_WIDTH >= 2) begin
            for (i = 0; i < VECTOR_SIZE; i = i + 1) begin
                vec_a[i*DATA_WIDTH +: DATA_WIDTH] = make_lns(0, get_exp_large());
                vec_b[i*DATA_WIDTH +: DATA_WIDTH] = make_lns(0, get_exp_large());
            end
            send_and_verify(vec_a, vec_b, 0, 0, "Test 5.3: Large exponents (safe range)");
            #(CLK_PERIOD*10);
        end
        
        //======================================================================
        // 测试总结
        //======================================================================
        #(CLK_PERIOD*10);
        $display("\n========================================================================");
        $display("Test Summary");
        $display("========================================================================");
        $display("Configuration: DW=%0d, EW=%0d, B=%0d, AW=%0d", 
                 DATA_WIDTH, EXP_WIDTH, BASE_FACTOR, ACCUM_WIDTH);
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
    // 波形转储（已禁用以提高性能）
    //==========================================================================
    // initial begin
    //     $dumpfile("../output/lns_madam_mac_tb_correct.vcd");
    //     $dumpvars(0, lns_madam_mac_tb);
    // end
    
    //==========================================================================
    // 超时保护
    //==========================================================================
    initial begin
        #200000;  // 200us timeout
        $display("\n[ERROR] Simulation timeout!");
        $finish;
    end

endmodule

