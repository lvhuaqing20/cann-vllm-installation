#!/bin/bash
#
# CANN 8.5.0 + vLLM Ascend 完整安装脚本
#
# 功能：自动化安装 CANN 8.5.0、torch、torch-npu 以及所有依赖
# 适用：Atlas A2 (910B2) NPU
#
# 使用方法：
#   chmod +x install-cann-vllm.sh
#   sudo ./install-cann-vllm.sh
#
# 注意事项：
#   1. 需要 root 权限
#   2. 安装时间约 20-30 分钟
#   3. 需要网络连接（建议配置国内镜像）
#

set -e  # 遇到错误立即退出

# ============================================
# 颜色定义
# ============================================
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# ============================================
# 日志函数
# ============================================
log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

log_step() {
    echo -e "${BLUE}[STEP]${NC} $1"
}

# ============================================
# 检查 root 权限
# ============================================
check_root() {
    if [ "$EUID" -ne 0 ]; then
        log_error "请使用 root 权限运行此脚本"
        log_info "使用方法: sudo $0"
        exit 1
    fi
}

# ============================================
# 显示安装信息
# ============================================
show_banner() {
    echo -e "${GREEN}"
    echo "========================================"
    echo "  CANN 8.5.0 + vLLM Ascend 安装脚本"
    echo "========================================"
    echo -e "${NC}"
    echo "适用硬件: Atlas A2 (910B2)"
    echo "安装内容:"
    echo "  - CANN Toolkit 8.5.0"
    echo "  - CANN 910B ops 8.5.0"
    echo "  - NNAL 8.5.0"
    echo "  - torch 2.8.0"
    echo "  - torch-npu 2.8.0.post2"
    echo "  - 系统依赖 (gcc, cmake, 等)"
    echo ""
    echo "预计时间: 20-30 分钟"
    echo ""
}

# ============================================
# 第 1 步：网络配置
# ============================================
configure_network() {
    log_step "配置网络 - 设置国内服务不走代理"

    # 配置 NO_PROXY
    if ! grep -q "NO_PROXY=" ~/.bashrc; then
        log_info "添加 NO_PROXY 配置到 ~/.bashrc"
        cat >> ~/.bashrc << 'EOF'

# ============================================
# 国内服务不走代理配置
# ============================================
export NO_PROXY="repo.huaweicloud.com,mirrors.huaweicloud.com,*.huaweicloud.com,mirrors.tuna.tsinghua.edu.cn,*.tsinghua.edu.cn,repo.anaconda.com,pypi.org,files.pythonhosted.org,127.0.0.1,localhost"
export no_proxy="repo.huaweicloud.com,mirrors.huaweicloud.com,*.huaweicloud.com,mirrors.tuna.tsinghua.edu.cn,*.tsinghua.edu.cn,repo.anaconda.com,pypi.org,files.pythonhosted.org,127.0.0.1,localhost"
EOF
        log_info "NO_PROXY 配置已添加"
    else
        log_info "NO_PROXY 配置已存在，跳过"
    fi

    # 应用当前会话
    export NO_PROXY="repo.huaweicloud.com,mirrors.huaweicloud.com,*.huaweicloud.com,mirrors.tuna.tsinghua.edu.cn,*.tsinghua.edu.cn,repo.anaconda.com,pypi.org,files.pythonhosted.org,127.0.0.1,localhost"
    export no_proxy="repo.huaweicloud.com,mirrors.huaweicloud.com,*.huaweicloud.com,mirrors.tuna.tsinghua.edu.cn,*.tsinghua.edu.cn,repo.anaconda.com,pypi.org,files.pythonhosted.org,127.0.0.1,localhost"

    log_info "当前会话 NO_PROXY 已配置"
}

# ============================================
# 第 2 步：卸载旧版 CANN
# ============================================
uninstall_old_cann() {
    log_step "卸载旧版 CANN (如果存在)"

    if [ -d "/usr/local/Ascend/ascend-toolkit/8.0.0" ]; then
        log_info "发现 CANN 8.0.0，开始卸载..."
        if [ -f "/usr/local/Ascend/ascend-toolkit/8.0.0/cann_uninstall.sh" ]; then
            bash /usr/local/Ascend/ascend-toolkit/8.0.0/cann_uninstall.sh || log_warn "卸载失败，继续..."
        fi
        rm -rf /usr/local/Ascend/ascend-toolkit/8.0.0
        log_info "CANN 8.0.0 已卸载"
    else
        log_info "未发现 CANN 8.0.0，跳过卸载"
    fi

    # 清理旧 NNAL
    if [ -d "/usr/local/Ascend/nnal" ]; then
        log_info "清理旧 NNAL..."
        rm -rf /usr/local/Ascend/nnal
        log_info "旧 NNAL 已清理"
    fi

    # 创建 ascend_install.info
    mkdir -p /etc/Ascend
    cat > /etc/ascend_install.info << 'EOF'
InstallPath=/usr/local/Ascend/driver
EOF
    log_info "已创建 /etc/ascend_install.info"
}

