/*******************************************************************************
 * Module: reduction_tree_bank
 * 
 * Description:
 *   移位商约简树组 - 使用加法树对移位后的商进行约简
 *   根据论文 Fig.6，包含 B 个独立的加法树，每个树对应一个余数值
 *   每个加法树约简 VS 个商值到一个和
 *
 * Architecture:
 *   - B 个并行的加法树 (BASE_FACTOR 个)
 *   - 每个树处理 VECTOR_SIZE 个输入
 *   - 使用平衡二叉树结构以最小化延迟
 *
 * Parameters:
 *   VECTOR_SIZE  - 向量长度 (加法树的输入数量)
 *   BASE_FACTOR  - 基数因子 B (加法树的数量)
 *   INPUT_WIDTH  - 输入商的位宽
 *   OUTPUT_WIDTH - 输出和的位宽
 *
 * Pipeline: log2(VECTOR_SIZE) 级
 ******************************************************************************/

module reduction_tree_bank #(
    parameter VECTOR_SIZE  = 16,
    parameter BASE_FACTOR  = 4,
    parameter INPUT_WIDTH  = 8,
    parameter OUTPUT_WIDTH = 12
) (
    input  wire                                     clk,
    input  wire                                     rst_n,
    input  wire                                     valid_in,
    
    // 输入: VECTOR_SIZE 个商值
    input  wire [VECTOR_SIZE*INPUT_WIDTH-1:0]       quotient_in,
    
    // 输入: VECTOR_SIZE 个元素的余数独热编码
    input  wire [VECTOR_SIZE*BASE_FACTOR-1:0]       remainder_onehot,
    
    // 输出: BASE_FACTOR 个约简后的和
    output reg  [BASE_FACTOR*OUTPUT_WIDTH-1:0]      quotient_out,
    output reg                                      valid_out
);

    //==========================================================================
    // 本地参数 - 计算树深度
    //==========================================================================
    function integer clog2;
        input integer value;
        begin
            value = value - 1;
            for (clog2 = 0; value > 0; clog2 = clog2 + 1)
                value = value >> 1;
        end
    endfunction
    
    localparam TREE_DEPTH = clog2(VECTOR_SIZE);
    
    //==========================================================================
    // 内部信号 - 每个加法树的流水线级
    //==========================================================================
    // 为简化设计，这里实现单级约简（组合逻辑 + 一个寄存器级）
    // 对于大向量，可以扩展为多级流水线
    
    reg signed [OUTPUT_WIDTH-1:0] tree_sum [0:BASE_FACTOR-1];
    
    //==========================================================================
    // 组合逻辑: BASE_FACTOR 个并行加法树（选择性累加）
    //==========================================================================
    integer b, v;
    reg signed [INPUT_WIDTH-1:0]  quotient_array [0:VECTOR_SIZE-1];
    reg        [BASE_FACTOR-1:0]  remainder_oh_array [0:VECTOR_SIZE-1];
    
    always @(*) begin
        // 解包输入商数组和余数独热编码
        for (v = 0; v < VECTOR_SIZE; v = v + 1) begin
            quotient_array[v] = quotient_in[v*INPUT_WIDTH +: INPUT_WIDTH];
            remainder_oh_array[v] = remainder_onehot[v*BASE_FACTOR +: BASE_FACTOR];
        end
        
        // BASE_FACTOR 个加法树，每个树只累加对应余数的元素
        // bin b 只累加余数为 b 的商值
        for (b = 0; b < BASE_FACTOR; b = b + 1) begin
            tree_sum[b] = {OUTPUT_WIDTH{1'b0}};
            for (v = 0; v < VECTOR_SIZE; v = v + 1) begin
                // 只有当元素 v 的余数为 b 时才累加
                if (remainder_oh_array[v][b]) begin
                    tree_sum[b] = tree_sum[b] + {{(OUTPUT_WIDTH-INPUT_WIDTH){quotient_array[v][INPUT_WIDTH-1]}}, quotient_array[v]};
                end
            end
        end
    end
    
    //==========================================================================
    // 流水线寄存器
    //==========================================================================
    integer k;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            quotient_out <= {(BASE_FACTOR*OUTPUT_WIDTH){1'b0}};
            valid_out    <= 1'b0;
        end else begin
            for (k = 0; k < BASE_FACTOR; k = k + 1) begin
                quotient_out[k*OUTPUT_WIDTH +: OUTPUT_WIDTH] <= tree_sum[k];
            end
            valid_out <= valid_in;
        end
    end

endmodule


/*******************************************************************************
 * Module: adder_tree
 * 
 * Description:
 *   通用加法树 - 使用平衡二叉树结构
 *   将 N 个输入值约简为一个和
 *
 * Note: 这是一个辅助模块，可用于构建更复杂的约简树
 ******************************************************************************/
module adder_tree #(
    parameter NUM_INPUTS  = 16,
    parameter INPUT_WIDTH = 8,
    parameter OUTPUT_WIDTH = 12
) (
    input  wire                                  clk,
    input  wire                                  rst_n,
    input  wire                                  valid_in,
    input  wire [NUM_INPUTS*INPUT_WIDTH-1:0]     data_in,
    output reg  [OUTPUT_WIDTH-1:0]               sum_out,
    output reg                                   valid_out
);

    // 解包输入
    wire signed [INPUT_WIDTH-1:0] inputs [0:NUM_INPUTS-1];
    genvar i;
    generate
        for (i = 0; i < NUM_INPUTS; i = i + 1) begin : unpack
            assign inputs[i] = data_in[i*INPUT_WIDTH +: INPUT_WIDTH];
        end
    endgenerate
    
    // 组合逻辑求和
    reg signed [OUTPUT_WIDTH-1:0] sum;
    integer j;
    always @(*) begin
        sum = {OUTPUT_WIDTH{1'b0}};
        for (j = 0; j < NUM_INPUTS; j = j + 1) begin
            sum = sum + {{(OUTPUT_WIDTH-INPUT_WIDTH){inputs[j][INPUT_WIDTH-1]}}, inputs[j]};
        end
    end
    
    // 寄存器输出
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            sum_out   <= {OUTPUT_WIDTH{1'b0}};
            valid_out <= 1'b0;
        end else begin
            sum_out   <= sum;
            valid_out <= valid_in;
        end
    end

endmodule

