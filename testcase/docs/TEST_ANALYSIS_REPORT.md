# LNS-Madam 测试分析报告

## 执行总结

经过深入分析测试脚本、testbench 和源代码，发现了以下重要问题：

---

## 问题1: 原始测试用例的问题 ✓ 已解决

### 问题描述
原始 `lns_madam_mac_tb.v` 使用硬编码的 8-bit 测试向量：
```verilog
vec_a[i*DATA_WIDTH +: DATA_WIDTH] = 8'h05;  // 硬编码
vec_b[i*DATA_WIDTH +: DATA_WIDTH] = 8'h03;  // 硬编码
```

当 DATA_WIDTH 改变时（4, 8, 16, 32），这些值不会相应调整，导致：
- DATA_WIDTH=4 时，8'h05 会被截断
- 测试向量不能正确反映不同配置的特性

### 解决方案
修改 testbench 支持编译时参数覆盖：
```verilog
`ifdef DATA_WIDTH
    parameter DATA_WIDTH = `DATA_WIDTH;
`else
    parameter DATA_WIDTH = 8;
`endif
```

并使用函数动态构造测试向量：
```verilog
function [DATA_WIDTH-1:0] make_lns;
    input sign;
    input [EXP_WIDTH-1:0] exp;
    begin
        make_lns = {sign, exp};
    end
endfunction
```

---

## 问题2: 对算法的理解错误 ✓ 已纠正

### 错误理解
最初认为 LNS-Madam 计算的是：
```
result = Σ ±2^(exp_a[i] + exp_b[i])
```

### 正确理解
LNS-Madam 使用**商-余数近似算法**，实际计算的是：
```
result = Σ ±(floor(exp_prod[i] / B) × 2^(exp_prod[i] mod B))
       = Σ ±(quotient[i] << remainder[i])
```

### 关键区别
这是一个**近似算法**，不是精确的 LNS 运算！

#### 示例（B=4, exp_prod=6）:
- 理论 LNS 值: 2^6 = 64
- LNS-Madam 值: floor(6/4) << (6%4) = 1 << 2 = 4
- **误差: 60**

### 为什么这样设计？
1. **硬件简化**: 不需要大量移位器和宽数据通路
2. **低功耗**: 只需简单的除法（右移）和小数值运算
3. **适合深度学习**: 可以容忍近似误差

---

## 问题3: 设计实现不完整 ❌ **这是核心问题！**

### 问题描述
在 `src/reduction_tree_bank.v` 第76-83行：

```verilog
// 注意: 实际上根据余数独热码，每个树只累加对应余数的元素
// 这里简化为对所有元素求和，实际应该根据 remainder_onehot 选择性累加
for (b = 0; b < BASE_FACTOR; b = b + 1) begin
    tree_sum[b] = {OUTPUT_WIDTH{1'b0}};
    for (v = 0; v < VECTOR_SIZE; v = v + 1) begin
        // ❌ 错误: 所有树都累加所有元素！
        tree_sum[b] = tree_sum[b] + quotient_array[v];
    end
end
```

### 正确的算法应该是

每个 bin (余数值 r) 对应一个加法树：
- **bin 0**: 只累加余数为 0 的元素的商
- **bin 1**: 只累加余数为 1 的元素的商  
- **bin 2**: 只累加余数为 2 的元素的商
- **bin 3**: 只累加余数为 3 的元素的商

然后在 `constant_dotproduct.v` 中：
- 每个商根据其 bin 编号左移 (bin_0<<0, bin_1<<1, bin_2<<2, bin_3<<3)
- 与余数独热编码进行点积选择

### 当前实现的问题

1. **reduction_tree_bank.v**: 没有接收 `remainder_onehot` 输入
2. **所有树累加所有元素**: 没有根据余数进行选择性累加
3. **constant_dotproduct.v**: 试图用独热编码选择，但已经太晚了

### 为什么测试失败

由于所有 B 个树的输出都是相同的（都是所有商的和），后续的点积操作无法正确工作，导致：
- 结果值不正确
- 无法通过验证测试

---

## 问题4: 测试策略

### 已完成的测试工具

1. **test_all_datawidths.sh**: 基础功能测试
   - ✓ 编译通过
   - ✓ 运行不出错
   - ❌ 无正确性验证

2. **lns_madam_mac_tb_verified.v**: 第一次尝试验证
   - ✓ 使用参考模型
   - ❌ 参考模型错误（使用了精确 LNS 公式）

3. **lns_madam_mac_tb_correct.v**: 正确的验证
   - ✓ 使用正确的 LNS-Madam 算法
   - ✓ 参考模型正确
   - ❌ 发现设计实现问题

4. **ALGORITHM_ANALYSIS.md**: 算法文档
   - ✓ 详细解释 LNS-Madam 算法
   - ✓ 与精确 LNS 的区别
   - ✓ 正确的验证方法

---

## 测试输入向量构造

### LNS 格式
```
[sign(1 bit) | exponent(EXP_WIDTH bits)]
实际值 = (-1)^sign × 2^exp
```

### 测试向量示例
```verilog
// 正数: 2^5 = 32
make_lns(0, 5) → [0|00101]

// 负数: -2^3 = -8
make_lns(1, 3) → [1|00011]

// 零指数: 2^0 = 1
make_lns(0, 0) → [0|00000]
```

