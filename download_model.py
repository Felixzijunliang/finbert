#!/usr/bin/env python3
"""
手动下载FinBERT模型，绕过SSL验证问题
"""
import os
import urllib.request
import ssl
import json

# 创建未验证的SSL上下文
context = ssl._create_unverified_context()

# FinBERT模型的文件列表
MODEL_NAME = "ProsusAI/finbert"
BASE_URL = "https://huggingface.co/ProsusAI/finbert/resolve/main/"

# 需要下载的文件
FILES = [
    "config.json",
    "pytorch_model.bin",
    "tokenizer_config.json",
    "vocab.txt",
    "special_tokens_map.json",
]

# 本地保存路径
LOCAL_DIR = "/workspace/models/finbert"
os.makedirs(LOCAL_DIR, exist_ok=True)

print(f"开始下载FinBERT模型到 {LOCAL_DIR}")
print("=" * 60)

for filename in FILES:
    url = BASE_URL + filename
    local_path = os.path.join(LOCAL_DIR, filename)

    if os.path.exists(local_path):
        print(f"✓ {filename} 已存在，跳过")
        continue

    try:
        print(f"正在下载: {filename}...", end=" ", flush=True)
        # 使用urllib.request.urlopen with SSL context
        with urllib.request.urlopen(url, context=context, timeout=60) as response:
            with open(local_path, 'wb') as f:
                f.write(response.read())
        file_size = os.path.getsize(local_path) / (1024 * 1024)  # MB
        print(f"完成 ({file_size:.2f} MB)")
    except Exception as e:
        print(f"失败: {e}")
        if os.path.exists(local_path):
            os.remove(local_path)

print("=" * 60)
print(f"模型下载完成！保存在: {LOCAL_DIR}")
print(f"\n在notebook中使用以下代码加载模型:")
print(f"  tokenizer = AutoTokenizer.from_pretrained('{LOCAL_DIR}')")
print(f"  model = AutoModelForSequenceClassification.from_pretrained('{LOCAL_DIR}')")
