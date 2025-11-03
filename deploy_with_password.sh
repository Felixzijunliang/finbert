#!/bin/bash

# FinBERT 项目部署脚本（支持密码认证）
# 用于将代码和数据传输到远程服务器

# 配置信息
SERVER_IP="104.224.158.247"
SERVER_PORT="4332"
SERVER_USER="root"
REMOTE_DIR="~/finbert"

echo "=========================================="
echo "FinBERT 项目部署脚本（密码认证版）"
echo "=========================================="
echo ""

# 检查sftp是否可用
if ! command -v sftp &> /dev/null; then
    echo "错误: sftp命令不可用，请安装OpenSSH客户端"
    exit 1
fi

# 检查文件是否存在
echo "检查必要文件..."
required_files=(
    "data1.csv"
    "data2.csv"
    "finbert_classification.ipynb"
    "Dockerfile"
    "requirements.txt"
    "docker-compose.yml"
    "部署说明.md"
)

for file in "${required_files[@]}"; do
    if [ ! -f "$file" ]; then
        echo "错误: 找不到文件 $file"
        exit 1
    fi
done
echo "✓ 所有必要文件都存在"
echo ""

echo "提示: 此脚本将多次要求输入密码"
echo "建议配置SSH密钥以避免重复输入密码"
echo ""
read -p "按回车继续，或按Ctrl+C取消..."
echo ""

# 压缩文件
echo "正在压缩文件..."
tar -czf finbert_project.tar.gz \
    data1.csv \
    data2.csv \
    finbert_classification.ipynb \
    Dockerfile \
    requirements.txt \
    docker-compose.yml \
    部署说明.md

if [ $? -ne 0 ]; then
    echo "✗ 压缩失败"
    exit 1
fi

echo "✓ 压缩完成"
echo ""

# 使用sftp传输（支持密码认证）
echo "开始传输文件到服务器..."
echo "请输入服务器密码："
echo ""

sftp -P $SERVER_PORT $SERVER_USER@$SERVER_IP << EOF
put finbert_project.tar.gz
bye
EOF

if [ $? -eq 0 ]; then
    echo ""
    echo "✓ 传输成功"
    echo ""
    echo "正在服务器上解压..."
    echo "请再次输入服务器密码："
    echo ""
    
    ssh -p $SERVER_PORT $SERVER_USER@$SERVER_IP << 'SSHEOF'
        cd ~
        if [ -d "finbert" ]; then
            echo "备份现有finbert目录..."
            mv finbert finbert_backup_$(date +%Y%m%d_%H%M%S)
        fi
        mkdir -p finbert
        tar -xzf finbert_project.tar.gz -C finbert/
        rm finbert_project.tar.gz
        echo "✓ 解压完成"
        echo ""
        echo "文件列表："
        ls -lh finbert/
SSHEOF
    
    # 删除本地压缩文件
    rm finbert_project.tar.gz
    echo ""
    echo "✓ 部署完成！"
else
    echo ""
    echo "✗ 传输失败"
    echo ""
    echo "可能的原因："
    echo "1. 密码输入错误"
    echo "2. 服务器不支持密码认证（仅支持密钥认证）"
    echo "3. 网络连接问题"
    echo ""
    echo "建议: 配置SSH密钥认证（参考下方说明）"
    rm finbert_project.tar.gz
    exit 1
fi

echo ""
echo "=========================================="
echo "下一步操作"
echo "=========================================="
echo ""
echo "1. 连接到服务器："
echo "   ssh -p $SERVER_PORT $SERVER_USER@$SERVER_IP"
echo ""
echo "2. 进入项目目录："
echo "   cd finbert"
echo ""
echo "3. 构建并启动Docker容器："
echo "   docker-compose up -d --build"
echo ""
echo "4. 查看容器日志："
echo "   docker logs finbert_classification"
echo ""
echo "5. 建立SSH隧道（在本地电脑执行）："
echo "   ssh -p $SERVER_PORT -L 8888:localhost:8888 $SERVER_USER@$SERVER_IP"
echo ""
echo "6. 在浏览器中访问："
echo "   http://localhost:8888"
echo ""
echo "=========================================="
echo "如何配置SSH密钥（避免重复输入密码）"
echo "=========================================="
echo ""
echo "1. 生成SSH密钥（如果还没有）："
echo "   ssh-keygen -t ed25519"
echo ""
echo "2. 复制公钥到服务器："
echo "   ssh-copy-id -p $SERVER_PORT $SERVER_USER@$SERVER_IP"
echo ""
echo "3. 测试连接："
echo "   ssh -p $SERVER_PORT $SERVER_USER@$SERVER_IP"
echo ""
echo "配置后，下次可以使用 ./deploy.sh 脚本"
echo ""

