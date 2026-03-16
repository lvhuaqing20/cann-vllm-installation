# 故障排查指南

**版本**: 1.1
**更新时间**: 2026-03-11

---

## 目录

1. [torch-npu 导入失败](#1-torch-npu-导入失败)
2. [libhccl.so 找不到](#2-libhcclso-找不到)
3. [常见错误信息](#3-常见错误信息)

---

## 1. torch-npu 导入失败

### 问题描述

```bash
python -c "import torch_npu"
# ImportError: No module named 'yaml'
# ModuleNotFoundError: No module named 'numpy'
```

### 原因分析

**根本原因**: torch-npu 2.8.0.post2 依赖以下 Python 包，但安装时未自动安装：
- `numpy` - 数值计算库
- `pyyaml` - YAML 解析库
- `setuptools` - 包管理工具
- `wheel` - Python wheel 格式支持

**为什么会发生**：
- torch-npu 通过 conda/pip 安装时，部分依赖未被正确声明
- 修复脚本中的依赖安装不完整

### 解决方案

#### 方法一：安装缺失的依赖（推荐）

```bash
conda activate cann850
pip install 'numpy>=1.21,<2.0' pyyaml setuptools wheel
```

#### 方法二：使用验证脚本修复

验证脚本 `verify-prerequisites.sh` 会检查并提示缺失的依赖：

```bash
cd /root/cann-vllm-installation
./verify-prerequisites.sh
```

### 验证修复

```bash
source /root/miniconda3/envs/cann850/Ascend/cann/set_env.sh
python -c "import torch_npu; print(torch_npu.__version__)"
# 输出: 2.8.0.post2
```

---

## 2. libhccl.so 找不到

### 问题描述

```bash
python -c "import torch_npu"
# ImportError: libhccl.so: cannot open shared object file: No such file or directory
```

### 原因分析

**根本原因**: CANN 环境变量未加载

**为什么会发生**：
- `libhccl.so` 是 CANN 提供的通信库，位于 CANN 安装目录
- 需要通过 `source /path/to/cann/set_env.sh` 来设置 `LD_LIBRARY_PATH`
- 如果环境变量未加载，Python 找不到这个共享库

**库文件位置**：
```bash
/root/miniconda3/envs/cann850/Ascend/cann-8.5.0/ascend-toolkit/lib64/libhccl.so
```

### 解决方案

#### 方法一：手动加载环境变量（临时）

```bash
# 加载 CANN 环境变量
source /root/miniconda3/envs/cann850/Ascend/cann/set_env.sh

# 加载 NNAL 环境变量（可选）
source /root/miniconda3/envs/cann850/Ascend/nnal/atb/set_env.sh

# 验证
python -c "import torch_npu; print('OK')"
```

#### 方法二：使用验证脚本（推荐，自动加载）

```bash
cd /root/cann-vllm-installation
./verify-prerequisites.sh
```

验证脚本会：
1. 自动检测并加载 CANN 环境变量
2. 自动检测并加载 NNAL 环境变量
3. 验证所有依赖

#### 方法三：重新激活 conda 环境（如果已配置 conda hook）

```bash
conda deactivate
conda activate cann850  # 会自动加载 CANN 环境变量
```

**注意**: 如果 conda hook 未配置，此方法无效。需要运行安装脚本中的 `configure_conda_hook()` 步骤。

### 验证环境变量

```bash
# 检查 CANN_HOME
echo $CANN_HOME
# 应该输出: /root/miniconda3/envs/cann850/Ascend/cann

# 检查 LD_LIBRARY_PATH
echo $LD_LIBRARY_PATH | grep -o "cann-8.5.0"
# 应该看到包含 CANN 路径的输出

# 检查库文件是否存在
find /root/miniconda3/envs/cann850/Ascend/ -name "libhccl.so"
# 应该找到库文件路径
```

---

## 3. 常见错误信息

### 3.1 `ModuleNotFoundError: No module named 'numpy'`

**原因**: numpy 未安装或版本不兼容

**解决方案**:
```bash
pip install 'numpy>=1.21,<2.0'
```

**注意事项**:
- Python 3.10 需要 numpy >= 1.21
- numpy 2.x 与某些包不兼容，建议使用 1.x
- 不要安装太老的版本（如 1.19.2），会在 Python 3.10 上编译失败

### 3.2 `RuntimeError: Failed to load the backend extension: torch_npu`

**原因**: torch-npu 加载失败，通常是因为：
1. 缺少依赖（numpy, yaml 等）
2. CANN 环境变量未加载
3. CANN 库文件找不到

**解决方案**:
```bash
# 1. 安装依赖
pip install numpy pyyaml

# 2. 加载 CANN 环境变量
source /root/miniconda3/envs/cann850/Ascend/cann/set_env.sh

# 3. 验证
python -c "import torch_npu; print('OK')"
```

### 3.3 `UserWarning: Failed to initialize NumPy`

**原因**: numpy 未安装或版本问题

**解决方案**:
```bash
pip install numpy
```

### 3.4 conda 环境问题

**问题**: `conda activate cann850` 命令不可用

**解决方案**:
```bash
# 重新加载 bashrc
source ~/.bashrc

# 或者初始化 conda
/root/miniconda3/bin/conda init bash
source ~/.bashrc
```

---

## 4. 完整的环境初始化流程

### 新终端会话

每次打开新终端或重新连接后：

```bash
# 1. 激活 conda 环境
conda activate cann850

# 2. 检查是否自动加载了 CANN 环境变量
# （如果安装脚本运行了 configure_conda_hook，会自动加载）
echo $CANN_HOME

# 3. 如果 CANN_HOME 为空，手动加载
source /root/miniconda3/envs/cann850/Ascend/cann/set_env.sh

# 4. 验证环境
python -c "import torch; import torch_npu; print('环境正常')"
```

### 使用验证脚本一键检查

```bash
cd /root/cann-vllm-installation
./verify-prerequisites.sh
```

---

## 5. 预防措施

### 5.1 确保依赖完整

在安装 torch-npu 后，立即安装其依赖：

```bash
pip install torch==2.8.0 torch-npu==2.8.0.post2
pip install 'numpy>=1.21,<2.0' pyyaml setuptools wheel
```

### 5.2 配置 conda hook

运行安装脚本的完整流程，包括 `configure_conda_hook()` 步骤：

```bash
cd /root/cann-vllm-installation
sudo ./install-cann-vllm.sh
```

这样 `conda activate cann850` 时会自动加载所有环境变量。

### 5.3 定期验证

定期运行验证脚本检查环境：

```bash
cd /root/cann-vllm-installation
./verify-prerequisites.sh
```

---

## 6. 获取帮助

如果上述解决方案无法解决问题：

1. **收集诊断信息**:
```bash
bash /root/cann-vllm-installation/cann-quick-start.sh > diagnostics.txt 2>&1
```

2. **检查日志**:
```bash
python -c "import torch_npu" -v 2>&1 | tee torch_npu_debug.log
```

3. **资源链接**:
- 华为昇腾社区: https://www.hiascend.com/
- vLLM Ascend 文档: https://docs.vllm.ai/projects/ascend/
- GitHub Issues: https://github.com/vllm-project/vllm-ascend/issues

---

**最后更新**: 2026-03-11
