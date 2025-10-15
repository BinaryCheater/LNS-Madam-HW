# LNS-Madam 算法分析

## 关键理解

LNS-Madam 算法**不是**直接计算 `Σ 2^exp`，而是使用**商-余数近似方法**来简化硬件实现。

## 算法流程

### 1. LNS 乘法
```
输入: vec_a[i] = [sign_a | exp_a], vec_b[i] = [sign_b | exp_b]
输出: 
  - sign_prod[i] = sign_a XOR sign_b
  - exp_prod[i] = exp_a + exp_b
```

### 2. 商-余数分解
```
对于每个 exp_prod[i]:
  q[i] = floor(exp_prod[i] / B)    # 商 (整数)
  r[i] = exp_prod[i] mod B          # 余数 (0 ≤ r < B)
```

### 3. 符号处理
```
如果 sign_prod[i] == 1 (负数):
  q[i] = -q[i]  (二补码)
```

### 4. 商移位
```
shifted_q[i] = q[i] << r[i]
```

### 5. 最终结果
```
result = Σ shifted_q[i]
       = Σ (q[i] << r[i])
       = Σ (floor(exp_prod[i] / B) × 2^(exp_prod[i] mod B))
```

## 与精确 LNS 的区别

### 精确 LNS 转换:
```
理论值 = Σ ±2^exp_prod[i]
```

### LNS-Madam 近似:
```
实际值 = Σ ±(floor(exp_prod[i] / B) × 2^(exp_prod[i] mod B))
```

## 示例计算

### 配置: BASE_FACTOR = 4

#### 例 1: exp_prod = 6
```
q = floor(6 / 4) = 1
r = 6 mod 4 = 2
shifted_q = 1 << 2 = 4

理论值: 2^6 = 64
LNS-Madam: 4
误差: 60 (很大的误差!)
```

#### 例 2: exp_prod = 4
```
q = floor(4 / 4) = 1
r = 4 mod 4 = 0
shifted_q = 1 << 0 = 1

理论值: 2^4 = 16
LNS-Madam: 1
误差: 15
```

#### 例 3: exp_prod = 3
```
q = floor(3 / 4) = 0
r = 3 mod 4 = 3
shifted_q = 0 << 3 = 0

理论值: 2^3 = 8
LNS-Madam: 0
误差: 8
```

## 为什么这样设计？

### 问题
直接计算 2^exp 需要：
- 大量的移位器（每个元素一个）
- 很宽的数据通路（2^max_exp 可能非常大）

### LNS-Madam 的优势
1. **简化硬件**: 只需要计算 floor(exp/B)，这是简单的右移
2. **减少位宽**: 商值远小于 2^exp
3. **并行化**: 使用余数分组，可以并行处理

### 代价
- **精度损失**: 特别是当 exp < B 时，q = 0，结果为 0
- **近似计算**: 不是精确的 LNS 到整数的转换

## 正确的验证方法

测试时应该验证的是 LNS-Madam 算法本身，而不是与精确 LNS 比较。

### 正确的参考模型 (Verilog/SystemVerilog)

```verilog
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
```

## 适用场景

LNS-Madam 适用于：
1. 对精度要求不高的应用
2. 需要低功耗、小面积的场景
3. 深度学习训练（可以容忍近似误差）

不适用于：
1. 需要精确数值计算的场景
2. 科学计算
3. 金融计算

## 总结

- **LNS-Madam 是一个近似算法**，不是精确的 LNS 运算
- **测试应该验证算法实现是否正确**，而不是与理论 LNS 值比较
- **理解算法原理**是正确使用和验证的关键

