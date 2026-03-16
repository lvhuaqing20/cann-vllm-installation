# Qwen3-0.6B vLLM Ascend 推理服务

基于华为 Atlas A2 (910B2) NPU 的 Qwen3-0.6B 推理服务，支持快思考模式和慢思考模式。

---

## 快速开始

### 1. 安装 CANN 和依赖（20-30 分钟）

```bash
cd /root/cann-vllm-installation
chmod +x install-cann-vllm.sh
sudo ./install-cann-vllm.sh
```

### 2. 验证安装

```bash
conda activate cann850
bash verify-prerequisites.sh
```

### 3. 安装 vLLM 并下载模型

```bash
# 安装 vLLM
pip install vllm==0.13.0
pip install vllm-ascend==0.13.0 --find-links https://hf-mirror.com/ztanium/ztanium

# 安装 Web 服务框架
pip install fastapi uvicorn pydantic modelscope

# 下载模型
bash download-qwen.sh
```

### 4. 启动推理服务

```bash
conda activate cann850
bash qwen-inference.sh
```

### 5. 测试服务

```bash
# 测试快/慢思考模式
bash test_modes.sh

# 或运行 Python 示例
python qwen_api_examples.py
```

---

## 快/慢思考模式

### 快思考模式

快速响应，适合事实性问答：

```bash
curl -X POST http://localhost:8000/v1/chat/completions \
  -H "Content-Type: application/json" \
  -d '{"messages": [{"role": "user", "content": "25乘以8等于多少？"}], "fast_thinking": true}'
```

### 慢思考模式

深度推理，显示思考过程：

```bash
curl -X POST http://localhost:8000/v1/chat/completions \
  -H "Content-Type: application/json" \
  -d '{"messages": [{"role": "user", "content": "什么是机器学习？"}], "slow_thinking": true, "thinking_tokens": 512}'
```

更多 API 示例请查看 [qwen_api_examples.py](qwen_api_examples.py)

---

## 配置参数

### 服务启动参数

| 参数 | 环境变量 | 默认值 | 说明 |
|------|----------|--------|------|
| 模型路径 | `MODEL_PATH` | `/root/models/Qwen3-0.6B` | 模型文件目录 |
| 数据类型 | `DTYPE` | `bfloat16` | 计算精度 |
| 最大长度 | `MAX_MODEL_LEN` | `2048` | 最大序列长度 |
| GPU 内存利用率 | `GPU_MEMORY_UTILIZATION` | `0.6` | 内存利用率 |
| 端口 | `PORT` | `8000` | 服务端口 |

完整参数列表请查看 [docs/QWEN-PARAMETERS.md](docs/QWEN-PARAMETERS.md)

### API 请求参数

| 参数 | 类型 | 默认值 | 说明 |
|------|------|--------|------|
| `messages` | List | 必填 | 对话消息列表 |
| `temperature` | float | `0.7` | 采样温度 |
| `max_tokens` | int | `2048` | 最大生成 tokens |
| `fast_thinking` | bool | `false` | 快思考模式 |
| `slow_thinking` | bool | `false` | 慢思考模式 |
| `thinking_tokens` | int | `1024` | 慢思考预留 tokens |

---

## 常见问题

### NPU 内存不足

```bash
# 降低 GPU 内存利用率
export GPU_MEMORY_UTILIZATION=0.5

# 减少最大长度
export MAX_MODEL_LEN=1024
```

### 服务启动失败

```bash
# 检查 NPU 状态
npu-smi info

# 检查环境变量
echo $CANN_HOME

# 检查端口占用
netstat -tlnp | grep 8000
```

### torch-npu 导入失败

```bash
# 加载 CANN 环境变量
source /root/miniconda3/envs/cann850/Ascend/cann/set_env.sh

# 安装缺失的依赖
pip install numpy pyyaml setuptools wheel
```

更多问题请查看 [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md)

---

## 项目结构

```
cann-vllm-installation/
├── install-cann-vllm.sh          # CANN 安装脚本
├── verify-prerequisites.sh       # 环境验证脚本
├── install-requirements.sh       # Python 依赖安装
├── download-qwen.sh              # 模型下载脚本
├── qwen-inference.sh             # 服务启动脚本
├── test_modes.sh                 # 快/慢思考模式测试
├── qwen_inference_service.py     # FastAPI 推理服务
├── qwen_api_examples.py          # API 调用示例
├── requirements.txt              # Python 依赖列表
├── README.md                     # 本文件
└── docs/
    ├── QWEN-PARAMETERS.md        # 完整参数说明
    ├── QWEN-INFERENCE-GUIDE.md   # API 详细指南
    └── TROUBLESHOOTING.md        # 故障排查
```

---

## 版本信息

| 组件 | 版本 |
|------|------|
| CANN | 8.5.0 |
| PyTorch | 2.8.0 |
| torch-npu | 2.8.0.post2 |
| vLLM | 0.13.0 |
| vLLM Ascend | 0.13.0 |
| 模型 | Qwen3-0.6B |

---

## 常用命令

```bash
# 停止服务
pkill -f qwen_inference_service

# 查看 NPU 内存
npu-smi info

# 激活环境（自动加载 CANN 环境变量）
conda activate cann850

# 健康检查
curl http://localhost:8000/health
```
