/*******************************************************************************
 * Module: constant_dotproduct
 * 
 * Description:
 *   常数点积模块 - 根据论文 Fig.6
 *   将约简后的商左移并求和
 *   
 *   工作原理:
 *   1. 从约简树接收 B 个约简后的商值 (每个已按余数分组累加)
 *      - reduced_quotient[0] = 余数为0的所有商之和
 *      - reduced_quotient[1] = 余数为1的所有商之和
 *      - ...
 *   2. 每个商根据其 bin 索引进行左移: shifted[b] = reduced_quotient[b] << b
 *   3. 累加所有移位后的商: result = Σ(reduced_quotient[b] << b)
 *
 * Parameters:
 *   BASE_FACTOR  - 基数因子 B
 *   QUOT_WIDTH   - 约简后商的位宽
 *   ACCUM_WIDTH  - 累加器位宽
 *
 * Pipeline: 2 级
 ******************************************************************************/

module constant_dotproduct #(
    parameter VECTOR_SIZE  = 16,  // 保留以兼容接口
    parameter BASE_FACTOR  = 4,
    parameter QUOT_WIDTH   = 11,
    parameter ACCUM_WIDTH  = 32
) (
    input  wire                                  clk,
    input  wire                                  rst_n,
    input  wire                                  valid_in,
    
    // 来自约简树的 B 个约简后的商
    input  wire [BASE_FACTOR*QUOT_WIDTH-1:0]     reduced_quotient,
    
    // 余数独热编码 (保留以兼容接口，但不使用)
    input  wire [VECTOR_SIZE*BASE_FACTOR-1:0]    remainder_onehot,
    
    // 输出
    output reg  [ACCUM_WIDTH-1:0]                result,
    output reg                                   valid_out
);

    //==========================================================================
    // 内部信号
    //==========================================================================
    reg signed [QUOT_WIDTH-1:0]   quotient_array [0:BASE_FACTOR-1];
    
    // Stage 1: 移位后的商
    reg signed [ACCUM_WIDTH-1:0]  shifted_quotient [0:BASE_FACTOR-1];
    reg                           valid_stage1;
    
    // Stage 2: 求和结果
    reg signed [ACCUM_WIDTH-1:0]  sum_result;
    
    //==========================================================================
    // 解包输入数据
    //==========================================================================
    integer i;
    always @(*) begin
        // 解包约简后的商
        for (i = 0; i < BASE_FACTOR; i = i + 1) begin
            quotient_array[i] = reduced_quotient[i*QUOT_WIDTH +: QUOT_WIDTH];
        end
    end
    
    //==========================================================================
    // Stage 1: 商左移 (乘以 2^r)
    //==========================================================================
    integer b;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            for (b = 0; b < BASE_FACTOR; b = b + 1) begin
                shifted_quotient[b] <= {ACCUM_WIDTH{1'b0}};
            end
            valid_stage1 <= 1'b0;
        end else begin
            // 每个商根据其 bin 索引进行左移
            // bin 0: << 0 (2^0 = 1)
            // bin 1: << 1 (2^1 = 2)
            // bin 2: << 2 (2^2 = 4)
            // bin 3: << 3 (2^3 = 8)
            for (b = 0; b < BASE_FACTOR; b = b + 1) begin
                shifted_quotient[b] <= {{(ACCUM_WIDTH-QUOT_WIDTH){quotient_array[b][QUOT_WIDTH-1]}}, quotient_array[b]} << b;
            end
            valid_stage1 <= valid_in;
        end
    end
    
    //==========================================================================
    // Stage 2: 求和所有移位后的商
    //==========================================================================
    integer k;
    
    always @(*) begin
        sum_result = {ACCUM_WIDTH{1'b0}};
        
        // 累加所有 BASE_FACTOR 个移位后的商
        // result = Σ(reduced_quotient[b] << b) for b in 0..BASE_FACTOR-1
        for (k = 0; k < BASE_FACTOR; k = k + 1) begin
            sum_result = sum_result + shifted_quotient[k];
        end
    end
    
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            result    <= {ACCUM_WIDTH{1'b0}};
            valid_out <= 1'b0;
        end else begin
            result    <= sum_result;
            valid_out <= valid_stage1;
        end
    end

endmodule

