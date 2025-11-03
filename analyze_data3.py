#!/usr/bin/env python3
"""
FinBERT分析data3.xlsx脚本
使用本地下载的FinBERT模型对data3.xlsx进行情感分类
"""
import pandas as pd
import numpy as np
import torch
from transformers import AutoTokenizer, AutoModelForSequenceClassification
from torch.utils.data import Dataset, DataLoader
from tqdm import tqdm
from sklearn.metrics import accuracy_score, precision_recall_fscore_support, classification_report, confusion_matrix
import matplotlib.pyplot as plt
import seaborn as sns
import warnings
warnings.filterwarnings('ignore')

print("=" * 70)
print("FinBERT 金融文本情感分类 - data3.xlsx 分析")
print("=" * 70)

# ================== 1. 环境检查 ==================
print("\n[1/8] 检查环境...")
print(f"PyTorch版本: {torch.__version__}")
print(f"CUDA可用: {torch.cuda.is_available()}")
if torch.cuda.is_available():
    print(f"GPU数量: {torch.cuda.device_count()}")
    for i in range(torch.cuda.device_count()):
        print(f"  GPU {i}: {torch.cuda.get_device_name(i)}")

# ================== 2. 读取数据 ==================
print("\n[2/8] 读取数据...")
df = pd.read_excel('/workspace/data3.xlsx')
print(f"原始数据量: {len(df)} 行")
print(f"列名: {list(df.columns)}")

# 删除缺失值
df = df.dropna(subset=['text', 'label'])
print(f"清洗后数据量: {len(df)} 行")

print("\n原始label分布:")
print(df['label'].value_counts().sort_index())

# ================== 3. 标签映射 ==================
print("\n[3/8] 标签映射...")
# data3标签: -1.0=负面, 0.0=中性, 1.0=正面
# FinBERT标签: 0=positive, 1=negative, 2=neutral
label_mapping = {
    1.0: 0,   # 正面 -> positive
    -1.0: 1,  # 负面 -> negative
    0.0: 2    # 中性 -> neutral
}

df['finbert_label'] = df['label'].map(label_mapping)
print("标签映射:")
print("  data3: 1.0 (正面)  → FinBERT: 0 (positive)")
print("  data3: -1.0 (负面) → FinBERT: 1 (negative)")
print("  data3: 0.0 (中性)  → FinBERT: 2 (neutral)")

# ================== 4. 自定义数据集类 ==================
class FinancialNewsDataset(Dataset):
    def __init__(self, texts, labels, tokenizer, max_length=512):
        self.texts = texts
        self.labels = labels
        self.tokenizer = tokenizer
        self.max_length = max_length

    def __len__(self):
        return len(self.texts)

    def __getitem__(self, idx):
        text = str(self.texts[idx])
        label = self.labels[idx]

        encoding = self.tokenizer(
            text,
            add_special_tokens=True,
            max_length=self.max_length,
            padding='max_length',
            truncation=True,
            return_attention_mask=True,
            return_tensors='pt'
        )

        return {
            'input_ids': encoding['input_ids'].flatten(),
            'attention_mask': encoding['attention_mask'].flatten(),
            'label': torch.tensor(label, dtype=torch.long)
        }

# ================== 5. 加载模型 ==================
print("\n[4/8] 加载FinBERT模型...")
model_path = "/workspace/models/finbert"

tokenizer = AutoTokenizer.from_pretrained(model_path)
model = AutoModelForSequenceClassification.from_pretrained(model_path)

# 使用DataParallel利用双GPU
device = torch.device('cuda' if torch.cuda.is_available() else 'cpu')
if torch.cuda.device_count() > 1:
    print(f"使用 {torch.cuda.device_count()} 个GPU进行并行计算")
    model = torch.nn.DataParallel(model)

model = model.to(device)
print(f"模型已加载到设备: {device}")

# ================== 6. 创建数据加载器 ==================
print("\n[5/8] 创建数据加载器...")
texts = df['text'].tolist()
labels = df['finbert_label'].tolist()

dataset = FinancialNewsDataset(texts, labels, tokenizer, max_length=512)

# 根据GPU数量调整batch_size
batch_size = 32 * torch.cuda.device_count() if torch.cuda.is_available() else 16
dataloader = DataLoader(dataset, batch_size=batch_size, shuffle=False, num_workers=4)

print(f"Batch size: {batch_size}")
print(f"总批次数: {len(dataloader)}")

# ================== 7. 进行预测 ==================
print("\n[6/8] 开始进行预测...")

