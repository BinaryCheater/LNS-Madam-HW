# LNS-Madam Vector MAC Unit 模块层次结构

## 模块层次树

```
lns_madam_vector_mac (顶层)
├── lns_vector_multiplier (Stage 1)
│   └── 功能: LNS 乘法 (指数加法 + 符号异或)
│
├── quotient_remainder_processor (Stage 2)
│   └── 功能: 商/余数计算与独热编码
│
├── reduction_tree_bank (Stage 3)
│   ├── adder_tree (内部模块 x B)
│   └── 功能: B 个并行加法树约简
│
├── constant_dotproduct (Stage 4)
│   └── 功能: 常数点积运算
│
└── partial_sum_accumulator (Stage 5)
    └── 功能: 部分和累加
```

## 模块详细说明

### 1. lns_madam_vector_mac
**文件**: `lns_madam_vector_mac.v`

**功能**: 顶层模块，集成所有子模块并管理流水线

**参数**:
- `VECTOR_SIZE`: 向量长度 (默认: 16)
- `DATA_WIDTH`: LNS 数据位宽 (默认: 8)
- `EXP_WIDTH`: 指数位宽 (默认: 7)
- `BASE_FACTOR`: 基数因子 B (默认: 4)
- `ACCUM_WIDTH`: 累加器位宽 (默认: 32)

**端口**:
```verilog
input  clk                                    // 时钟
input  rst_n                                  // 异步低电平复位
input  valid_in                               // 输入有效信号
input  [VECTOR_SIZE*DATA_WIDTH-1:0] vec_a     // 向量 A (如权重)
input  [VECTOR_SIZE*DATA_WIDTH-1:0] vec_b     // 向量 B (如激活)
input  accumulate                             // 累加控制
output [ACCUM_WIDTH-1:0] result               // 结果
output valid_out                              // 输出有效
output overflow                               // 溢出标志
```

**时序**:
- 输入到输出延迟: 6 个时钟周期
- 吞吐量: 每周期 1 个向量对 (流水线填满后)

---

### 2. lns_vector_multiplier
**文件**: `lns_vector_multiplier.v`

**功能**: 执行 LNS 格式的向量乘法

**算法**:
```
对于 LNS 乘法: a × b
  指数: exp_out = exp_a + exp_b
  符号: sign_out = sign_a XOR sign_b
```

**参数**:
- `VECTOR_SIZE`: 向量长度
- `DATA_WIDTH`: LNS 数据位宽
- `EXP_WIDTH`: 指数位宽

**输入格式**:
```
LNS 数据 [DATA_WIDTH-1:0]:
  [DATA_WIDTH-1]     : 符号位
  [EXP_WIDTH-1:0]    : 指数位
```

**延迟**: 1 周期

---

### 3. quotient_remainder_processor
**文件**: `quotient_remainder_processor.v`

**功能**: 计算商和余数，并对余数进行独热编码

**算法**:
```
商: q = floor(exp / BASE_FACTOR)
余数: r = exp mod BASE_FACTOR
独热编码: onehot[r] = 1, 其他 = 0
```

**参数**:
- `VECTOR_SIZE`: 向量长度
- `EXP_WIDTH`: 指数位宽
- `BASE_FACTOR`: 基数因子 B

**特殊处理**:
- 负数商使用二补码表示
- 余数范围: [0, BASE_FACTOR-1]

**延迟**: 1 周期

---

### 4. reduction_tree_bank
**文件**: `reduction_tree_bank.v`

**功能**: 使用 B 个并行加法树约简移位后的商

**架构**:
- 包含 BASE_FACTOR 个独立的加法树
- 每个树约简 VECTOR_SIZE 个输入
- 使用平衡树结构最小化延迟

**参数**:
- `VECTOR_SIZE`: 输入数量
- `BASE_FACTOR`: 树的数量
- `INPUT_WIDTH`: 输入位宽
- `OUTPUT_WIDTH`: 输出位宽

**子模块**:
- `adder_tree`: 通用加法树 (可复用)

**延迟**: 1 周期

---

### 5. constant_dotproduct
**文件**: `constant_dotproduct.v`

**功能**: 根据余数独热码选择移位商并计算点积

**算法**:
```
对于每个 bin b ∈ [0, B-1]:
  shifted_quot[b] = reduced_quotient[b] << b
  
result = Σ(余数=r 的元素对应的 shifted_quot[r])
```

**参数**:
- `VECTOR_SIZE`: 向量长度
- `BASE_FACTOR`: Bin 数量
- `QUOT_WIDTH`: 商位宽
- `ACCUM_WIDTH`: 累加器位宽

**流水线**:
- Stage 1: 商左移
- Stage 2: 点积累加

**延迟**: 2 周期

---

### 6. partial_sum_accumulator
**文件**: `partial_sum_accumulator.v`

**功能**: 累加多次 MAC 运算的结果

**工作模式**:
- `accumulate = 0`: 清零模式，加载新数据
- `accumulate = 1`: 累加模式，累加到现有值

**特性**:
- 溢出检测: 监控符号位扩展
- 有符号累加: 支持正负数

**参数**:
- `ACCUM_WIDTH`: 累加器位宽

**延迟**: 1 周期

---

## 数据流图

```
输入向量 A (LNS) ────┐
                    ├─> [LNS 乘法] ──> 符号 + 指数
输入向量 B (LNS) ────┘                    │
                                        │
                                        ▼
                            [商余数处理] ──> 商 + 余数独热码
                                        │
                        ┌───────────────┴───────────────┐
                        │                               │
                        ▼                               │
                [约简树组] ──> 约简后的商                │
                        │                               │
                        └───────────────┬───────────────┘
                                        │
                                        ▼
                            [常数点积] ──> 点积结果
                                        │
                                        ▼
                            [部分和累加] ──> 最终结果 (整数)
```

## 流水线时序图

```
周期:  0    1    2    3    4    5    6    7
Data1: IN   S1   S2   S3   S4   S5   OUT  --
Data2: --   IN   S1   S2   S3   S4   S5   OUT
Data3: --   --   IN   S1   S2   S3   S4   S5

说明:
  IN  = 输入
  S1  = Stage 1 (LNS 乘法)
  S2  = Stage 2 (商余数)
  S3  = Stage 3 (约简)
  S4  = Stage 4 (点积)
  S5  = Stage 5 (累加)
  OUT = 输出有效
```

## 资源估算

基于典型配置 (VS=16, DATA_WIDTH=8, BASE_FACTOR=4):

| 模块 | 组合逻辑 | 寄存器 | 相对面积 |
|------|---------|--------|----------|
| lns_vector_multiplier | ~500 gates | 256 bits | 15% |
| quotient_remainder_processor | ~800 gates | 256 bits | 20% |
| reduction_tree_bank | ~2K gates | 256 bits | 35% |
| constant_dotproduct | ~1.5K gates | 256 bits | 25% |
| partial_sum_accumulator | ~200 gates | 64 bits | 5% |
| **总计** | **~5K gates** | **~1K bits** | **100%** |

*注意: 实际资源使用取决于综合工具和目标 FPGA/ASIC 工艺*

## 关键路径分析

最长组合路径通常出现在:
1. **constant_dotproduct** 模块的点积累加路径
2. **reduction_tree_bank** 模块的多级加法器

优化建议:
- 增加流水线级数以打断长路径
- 使用 CSA (Carry-Save Adder) 树结构
- 根据时序要求调整 BASE_FACTOR 参数

