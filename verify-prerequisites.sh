#!/bin/bash
#
# CANN 8.5.0 + vLLM Ascend 前置依赖验证脚本
#
# 功能：验证安装 vllm-ascend 之前所需的所有依赖和环境
#       自动加载 CANN 环境变量，无需手动 source
#
# 使用方法：
#   chmod +x verify-prerequisites.sh
#   ./verify-prerequisites.sh
#
# 注意事项：
#   1. 需要先激活 cann850 环境
#   2. 脚本会自动加载 CANN 环境变量
#

set -e

# ============================================
# 颜色定义
# ============================================
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# ============================================
# 结果统计
# ============================================
PASS_COUNT=0
FAIL_COUNT=0

# ============================================
# 日志函数
# ============================================
log_info() {
    echo -e "${GREEN}[✓]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[!]${NC} $1"
}

log_error() {
    echo -e "${RED}[✗]${NC} $1"
    FAIL_COUNT=$((FAIL_COUNT + 1))
}

log_step() {
    echo -e "${BLUE}==>${NC} $1"
}

log_header() {
    echo ""
    echo -e "${BLUE}========================================"
    echo "  $1"
    echo "========================================${NC}"
}

# ============================================
# 自动加载 CANN 环境变量
# ============================================
auto_load_cann_env() {
    log_step "自动加载 CANN 环境变量"

    # 设置 CANN_HOME
    export CANN_HOME=/root/miniconda3/envs/cann850/Ascend/cann

    # 检查 set_env.sh 是否存在
    if [ -f "$CANN_HOME/set_env.sh" ]; then
        source "$CANN_HOME/set_env.sh"
        log_info "CANN 环境变量已加载"
        PASS_COUNT=$((PASS_COUNT + 1))
    else
        log_error "CANN set_env.sh 不存在: $CANN_HOME/set_env.sh"
        return 1
    fi

    # 设置 NNAL_HOME
    export NNAL_HOME=/root/miniconda3/envs/cann850/Ascend/nnal/atb
    log_warn
    log_info
    PASS_COUNT=$((PASS_COUNT + 1))
}

# ============================================
# 检查函数
# ============================================

# 检查 conda 环境
check_conda_env() {
    log_step "检查 conda 环境"

    if [ "$CONDA_DEFAULT_ENV" = "cann850" ]; then
        log_info "当前环境: cann850 ✅"
        PASS_COUNT=$((PASS_COUNT + 1))
    else
        log_error "当前环境: $CONDA_DEFAULT_ENV (需要: cann850)"
        echo "  请运行: conda activate cann850"
    fi
}

# 检查 NPU 状态
check_npu_status() {
    log_step "检查 NPU 硬件状态"

    if command -v npu-smi &> /dev/null; then
        NPU_INFO=$(npu-smi info 2>&1)

        # 检查 NPU 是否健康
        if echo "$NPU_INFO" | grep -q "OK"; then
            NPU_NAME=$(echo "$NPU_INFO" | grep "Name" | head -1 | awk '{print $3}')
            log_info "NPU 状态: 健康 ✅"
            log_info "NPU 型号: $NPU_NAME"
            PASS_COUNT=$((PASS_COUNT + 1))
        else
            log_error "NPU 状态异常"
        fi
    else
        log_error "npu-smi 命令不可用"
    fi
}

# 检查驱动版本
check_driver_version() {
    log_step "检查 NPU 驱动版本"

    if command -v npu-smi &> /dev/null; then
        DRIVER_VERSION=$(npu-smi info | grep "Version" | awk '{print $2}')
        REQUIRED_VERSION="25.5"

        log_info "当前驱动版本: $DRIVER_VERSION"
        log_info "推荐版本: $REQUIRED_VERSION"

        if [ "$DRIVER_VERSION" = "$REQUIRED_VERSION" ]; then
            log_info "驱动版本符合推荐版本 ✅"
            PASS_COUNT=$((PASS_COUNT + 1))
        else
            log_warn "驱动版本与推荐版本不同，可能存在兼容性问题"
        fi
    else
        log_error "无法获取驱动版本"
    fi
}

# 检查 CANN 安装
check_cann_installation() {
    log_step "检查 CANN 8.5.0 安装"

    CANN_PATH="/root/miniconda3/envs/cann850/Ascend/cann"
    NNAL_PATH="/root/miniconda3/envs/cann850/Ascend/nnal"

    # 检查 CANN Toolkit
    if [ -d "$CANN_PATH" ]; then
        log_info "CANN Toolkit: 已安装 ✅"
        PASS_COUNT=$((PASS_COUNT + 1))
    else
        log_error "CANN Toolkit: 未安装"
        return
    fi

    # 检查 ops
    if [ -d "$CANN_PATH/../cann-8.5.0/opp" ]; then
        log_info "CANN ops: 已安装 ✅"
        PASS_COUNT=$((PASS_COUNT + 1))
    else
        log_error "CANN ops: 未安装"
    fi

    # 检查 NNAL
    if [ -d "$NNAL_PATH" ]; then
        log_info "NNAL 8.5.0: 已安装 ✅"
        PASS_COUNT=$((PASS_COUNT + 1))
    else
        log_error "NNAL 8.5.0: 未安装"
    fi
}

