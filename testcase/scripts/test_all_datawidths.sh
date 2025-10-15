#!/bin/bash
################################################################################
# 多 DATA_WIDTH 配置测试脚本
# 测试 DATA_WIDTH = 4, 8, 16, 32
################################################################################

SRC_DIR="../../src"
TB_DIR="../testbenches"

echo "========================================================================"
echo "LNS-Madam MAC Unit - 多配置测试"
echo "========================================================================"
echo ""

# 配置数组：DATA_WIDTH, EXP_WIDTH, BASE_FACTOR, ACCUM_WIDTH
declare -a configs=(
    "4:3:2:16"
    "8:7:4:32"
    "16:15:8:48"
    "32:31:16:64"
)

VECTOR_SIZE=16

# 测试每个配置
for config in "${configs[@]}"; do
    IFS=':' read -r DW EW BF AW <<< "$config"
    
    echo "========================================================================"
    echo "测试配置: DATA_WIDTH=$DW, EXP_WIDTH=$EW, BASE_FACTOR=$BF, ACCUM_WIDTH=$AW"
    echo "========================================================================"
    
    OUTPUT="../output/lns_mac_dw${DW}"
    
    # 编译
    echo "正在编译..."
    iverilog -g2012 \
        -DVECTOR_SIZE=${VECTOR_SIZE} \
        -DDATA_WIDTH=${DW} \
        -DEXP_WIDTH=${EW} \
        -DBASE_FACTOR=${BF} \
        -DACCUM_WIDTH=${AW} \
        -o ${OUTPUT} \
        ${SRC_DIR}/lns_vector_multiplier.v \
        ${SRC_DIR}/quotient_remainder_processor.v \
        ${SRC_DIR}/reduction_tree_bank.v \
        ${SRC_DIR}/constant_dotproduct.v \
        ${SRC_DIR}/partial_sum_accumulator.v \
        ${SRC_DIR}/lns_madam_vector_mac.v \
        ${TB_DIR}/lns_madam_mac_tb.v
    
    if [ $? -ne 0 ]; then
        echo "❌ 编译失败！跳过此配置。"
        echo ""
        continue
    fi
    
    echo "✓ 编译成功！"
    echo ""
    
    # 运行仿真
    echo "正在运行仿真..."
    echo "------------------------------------------------------------------------"
    vvp ${OUTPUT}
    
    if [ $? -eq 0 ]; then
        echo "------------------------------------------------------------------------"
        echo "✓ DATA_WIDTH=$DW 测试完成"
    else
        echo "------------------------------------------------------------------------"
        echo "❌ DATA_WIDTH=$DW 测试失败"
    fi
    
    echo ""
    echo ""
    
    # 清理临时文件
    rm -f ${OUTPUT}
done

echo "========================================================================"
echo "所有配置测试完成！"
echo "========================================================================"