# ============================================
# 第 3 步：修复权限
# ============================================
fix_permissions() {
    log_step "修复 /root 目录权限"

    CURRENT_PERM=$(stat -c %a /root)
    if [ "$CURRENT_PERM" != "755" ]; then
        log_info "修改 /root 权限从 $CURRENT_PERM 到 755"
        chmod 755 /root
        log_info "权限已修复"
    else
        log_info "权限已正确，跳过"
    fi
}

# ============================================
# 第 4 步：初始化 conda
# ============================================
init_conda() {
    log_step "初始化 conda"

    if [ -f "/root/miniconda3/bin/conda" ]; then
        /root/miniconda3/bin/conda init bash
        log_info "conda 已初始化"
    else
        log_error "未找到 conda，请先安装 miniconda3"
        exit 1
    fi
}

# ============================================
# 第 5 步：创建虚拟环境
# ============================================
create_conda_env() {
    log_step "创建 conda 虚拟环境 cann850"

    if conda env list | grep -q "^cann850 "; then
        log_info "环境 cann850 已存在，跳过创建"
    else
        log_info "创建新环境 cann850 (Python 3.10)..."
        conda create -y -n cann850 python=3.10
        log_info "环境 cann850 创建成功"
    fi
}

# ============================================
# 第 6 步：配置昇腾源
# ============================================
configure_ascend_source() {
    log_step "配置昇腾 conda 源"

    if conda config --show channels | grep -q "repo.huaweicloud.com/ascend"; then
        log_info "昇腾源已配置，跳过"
    else
        conda config --add channels https://repo.huaweicloud.com/ascend/repos/conda/
        log_info "昇腾源已配置"
    fi
}

# ============================================
# 第 7 步：安装 CANN 8.5.0
# ============================================
install_cann() {
    log_step "安装 CANN Toolkit 8.5.0"

    log_info "开始安装 CANN Toolkit（需要约 10-15 分钟）..."
    conda install -y -n cann850 ascend::cann-toolkit==8.5.0
    log_info "CANN Toolkit 8.5.0 安装完成"

    log_step "安装 CANN 910B ops (Atlas A2)"
    log_info "开始安装 910B ops（需要约 5-10 分钟）..."
    conda install -y -n cann850 ascend::cann-910b-ops==8.5.0
    log_info "910B ops 安装完成"

    log_step "�~I�~E CANN NNAL 8.5.0"
    log_info "创建 CANN 系统路径软链接（NNAL 需要）..."
    mkdir -p /usr/local/Ascend/ascend-toolkit
    ln -sf /root/miniconda3/envs/cann850/Ascend/cann-8.5.0 /usr/local/Ascend/ascend-toolkit/latest
    log_info "软链接创建完成: /usr/local/Ascend/ascend-toolkit/latest"
    log_info "开始安装 NNAL（需要约 5 分钟）..."
    conda install -y -n cann850 ascend::cann-nnal==8.5.0
    log_info "NNAL 8.5.0 安装完成"
}

# ============================================
# 第 8 步：安装系统依赖
# ============================================
install_system_dependencies() {
    log_step "安装系统依赖"

    # 配置 apt 镜像
    log_info "配置 apt 清华镜像源..."
    sed -i 's|ports.ubuntu.com|mirrors.tuna.tsinghua.edu.cn|g' /etc/apt/sources.list

    # 更新包列表
    log_info "更新 apt 包列表..."
    apt-get update -y

    # 安装依赖
    log_info "安装系统工具..."
    apt-get install -y gcc g++ cmake libnuma-dev wget git curl jq

    log_info "系统依赖安装完成"
}

# ============================================
# 第 9 步：配置 pip 镜像
# ============================================
configure_pip_mirror() {
    log_step "配置 pip 镜像源"

    # 在 cann850 环境中配置
    conda run -n cann850 pip config set global.index-url https://mirrors.tuna.tsinghua.edu.cn/pypi/web/simple

    log_info "pip 镜像已配置为清华源"
}

# ============================================
# 第 10 步：安装 torch 和 torch-npu
# ============================================
install_torch() {
    log_info "安装基础依赖包..."
    conda run -n cann850 pip install numpy pyyaml setuptools wheel
    log_step "安装 PyTorch 2.8.0"

    log_info "安装 torch 2.8.0（约 100MB）..."
    conda run -n cann850 pip install torch==2.8.0
    log_info "torch 2.8.0 安装完成"

    log_step "安装 torch-npu 2.8.0.post2"

    log_info "安装 torch-npu 2.8.0.post2（约 25MB）..."
    conda run -n cann850 pip install torch-npu==2.8.0.post2
    log_info "torch-npu 2.8.0.post2 安装完成"
}