# 检查 CANN 环境变量
check_cann_env_vars() {
    log_step "检查 CANN 环境变量"

    # 检查 CANN_HOME
    if [ -n "$CANN_HOME" ]; then
        log_info "CANN_HOME: $CANN_HOME ✅"
        PASS_COUNT=$((PASS_COUNT + 1))
    else
        log_error "CANN_HOME: 未设置"
    fi

    # 检查 NNAL_HOME
    if [ -n "$NNAL_HOME" ]; then
        log_info "NNAL_HOME: $NNAL_HOME ✅"
        PASS_COUNT=$((PASS_COUNT + 1))
    else
        log_error "NNAL_HOME: 未设置"
    fi

    # 检查 LD_LIBRARY_PATH
    if echo "$LD_LIBRARY_PATH" | grep -q "cann-8.5.0"; then
        log_info "LD_LIBRARY_PATH: 包含 CANN 路径 ✅"
        PASS_COUNT=$((PASS_COUNT + 1))
    else
        log_error "LD_LIBRARY_PATH: 不包含 CANN 路径"
    fi

    # 检查 PYTHONPATH
    if echo "$PYTHONPATH" | grep -q "cann-8.5.0"; then
        log_info "PYTHONPATH: 包含 CANN 路径 ✅"
        PASS_COUNT=$((PASS_COUNT + 1))
    else
        log_error "PYTHONPATH: 不包含 CANN 路径"
    fi
}

# 检查系统依赖
check_system_dependencies() {
    log_step "检查系统依赖"

    local tools=("gcc" "g++" "cmake" "git" "curl" "jq")
    local all_installed=true

    for tool in "${tools[@]}"; do
        if command -v "$tool" &> /dev/null; then
            VERSION=$(eval "$tool --version 2>&1 | head -1")
            log_info "$tool: 已安装 ($VERSION)"
        else
            log_error "$tool: 未安装"
            all_installed=false
        fi
    done

    if [ "$all_installed" = true ]; then
        PASS_COUNT=$((PASS_COUNT + 1))
    fi

    # 检查 libnuma
    if [ -f "/usr/include/numa.h" ] || [ -f "/usr/include/numa.h" ]; then
        log_info "libnuma-dev: 已安装 ✅"
        PASS_COUNT=$((PASS_COUNT + 1))
    else
        log_error "libnuma-dev: 未安装"
    fi
}

# 检查 Python 版本
check_python_version() {
    log_step "检查 Python 版本"

    PYTHON_VERSION=$(python --version 2>&1 | awk '{print $2}')
    REQUIRED_VERSION="3.10"

    log_info "当前 Python 版本: $PYTHON_VERSION"

    if [[ "$PYTHON_VERSION" == "$REQUIRED_VERSION"* ]]; then
        log_info "Python 版本符合要求 ✅"
        PASS_COUNT=$((PASS_COUNT + 1))
    else
        log_warn "Python 版本与推荐版本不同"
    fi
}

# 检查 torch
check_torch() {
    log_step "检查 PyTorch 2.8.0"

    if python -c "import torch" 2>&1 | grep -q "ModuleNotFoundError"; then
        log_error "torch: 未安装"
    else
        TORCH_VERSION=$(python -c "import torch; print(torch.__version__)" 2>&1)
        log_info "torch 版本: $TORCH_VERSION"

        if [ "$TORCH_VERSION" = "2.8.0" ]; then
            log_info "torch 版本: 2.8.0 ✅"
            PASS_COUNT=$((PASS_COUNT + 1))
        else
            log_warn "torch 版本: $TORCH_VERSION (要求: 2.8.0)"
        fi
    fi
}

# 检查 torch-npu
check_torch_npu() {
    log_step "检查 torch-npu 2.8.0.post2"

    if python -c "import torch_npu" 2>&1 | grep -q "ModuleNotFoundError"; then
        log_error "torch-npu: 未安装"
    else
        TORCH_NPU_VERSION=$(python -c "import torch_npu; print(torch_npu.__version__)" 2>&1)
        log_info "torch-npu 版本: $TORCH_NPU_VERSION"

        if [[ "$TORCH_NPU_VERSION" == "2.8.0.post2" ]]; then
            log_info "torch-npu 版本: 2.8.0.post2 ✅"
            PASS_COUNT=$((PASS_COUNT + 1))
        else
            log_warn "torch-npu 版本: $TORCH_NPU_VERSION (要求: 2.8.0.post2)"
        fi
    fi
}

