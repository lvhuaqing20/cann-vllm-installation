#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""
Qwen3-0.6B vLLM Ascend API 调用示例

展示快/慢思考模式的推理 API 调用方法
"""

import requests
import json


# ============================================
# 配置
# ============================================

API_BASE_URL = "http://localhost:8000"
API_KEY = None  # 如果需要，设置 API Key


# ============================================
# 辅助函数
# ============================================

def create_chat_completion(messages, **kwargs):
    """创建聊天完成请求"""
    url = f"{API_BASE_URL}/v1/chat/completions"

    headers = {
        "Content-Type": "application/json",
    }

    if API_KEY:
        headers["Authorization"] = f"Bearer {API_KEY}"

    data = {
        "model": "Qwen3-0.6B",
        "messages": messages,
        **kwargs
    }

    response = requests.post(url, headers=headers, json=data)
    response.raise_for_status()
    return response.json()


# ============================================
# 示例 1: 标准模式
# ============================================

def example_standard_mode():
    """示例 1: 标准模式（默认行为）"""
    print("=" * 60)
    print("示例 1: 标准模式")
    print("=" * 60)

    messages = [
        {"role": "user", "content": "什么是人工智能？"}
    ]

    response = create_chat_completion(
        messages,
        temperature=0.7,
        max_tokens=512
    )

    print(f"\n问题: {messages[0]['content']}")
    print(f"\n回答: {response['choices'][0]['message']['content']}")
    print(f"\nToken 使用: {response['usage']}")
    print()


# ============================================
# 示例 2: 快思考模式
# ============================================

def example_fast_thinking():
    """示例 2: 快思考模式（快速响应）"""
    print("=" * 60)
    print("示例 2: 快思考模式")
    print("=" * 60)

    messages = [
        {"role": "user", "content": "北京今天天气怎么样？"}
    ]

    response = create_chat_completion(
        messages,
        fast_thinking=True,  # 启用快思考模式
        max_tokens=256
    )

    print(f"\n问题: {messages[0]['content']}")
    print(f"\n回答: {response['choices'][0]['message']['content']}")
    print(f"\nToken 使用: {response['usage']}")
    print("\n说明: 快思考模式使用低 temperature (0.3)，适合快速回答事实性问题")
    print()


# ============================================
# 示例 3: 慢思考模式
# ============================================

def example_slow_thinking():
    """示例 3: 慢思考模式（深度推理）"""
    print("=" * 60)
    print("示例 3: 慢思考模式")
    print("=" * 60)

    messages = [
        {"role": "user", "content": "请详细分析量子计算对未来密码学的影响"}
    ]

    response = create_chat_completion(
        messages,
        slow_thinking=True,           # 启用慢思考模式
        thinking_tokens=1024,          # 预留 1024 个思考 tokens
        max_tokens=2048
    )

    print(f"\n问题: {messages[0]['content']}")
    print(f"\n回答: {response['choices'][0]['message']['content']}")
    print(f"\nToken 使用: {response['usage']}")
    print("\n说明: 慢思考模式使用高 temperature (0.9)，预留思考时间，适合深度推理")
    print()


# ============================================
# 示例 4: 多轮对话
# ============================================

def example_multi_turn_chat():
    """示例 4: 多轮对话"""
    print("=" * 60)
    print("示例 4: 多轮对话")
    print("=" * 60)

    messages = [
        {"role": "system", "content": "你是一个专业的 Python 编程助手。"},
        {"role": "user", "content": "如何用 Python 实现快速排序？"},
    ]

    # 第一轮
    response = create_chat_completion(messages, temperature=0.7, max_tokens=512)
    assistant_message = response['choices'][0]['message']['content']

    print(f"\n用户: {messages[1]['content']}")
    print(f"\n助手: {assistant_message}")

    # 第二轮
    messages.append({"role": "assistant", "content": assistant_message})
    messages.append({"role": "user", "content": "能否优化一下空间复杂度？"})

    response = create_chat_completion(messages, temperature=0.7, max_tokens=512)
    print(f"\n用户: {messages[-1]['content']}")
    print(f"\n助手: {response['choices'][0]['message']['content']}")
    print()


# ============================================
# 示例 5: 流式响应
# ============================================

def example_streaming():
    """示例 5: 流式响应"""
    print("=" * 60)
    print("示例 5: 流式响应")
    print("=" * 60)

    url = f"{API_BASE_URL}/v1/chat/completions"

    messages = [
        {"role": "user", "content": "讲一个简短的故事"}
    ]

    data = {
        "model": "Qwen3-0.6B",
        "messages": messages,
        "stream": True,
        "max_tokens": 500
    }

    print(f"\n问题: {messages[0]['content']}")
    print("\n回答（流式）: ", end="", flush=True)

    response = requests.post(url, json=data, stream=True)

    for line in response.iter_lines():
        if line:
            line = line.decode('utf-8')
            if line.startswith('data: '):
                data_str = line[6:]
                if data_str == '[DONE]':
                    break
                try:
                    chunk = json.loads(data_str)
                    if 'choices' in chunk and len(chunk['choices']) > 0:
                        delta = chunk['choices'][0].get('delta', {})
                        content = delta.get('content', '')
                        print(content, end="", flush=True)
                except json.JSONDecodeError:
                    pass

    print("\n")


# ============================================
# 示例 6: 不同 temperature 对比
# ============================================

def example_temperature_comparison():
    """示例 6: 不同 temperature 对比"""
    print("=" * 60)
    print("示例 6: 不同 temperature 对比")
    print("=" * 60)

    messages = [
        {"role": "user", "content": "写一句关于春天的诗"}
    ]

    temperatures = [0.1, 0.7, 1.0]

    for temp in temperatures:
        response = create_chat_completion(
            messages,
            temperature=temp,
            max_tokens=100
        )

        print(f"\nTemperature = {temp}:")
        print(f"  {response['choices'][0]['message']['content'].strip()}")
        print()


# ============================================
# 主函数
# ============================================

def main():
    """运行所有示例"""
    print("\n" + "=" * 60)
    print("  Qwen3-0.6B vLLM Ascend API 调用示例")
    print("=" * 60)
    print()

    try:
        # 健康检查
        response = requests.get(f"{API_BASE_URL}/health")
        print(f"✅ 服务状态: {response.json()['status']}\n")
    except requests.exceptions.ConnectionError:
        print("❌ 无法连接到服务，请确保推理服务已启动")
        print("   启动命令: bash /root/cann-vllm-installation/qwen-inference.sh")
        return

    # 运行示例
    example_standard_mode()
    example_fast_thinking()
    example_slow_thinking()
    example_multi_turn_chat()
    example_temperature_comparison()

    print("=" * 60)
    print("  所有示例运行完成！")
    print("=" * 60)


if __name__ == "__main__":
    main()