# ============================================
# 第 11 步：配置永久环境变量
# ============================================
configure_permanent_env() {
    log_step "配置永久环境变量"

    # 检查是否已配置
    if grep -q "CANN_HOME=/root/miniconda3/envs/cann850/Ascend/cann" ~/.bashrc; then
        log_info "环境变量已配置，跳过"
    else
        log_info "添加环境变量到 ~/.bashrc..."
        cat >> ~/.bashrc << 'EOF'

# ============================================
# CANN 8.5.0 + NNAL 环境变量
# ============================================
export CANN_HOME=/root/miniconda3/envs/cann850/Ascend/cann
source $CANN_HOME/set_env.sh

export NNAL_HOME=/root/miniconda3/envs/cann850/Ascend/nnal/atb
source $NNAL_HOME/set_env.sh
EOF
        log_info "环境变量已添加到 ~/.bashrc"
    fi
}

# ============================================
# 第 12 步：配置 conda 激活时自动加载环境变量
# ============================================
configure_conda_hook() {
    log_step "配置 conda 激活时自动加载 CANN 环境变量"

    CONDA_DIR="/root/miniconda3/envs/cann850"
    CONDA_ACTIVATE="$CONDA_DIR/etc/conda/activate.d"
    CONDA_DEACTIVATE="$CONDA_DIR/etc/conda/deactivate.d"

    # 创建目录
    mkdir -p "$CONDA_ACTIVATE"
    mkdir -p "$CONDA_DEACTIVATE"

    # 创建激活脚本
    if [ ! -f "$CONDA_ACTIVATE/env_vars.sh" ]; then
        cat > "$CONDA_ACTIVATE/env_vars.sh" << 'EOF'
#!/bin/bash
# CANN 8.5.0 + NNAL 环境变量（激活时自动加载）

export CANN_HOME=/root/miniconda3/envs/cann850/Ascend/cann
if [ -f "$CANN_HOME/set_env.sh" ]; then
    source "$CANN_HOME/set_env.sh"
fi

export NNAL_HOME=/root/miniconda3/envs/cann850/Ascend/nnal/atb
if [ -f "$NNAL_HOME/set_env.sh" ]; then
    source "$NNAL_HOME/set_env.sh"
fi

echo "✓ CANN 8.5.0 环境变量已加载"
EOF
        chmod +x "$CONDA_ACTIVATE/env_vars.sh"
        log_info "已创建 conda 激活脚本"
    else
        log_info "conda 激活脚本已存在，跳过"
    fi

    # 创建停用脚本
    if [ ! -f "$CONDA_DEACTIVATE/env_vars.sh" ]; then
        cat > "$CONDA_DEACTIVATE/env_vars.sh" << 'EOF'
#!/bin/bash
# 清理 CANN 环境变量（停用时执行）

unset CANN_HOME
unset NNAL_HOME

echo "✓ CANN 8.5.0 环境变量已清理"
EOF
        chmod +x "$CONDA_DEACTIVATE/env_vars.sh"
        log_info "已创建 conda 停用脚本"
    else
        log_info "conda 停用脚本已存在，跳过"
    fi
}

# ============================================
# 第 13 步：显示使用说明
# ============================================
show_usage() {
    log_step "安装完成！"

    echo ""
    echo -e "${GREEN}========================================"
    echo "  安装成功！"
    echo "========================================${NC}"
    echo ""
    echo -e "${YELLOW}使用方法:${NC}"
    echo ""
    echo "1. 重新登录或运行:"
    echo "   source ~/.bashrc"
    echo ""
    echo "2. 激活 CANN 环境（会自动加载环境变量）:"
    echo "   conda activate cann850"
    echo ""
    echo "3. 验证安装:"
    echo "   cd $(pwd)"
    echo "   ./verify-prerequisites.sh"
    echo ""
    echo -e "${YELLOW}下一步:${NC}"
    echo ""
    echo "安装 vLLM 和 vLLM Ascend:"
    echo "  conda activate cann850"
    echo "  pip install vllm==0.13.0"
    echo "  pip install vllm-ascend==0.13.0"
    echo ""
    echo -e "${GREEN}========================================${NC}"
    echo ""
}

# ============================================
# 主函数
# ============================================
main() {
    # 保存当前目录
    SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
    cd "$SCRIPT_DIR"

    # 执行安装步骤
    show_banner
    check_root

    configure_network
    uninstall_old_cann
    fix_permissions
    init_conda
    create_conda_env
    configure_ascend_source
    install_cann
    install_system_dependencies
    configure_pip_mirror
    install_torch
    configure_permanent_env
    configure_conda_hook

    show_usage

    log_info "安装脚本执行完成！"
    log_info "详细日志请查看上方输出"
}

# 运行主函数
main "$@"
