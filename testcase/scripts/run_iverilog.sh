#!/bin/bash
################################################################################
# Icarus Verilog 仿真脚本
# 用于 LNS-Madam Vector MAC Unit 仿真
################################################################################

# 设置路径
SRC_DIR="../../src"
TB_DIR="../testbenches"
OUTPUT="../output/lns_madam_mac_tb"

echo "========================================="
echo "LNS-Madam MAC Unit Simulation (Icarus)"
echo "========================================="

# 编译
echo "Compiling design files..."
iverilog -g2012 \
    -o ${OUTPUT} \
    ${SRC_DIR}/lns_vector_multiplier.v \
    ${SRC_DIR}/quotient_remainder_processor.v \
    ${SRC_DIR}/reduction_tree_bank.v \
    ${SRC_DIR}/constant_dotproduct.v \
    ${SRC_DIR}/partial_sum_accumulator.v \
    ${SRC_DIR}/lns_madam_vector_mac.v \
    ${TB_DIR}/lns_madam_mac_tb.v

if [ $? -ne 0 ]; then
    echo "ERROR: Compilation failed!"
    exit 1
fi

echo "Compilation successful!"

# 运行仿真
echo "Running simulation..."
vvp ${OUTPUT}

# 查看波形 (如果安装了 gtkwave)
if command -v gtkwave &> /dev/null; then
    echo "Opening waveform viewer..."
    gtkwave ../output/lns_madam_mac_tb.vcd &
fi

echo "Done!"

