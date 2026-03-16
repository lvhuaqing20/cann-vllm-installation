#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""
Qwen3-0.6B vLLM Ascend 推理服务

支持快/慢思考模式的推理 API
"""

import argparse
import os
import json
import time
from typing import List, Dict, Any, Optional

import uvicorn
from fastapi import FastAPI, HTTPException
from pydantic import BaseModel
from fastapi.responses import StreamingResponse

from vllm import LLM, SamplingParams
from vllm.engine.arg_utils import AsyncEngineArgs
from vllm.engine.async_llm_engine import AsyncLLMEngine


# ============================================
# 请求和响应模型
# ============================================

class ChatMessage(BaseModel):
    role: str
    content: str


class ChatCompletionRequest(BaseModel):
    model: str = "Qwen3-0.6B"
    messages: List[ChatMessage]
    temperature: float = 0.7
    top_p: float = 0.9
    max_tokens: int = 2048
    stream: bool = False

    # 快思考模式参数（快速响应）
    fast_thinking: bool = False

    # 慢思考模式参数（深度推理）
    slow_thinking: bool = False
    thinking_tokens: int = 1024  # 慢思考时预留的思考 token 数


class ChatCompletionResponse(BaseModel):
    id: str
    object: str = "chat.completion"
    created: int
    model: str
    choices: List[Dict[str, Any]]
    usage: Dict[str, int]


# ============================================
# 全局配置
# ============================================

app = FastAPI(
    title="Qwen3-0.6B vLLM Ascend API",
    description="支持快/慢思考模式的 Qwen3-0.6B 推理服务",
    version="1.0.0"
)

llm_engine: Optional[AsyncLLMEngine] = None
model_config: Dict[str, Any] = {}


# ============================================
# 启动事件
# ============================================

@app.on_event("startup")
async def startup_event():
    """初始化 vLLM 引擎"""
    global llm_engine, model_config

    # 从环境变量读取配置
    model_path = os.getenv("MODEL_PATH", "/root/models/Qwen3-0.6B")
    tensor_parallel_size = int(os.getenv("TENSOR_PARALLEL_SIZE", "1"))
    trust_remote_code = os.getenv("TRUST_REMOTE_CODE", "true").lower() == "true"
    dtype = os.getenv("DTYPE", "bfloat16")
    max_model_len = int(os.getenv("MAX_MODEL_LEN", "8192"))
    block_size = int(os.getenv("BLOCK_SIZE", "128"))
    gpu_memory_utilization = float(os.getenv("GPU_MEMORY_UTILIZATION", "0.9"))

    model_config = {
        "model": model_path,
        "tensor_parallel_size": tensor_parallel_size,
        "trust_remote_code": trust_remote_code,
        "dtype": dtype,
        "max_model_len": max_model_len,
        "block_size": block_size,
        "gpu_memory_utilization": gpu_memory_utilization,
    }

    print("=" * 60)
    print("  初始化 vLLM Ascend 引擎")
    print("=" * 60)
    print(f"模型路径: {model_path}")
    print(f"数据类型: {dtype}")
    print(f"最大长度: {max_model_len}")
    print(f"张量并行: {tensor_parallel_size}")
    print("=" * 60)

    engine_args = AsyncEngineArgs(
        model=model_path,
        tensor_parallel_size=tensor_parallel_size,
        trust_remote_code=trust_remote_code,
        dtype=dtype,
        max_model_len=max_model_len,
        block_size=block_size,
        gpu_memory_utilization=gpu_memory_utilization,
    )

    llm_engine = AsyncLLMEngine.from_engine_args(engine_args)

    print("✅ vLLM 引擎初始化完成")


# ============================================
# API 端点
# ============================================

@app.get("/health")
async def health_check():
    """健康检查"""
    return {
        "status": "healthy",
        "model": os.getenv("MODEL_PATH", "Qwen3-0.6B"),
        "backend": "vllm-ascend"
    }


@app.get("/v1/models")
async def list_models():
    """列出可用模型"""
    return {
        "object": "list",
        "data": [
            {
                "id": "Qwen3-0.6B",
                "object": "model",
                "owned_by": "Qwen",
                "permission": []
            }
        ]
    }


@app.post("/v1/chat/completions")
async def create_chat_completion(request: ChatCompletionRequest):
    """
    聊天完成 API（支持流式和非流式）

    - 快思考模式: fast_thinking=True，低 temperature，快速生成
    - 慢思考模式: slow_thinking=True，预留思考 token，深度推理
    """

    if request.fast_thinking and request.slow_thinking:
        raise HTTPException(status_code=400, detail="不能同时启用快思考和慢思考模式")

    # 确定模式并构建提示词
    if request.fast_thinking:
        mode = "fast"
    elif request.slow_thinking:
        mode = "slow"
    else:
        mode = "standard"

    prompt = build_chat_prompt(request.messages, mode=mode)

    # 配置采样参数
    if request.fast_thinking:
        # 快思考模式: 低 temperature，快速响应
        sampling_params = SamplingParams(
            temperature=0.3,  # 更低的 temperature
            top_p=0.8,
            max_tokens=request.max_tokens,
            repetition_penalty=1.0,
        )
        print(f"[快思考模式] temperature=0.3, max_tokens={request.max_tokens}")

    elif request.slow_thinking:
        # 慢思考模式: 高 temperature，预留思考时间
        sampling_params = SamplingParams(
            temperature=0.9,  # 更高的 temperature
            top_p=0.95,
            max_tokens=request.max_tokens + request.thinking_tokens,  # 预留思考 tokens
            repetition_penalty=1.1,
        )
        print(f"[慢思考模式] temperature=0.9, max_tokens={request.max_tokens + request.thinking_tokens}")

    else:
        # 标准模式
        sampling_params = SamplingParams(
            temperature=request.temperature,
            top_p=request.top_p,
            max_tokens=request.max_tokens,
            repetition_penalty=1.0,
        )
        print(f"[标准模式] temperature={request.temperature}, max_tokens={request.max_tokens}")

    # 生成请求
    request_id = f"chatcmpl-{int(time.time())}"

    if request.stream:
        # 流式响应
        return StreamingResponse(
            generate_stream(prompt, sampling_params, request_id),
            media_type="text/event-stream"
        )
    else:
        # 非流式响应
        result = await generate_completion(prompt, sampling_params)

        # result 是 RequestOutput 对象
        output = result.outputs[0] if hasattr(result, 'outputs') else result

        response_text = output.text

        # 应用后处理
        response_text = post_process_response(response_text, mode)

        return ChatCompletionResponse(
            id=request_id,
            created=int(time.time()),
            model=request.model,
            choices=[{
                "index": 0,
                "message": {
                    "role": "assistant",
                    "content": response_text,
                },
                "finish_reason": output.finish_reason,
            }],
            usage={
                "prompt_tokens": result.prompt_tokens if hasattr(result, 'prompt_tokens') else 0,
                "completion_tokens": output.completion_tokens if hasattr(output, 'completion_tokens') else len(output.text),
                "total_tokens": (result.prompt_tokens if hasattr(result, 'prompt_tokens') else 0) + (output.completion_tokens if hasattr(output, 'completion_tokens') else len(output.text)),
            }
        )


async def generate_completion(prompt: str, sampling_params: SamplingParams):
    """生成完整的回复"""
    results = []
    async for output in llm_engine.generate(prompt, sampling_params, request_id=""):
        results.append(output)

    # 获取最终结果（RequestOutput 对象）
    final_output = results[-1]
    return final_output


async def generate_stream(prompt: str, sampling_params: SamplingParams, request_id: str):
    """生成流式响应"""
    async for output in llm_engine.generate(prompt, sampling_params, request_id=request_id):
        if hasattr(output, 'outputs') and output.outputs:
            text = output.outputs[0].text
            # 发送 SSE 格式
            chunk = {
                "id": request_id,
                "object": "chat.completion.chunk",
                "created": int(time.time()),
                "model": "Qwen3-0.6B",
                "choices": [{
                    "index": 0,
                    "delta": {"content": text},
                    "finish_reason": None
                }]
            }
            yield f"data: {json.dumps(chunk, ensure_ascii=False)}\n\n"

    # 发送结束标记
    final_chunk = {
        "id": request_id,
        "object": "chat.completion.chunk",
        "created": int(time.time()),
        "model": "Qwen3-0.6B",
        "choices": [{
            "index": 0,
            "delta": {},
            "finish_reason": "stop"
        }]
    }
    yield f"data: {json.dumps(final_chunk, ensure_ascii=False)}\n\n"
    yield "data: [DONE]\n\n"


def build_chat_prompt(messages: List[ChatMessage], mode: str = "standard") -> str:
    """
    构建聊天提示词（Qwen 格式）

    Args:
        messages: 聊天消息列表
        mode: 模式 - "standard", "fast", "slow"
    """
    # 根据模式设置不同的系统提示
    if mode == "fast":
        system_prompt = """You are a helpful assistant.