model.eval()
all_predictions = []
all_true_labels = []

with torch.no_grad():
    for batch in tqdm(dataloader, desc="预测进度"):
        input_ids = batch['input_ids'].to(device)
        attention_mask = batch['attention_mask'].to(device)
        labels_batch = batch['label'].to(device)

        outputs = model(input_ids=input_ids, attention_mask=attention_mask)
        logits = outputs.logits if hasattr(outputs, 'logits') else outputs[0]
        predictions = torch.argmax(logits, dim=-1)

        all_predictions.extend(predictions.cpu().numpy())
        all_true_labels.extend(labels_batch.cpu().numpy())

print("预测完成！")

# ================== 8. 计算评估指标 ==================
print("\n[7/8] 计算评估指标...")

accuracy = accuracy_score(all_true_labels, all_predictions)
precision, recall, f1, _ = precision_recall_fscore_support(
    all_true_labels, all_predictions, average='weighted'
)

print("=" * 70)
print("FinBERT模型性能评估结果 (data3.xlsx)")
print("=" * 70)
print(f"准确率 (Accuracy): {accuracy:.4f} ({accuracy*100:.2f}%)")
print(f"精确率 (Precision): {precision:.4f}")
print(f"召回率 (Recall): {recall:.4f}")
print(f"F1分数: {f1:.4f}")
print("=" * 70)

# 详细的分类报告
target_names = ['正面 (Positive)', '负面 (Negative)', '中性 (Neutral)']
print("\n详细分类报告:")
print(classification_report(all_true_labels, all_predictions, target_names=target_names))

# 混淆矩阵可视化
cm = confusion_matrix(all_true_labels, all_predictions)

plt.figure(figsize=(10, 8))
sns.heatmap(cm, annot=True, fmt='d', cmap='Blues',
            xticklabels=target_names,
            yticklabels=target_names)
plt.title('FinBERT 混淆矩阵 (data3)', fontsize=16, fontproperties='SimHei')
plt.ylabel('真实标签', fontsize=12, fontproperties='SimHei')
plt.xlabel('预测标签', fontsize=12, fontproperties='SimHei')
plt.tight_layout()
plt.savefig('/workspace/data3_confusion_matrix.png', dpi=300, bbox_inches='tight')
print("\n混淆矩阵已保存为 data3_confusion_matrix.png")

# 各类别准确率
print("\n各类别准确率分析:")
for i, label_name in enumerate(target_names):
    mask = np.array(all_true_labels) == i
    if mask.sum() > 0:
        class_accuracy = accuracy_score(
            np.array(all_true_labels)[mask],
            np.array(all_predictions)[mask]
        )
        class_count = mask.sum()
        print(f"{label_name}: {class_accuracy:.4f} ({class_accuracy*100:.2f}%) - {class_count}条数据")

# ================== 9. 保存结果 ==================
print("\n[8/8] 保存结果...")
results_df = df.copy()
results_df['predicted_label'] = all_predictions

# 将数字标签转换回文字标签
label_to_text = {0: 'positive', 1: 'negative', 2: 'neutral'}
results_df['predicted_sentiment'] = results_df['predicted_label'].map(label_to_text)
results_df['true_sentiment'] = results_df['finbert_label'].map(label_to_text)

# 添加原始标签
original_label_map = {1.0: 'positive', -1.0: 'negative', 0.0: 'neutral'}
results_df['original_label_text'] = results_df['label'].map(original_label_map)

results_df.to_csv('/workspace/data3_finbert_predictions.csv', index=False, encoding='utf-8-sig')
print("预测结果已保存到 data3_finbert_predictions.csv")

# 展示错误分类示例
wrong_predictions = results_df[results_df['finbert_label'] != results_df['predicted_label']]
print(f"\n错误分类样本数: {len(wrong_predictions)}")
print(f"错误率: {len(wrong_predictions)/len(results_df)*100:.2f}%")

if len(wrong_predictions) > 0:
    print("\n部分错误分类示例（前5个）:")
    for idx, row in wrong_predictions.head(5).iterrows():
        print(f"\nID: {row['text_id']}")
        print(f"文本: {row['text'][:100]}...")
        print(f"真实标签: {row['true_sentiment']}")
        print(f"预测标签: {row['predicted_sentiment']}")
        print("-" * 70)

print("\n" + "=" * 70)
print("分析完成！")
print("=" * 70)
print("\n生成的文件:")
print("  1. data3_finbert_predictions.csv - 完整预测结果")
print("  2. data3_confusion_matrix.png - 混淆矩阵图")
