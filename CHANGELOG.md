# 变更日志 (Changelog)

本文档记录 LNS-Madam Vector MAC Unit 项目的所有重要变更。

## [1.0.0] - 2025-10-15

### 新增 (Added)
- ✅ 完整的 LNS-Madam Vector MAC Unit 硬件实现
- ✅ 7 个 Verilog 模块 (1 个顶层 + 5 个流水线级 + 1 个辅助)
- ✅ 参数化配置系统 (`lns_madam_params.vh`)
- ✅ 完整的测试bench (`lns_madam_mac_tb.v`)
- ✅ 多平台仿真脚本支持:
  - Icarus Verilog
  - ModelSim/QuestaSim
  - Vivado
- ✅ 详细文档:
  - README.md (项目总览)
  - QUICKSTART.md (快速入门)
  - design_overview.md (设计总览)
  - module_hierarchy.md (模块层次)
  - FILELIST.txt (文件清单)

### 设计特性
- ⚡ 5 级流水线架构
- 📊 6 周期延迟
- 🔄 每周期 1 个向量对吞吐量
- 🎛️ 完全参数化 (位宽、向量长度、基数因子)
- 🛡️ 溢出检测
- 🔧 模块化设计

### 模块列表

#### 1. lns_madam_vector_mac.v
- 顶层模块
- 集成 5 个流水线级
- 流水线控制逻辑

#### 2. lns_vector_multiplier.v
- Stage 1: LNS 向量乘法
- 指数加法 + 符号异或

#### 3. quotient_remainder_processor.v
- Stage 2: 商余数处理
- 商计算、余数独热编码
- 二补码处理

#### 4. reduction_tree_bank.v
- Stage 3: 约简树组
- B 个并行加法树
- 包含通用 adder_tree 模块

#### 5. constant_dotproduct.v
- Stage 4: 常数点积
- 2 级内部流水线
- 移位选择逻辑

#### 6. partial_sum_accumulator.v
- Stage 5: 部分和累加器
- 支持累加/清零模式
- 溢出检测

#### 7. lns_madam_params.vh
- 参数配置头文件
- 3 种预定义配置
- 仿真/调试宏

### 仿真和测试

测试用例:
1. ✅ 基本 MAC 运算测试
2. ✅ 累加功能测试
3. ✅ 流水线连续数据测试
4. ✅ 符号运算测试 (正负数)

### 文档

新增文档:
- 架构说明
- 模块接口定义
- 使用示例
- 快速入门指南
- 设计权衡分析
- 性能对比

### 已知限制

1. **精度限制**: 
   - LNS 格式固有的量化误差
   - 低位数配置下精度损失较大

2. **BASE_FACTOR 限制**:
   - 当前实现要求 BASE_FACTOR 为 2 的幂
   - 推荐值: 2, 4, 8, 16

3. **流水线延迟**:
   - 固定 6 周期延迟
   - 不支持动态旁路

4. **余数处理**:
   - 简化的余数到常数映射
   - 可能需要更精确的 LUT

### 未来计划

- [ ] 增加更多测试用例 (覆盖率 > 90%)
- [ ] 优化关键路径 (提高最大频率)
- [ ] 支持动态精度调整
- [ ] 添加 AXI-Stream 接口
- [ ] FPGA 实现示例 (Zynq-7000)
- [ ] ASIC 综合报告
- [ ] 功耗优化 (时钟门控等)
- [ ] 支持多 MAC 单元级联

---

## 版本规范

本项目遵循 [语义化版本 2.0.0](https://semver.org/lang/zh-CN/)

版本格式: 主版本号.次版本号.修订号

- **主版本号**: 不兼容的 API 修改
- **次版本号**: 向下兼容的功能性新增
- **修订号**: 向下兼容的问题修正

---

## 贡献指南

如需贡献代码或报告问题:
1. Fork 本仓库
2. 创建特性分支 (`git checkout -b feature/AmazingFeature`)
3. 提交更改 (`git commit -m 'Add some AmazingFeature'`)
4. 推送到分支 (`git push origin feature/AmazingFeature`)
5. 开启 Pull Request

---

*最后更新: 2025-10-15*