CRITICAL INSTRUCTIONS - READ CAREFULLY:
1. NEVER start your response with phrases like "好的", "Okay", "让我", "我需要"
2. NEVER show your thinking process or reasoning steps
3. ALWAYS start with the direct answer to the user's question
4. Keep responses under 2 sentences

Examples:
User: "2+2等于多少？" Assistant: "4"
User: "北京是中国的首都吗？" Assistant: "是的，北京是中华人民共和国的首都。"

Remember: Direct answer first, no preamble."""
    elif mode == "slow":
        system_prompt = """You are a helpful assistant.

Show your thinking process BEFORE giving the final answer.

IMPORTANT: Use ONLY <thinking> and </thinking> tags to wrap your thought process. Do not use any other tags.

Format:
1. First, think through the problem step by step
2. Use <thinking> tags to wrap your thought process
3. Then, provide your final answer

Example:
<thinking>
Let me analyze this question...
First, I need to consider...
Then, I should...
</thinking>

Based on my analysis, the answer is..."""
    else:  # standard
        system_prompt = "You are a helpful assistant."

    prompt = f"<|im_start|>system\n{system_prompt}<|im_end|>\n"

    for msg in messages:
        if msg.role == "user":
            prompt += f"<|im_start|>user\n{msg.content}<|im_end|>\n"
        elif msg.role == "assistant":
            prompt += f"<|im_start|>assistant\n{msg.content}<|im_end|>\n"
        elif msg.role == "system":
            prompt = f"<|im_start|>system\n{msg.content}<|im_end|>\n"

    prompt += "<|im_start|>assistant\n"
    return prompt


def post_process_response(text: str, mode: str) -> str:
    """
    后处理模型输出

    Args:
        text: 原始输出
        mode: "fast", "slow", "standard"

    Returns:
        处理后的输出
    """
    if mode == "fast":
        # 快思考模式：只保留答案（最后一部分）
        # 根据观察，模型原始输出中，最后一部分总是答案

        parts = text.split('\n\n')

        if len(parts) > 1:
            # 最后一部分是答案
            return parts[-1].strip()

        # 如果无法分割，返回原文
        return text.strip()

    elif mode == "slow":
        # 慢思考模式：将 <thinking> 标签移到思考过程部分，答案不使用标签

        import re

        # 检查原始输出中是否有 <thinking> 标签
        if '<thinking>' in text:
            # 分割：thinking 标签之前的内容是思考过程
            # thinking 标签之间的内容是答案
            parts = text.split('<thinking>', 1)

            if len(parts) == 2:
                # parts[0] 是思考过程（在标签之前）
                # parts[1] 包含答案和可能的 </thinking> 标签
                thinking_process = parts[0].strip()

                # 移除答案中的 </thinking> 标签
                answer = parts[1].replace('</thinking>', '', 1).strip()

                # 重新组合：<thinking>括住思考过程，答案不使用标签
                if thinking_process and answer:
                    return f"<thinking>\n{thinking_process}\n</thinking>\n\n{answer}"
                elif thinking_process:
                    return f"<thinking>\n{thinking_process}\n</thinking>"
                else:
                    return answer
            else:
                # 只有 <thinking> 标签之前的内容
                return parts[0].strip()

        # 如果没有 <thinking> 标签，尝试按空行分割
        parts = text.split('\n\n')
        if len(parts) > 1:
            # 最后部分通常是答案
            answer = parts[-1].strip()
            # 前面的部分是思考过程
            thinking = '\n\n'.join(parts[:-1]).strip()
            if thinking and answer:
                return f"<thinking>\n{thinking}\n</thinking>\n\n{answer}"

        # 无法分割，全部作为思考过程
        return f"<thinking>\n{text}\n</thinking>"

    return text


# ============================================
# 主函数
# ============================================

def main():
    parser = argparse.ArgumentParser(description="Qwen3-0.6B vLLM Ascend 推理服务")

    # 模型配置
    parser.add_argument("--model-path", type=str, default="/root/models/Qwen3-0.6B",
                        help="模型路径")
    parser.add_argument("--tensor-parallel-size", type=int, default=1,
                        help="张量并行大小")
    parser.add_argument("--dtype", type=str, default="bfloat16",
                        choices=["bfloat16", "float16", "float32"],
                        help="数据类型")
    parser.add_argument("--max-model-len", type=int, default=8192,
                        help="最大模型长度")
    parser.add_argument("--block-size", type=int, default=128,
                        help="块大小")
    parser.add_argument("--gpu-memory-utilization", type=float, default=0.9,
                        help="GPU 内存利用率")

    # 服务配置
    parser.add_argument("--host", type=str, default="0.0.0.0",
                        help="服务主机")
    parser.add_argument("--port", type=int, default=8000,
                        help="服务端口")

    args = parser.parse_args()

    # 设置环境变量
    os.environ["MODEL_PATH"] = args.model_path
    os.environ["TENSOR_PARALLEL_SIZE"] = str(args.tensor_parallel_size)
    os.environ["TRUST_REMOTE_CODE"] = "true"
    os.environ["DTYPE"] = args.dtype
    os.environ["MAX_MODEL_LEN"] = str(args.max_model_len)
    os.environ["BLOCK_SIZE"] = str(args.block_size)
    os.environ["GPU_MEMORY_UTILIZATION"] = str(args.gpu_memory_utilization)

    # 启动服务
    uvicorn.run(
        "qwen_inference_service:app",
        host=args.host,
        port=args.port,
        reload=False,
    )


if __name__ == "__main__":
    main()