# 检查关键库文件
check_shared_libs() {
    log_step "检查关键共享库"

    local libs=(
        "libhccl.so"
        "libge_runner.so"
        "libascendcl.so"
    )

    local all_found=true

    for lib in "${libs[@]}"; do
        if find /root/miniconda3/envs/cann850/Ascend/ -name "$lib" 2>&1 | grep -q .; then
            LIB_PATH=$(find /root/miniconda3/envs/cann850/Ascend/ -name "$lib" 2>&1 | head -1)
            log_info "$lib: 存在 ✅"
        else
            log_error "$lib: 不存在"
            all_found=false
        fi
    done

    if [ "$all_found" = true ]; then
        PASS_COUNT=$((PASS_COUNT + 1))
    fi
}

# 测试 NPU 可用性
check_npu_availability() {
    log_step "测试 NPU 可用性"

    TEST_OUTPUT=$(python -c "
import torch
import torch_npu
try:
    available = torch.npu.is_available()
    print(f'NPU available: {available}')
    if available:
        count = torch.npu.device_count()
        print(f'NPU device count: {count}')
        print(f'Current NPU: {torch.npu.get_device_name(0)}')
    else:
        print('NPU not available')
except Exception as e:
    print(f'Error: {e}')
" 2>&1 || echo "Python 测试失败")

    if echo "$TEST_OUTPUT" | grep -q "NPU available: True"; then
        log_info "NPU 可用性测试通过 ✅"
        PASS_COUNT=$((PASS_COUNT + 1))

        # 显示 NPU 信息
        echo "$TEST_OUTPUT" | grep -E "(NPU available|NPU device count|Current NPU)" | while read line; do
            echo "  $line"
        done
    else
        log_error "NPU 可用性测试失败"
        echo "  错误信息: $TEST_OUTPUT"
    fi
}

# 检查 conda 包
check_conda_packages() {
    log_step "检查已安装的 conda 包"

    local required_packages=(
        "cann-toolkit"
        "cann-910b-ops"
        "cann-nnal"
        "torch"
        "torch-npu"
    )

    local all_installed=true

    for pkg in "${required_packages[@]}"; do
        if conda list | grep -q "$pkg"; then
            VERSION=$(conda list | grep "$pkg" | awk '{print $2}')
            log_info "$pkg: $VERSION"
        else
            log_error "$pkg: 未安装"
            all_installed=false
        fi
    done

    if [ "$all_installed" = true ]; then
        PASS_COUNT=$((PASS_COUNT + 1))
    fi
}

# 显示总结
show_summary() {
    log_header "验证总结"

    echo ""
    echo -e "${GREEN}通过检查: $PASS_COUNT${NC}"
    echo -e "${RED}未通过检查: $FAIL_COUNT${NC}"
    echo ""

    if [ $FAIL_COUNT -eq 0 ]; then
        echo -e "${GREEN}========================================"
        echo "  所有检查通过！✅"
        echo "========================================${NC}"
        echo ""
        echo -e "${YELLOW}下一步：${NC}"
        echo ""
        echo "  安装 vLLM:"
        echo "  pip install vllm==0.13.0"
        echo ""
        echo "  安装 vLLM Ascend:"
        echo "  pip install vllm-ascend==0.13.0"
        echo ""
        return 0
    else
        echo -e "${RED}========================================"
        echo "  检查未完全通过！"
        echo "========================================${NC}"
        echo ""
        echo -e "${YELLOW}请检查上述失败的项并修复${NC}"
        echo ""
        return 1
    fi
}

# ============================================
# 主函数
# ============================================
main() {
    # 保存当前目录
    SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
    cd "$SCRIPT_DIR"

    log_header "CANN 8.5.0 + vLLM Ascend 前置依赖验证"

    # 检查环境
    check_conda_env

    # 自动加载 CANN 环境变量
    auto_load_cann_env

    # 检查 NPU
    check_npu_status
    check_driver_version

    # 检查 CANN
    check_cann_installation
    check_cann_env_vars

    # 检查系统依赖
    check_system_dependencies
    check_python_version

    # 检查 torch
    check_torch
    check_torch_npu

    # 检查库文件
    check_shared_libs

    # 测试 NPU
    check_npu_availability

    # 检查 conda 包
    check_conda_packages

    # 显示总结
    show_summary
}

# 运行主函数
main "$@"