### 测试场景覆盖
1. ✓ 统一值测试
2. ✓ 混合指数测试
3. ✓ 符号测试（正、负、混合）
4. ✓ 累加功能测试
5. ✓ 边界值测试（小指数、零、大指数）

---

## 正确性验证方法

### 参考模型（SystemVerilog/Verilog）
```verilog
function integer lns_madam_reference;
    // 1. 提取符号和指数
    sign_prod = sign_a ^ sign_b;
    exp_prod  = exp_a + exp_b;
    
    // 2. 商-余数分解
    quotient  = exp_prod / BASE_FACTOR;
    remainder = exp_prod % BASE_FACTOR;
    
    // 3. 符号处理
    if (sign_prod) quotient = -quotient;
    
    // 4. 移位
    shifted_q = quotient << remainder;
    
    // 5. 累加
    sum = sum + shifted_q;
endfunction
```

### 验证流程
```
1. 生成测试向量 (vec_a, vec_b)
2. 使用参考模型计算期望值
3. 发送向量到 DUT
4. 比较 DUT 输出与期望值
5. 报告结果（通过/失败）
```

---

## 建议的修复方案

### 方案1: 修复 reduction_tree_bank.v

需要修改 `reduction_tree_bank` 模块：

```verilog
module reduction_tree_bank #(
    ...
) (
    input  wire [VECTOR_SIZE*INPUT_WIDTH-1:0]       quotient_in,
    input  wire [VECTOR_SIZE*BASE_FACTOR-1:0]       remainder_onehot,  // 新增!
    output reg  [BASE_FACTOR*OUTPUT_WIDTH-1:0]      quotient_out,
    ...
);

always @(*) begin
    // 解包输入
    for (v = 0; v < VECTOR_SIZE; v = v + 1) begin
        quotient_array[v] = quotient_in[v*INPUT_WIDTH +: INPUT_WIDTH];
        remainder_oh[v] = remainder_onehot[v*BASE_FACTOR +: BASE_FACTOR];
    end
    
    // 每个 bin 只累加对应余数的商
    for (b = 0; b < BASE_FACTOR; b = b + 1) begin
        tree_sum[b] = {OUTPUT_WIDTH{1'b0}};
        for (v = 0; v < VECTOR_SIZE; v = v + 1) begin
            // 只有当余数匹配时才累加
            if (remainder_oh[v][b]) begin
                tree_sum[b] = tree_sum[b] + quotient_array[v];
            end
        end
    end
end
```

### 方案2: 重新设计架构

可能需要重新考虑整个数据流，确保：
1. 余数独热编码及时传递到约简树
2. 流水线对齐正确
3. 每个模块职责清晰

---

## 参数配置正确性

### 测试配置

| DATA_WIDTH | EXP_WIDTH | BASE_FACTOR | ACCUM_WIDTH | 状态 |
|------------|-----------|-------------|-------------|------|
| 4          | 3         | 2           | 16          | ✓ 编译通过 |
| 8          | 7         | 4           | 32          | ✓ 编译通过 |
| 16         | 15        | 8           | 48          | ✓ 编译通过 |
| 32         | 31        | 16          | 64          | ✓ 编译通过 |

### 参数关系验证
- ✓ DATA_WIDTH = 1 (sign) + EXP_WIDTH
- ✓ BASE_FACTOR = 2^n (2, 4, 8, 16)
- ✓ ACCUM_WIDTH 足够大防止溢出
- ✓ EXP_WIDTH = DATA_WIDTH - 1

---

## 总结

### 已验证的部分
1. ✓ 编译系统正确
2. ✓ 参数配置正确
3. ✓ 测试框架完整
4. ✓ LNS-Madam 算法理解正确

### 发现的问题
1. ❌ **reduction_tree_bank.v 实现不完整**
2. ❌ 没有根据余数进行选择性累加
3. ❌ 测试无法通过（设计问题，非测试问题）

### 下一步行动
1. 修复 `reduction_tree_bank.v` 的实现
2. 更新 `lns_madam_vector_mac.v` 的连线
3. 重新运行验证测试
4. 确保所有配置测试通过

---

## 文件清单

### 测试相关文件
- `lns_madam_mac_tb.v` - 基础测试（已修改支持参数）
- `lns_madam_mac_tb_verified.v` - 第一次验证尝试
- `lns_madam_mac_tb_correct.v` - 正确算法验证
- `test_all_datawidths.sh` - 多配置测试脚本（基础版）
- `test_all_verified.sh` - 多配置测试脚本（验证版1）
- `test_all_correct.sh` - 多配置测试脚本（验证版2）

### 文档文件
- `ALGORITHM_ANALYSIS.md` - 算法详细分析
- `TEST_ANALYSIS_REPORT.md` - 本报告

### 源代码文件（需要修复）
- `src/reduction_tree_bank.v` - **需要修复**
- `src/lns_madam_vector_mac.v` - 可能需要更新连线
- 其他模块: ✓ 正确

---

**报告生成时间**: 2025-10-15  
**测试状态**: 发现设计问题，需要修复后重新测试

