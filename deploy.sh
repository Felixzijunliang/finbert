#!/bin/bash

# FinBERT 项目部署脚本
# 用于将代码和数据传输到远程服务器

# 配置信息
SERVER_IP="104.224.158.247"
SERVER_PORT="4332"
SERVER_USER="root"
REMOTE_DIR="~/finbert"

echo "=========================================="
echo "FinBERT 项目部署脚本"
echo "=========================================="
echo ""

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

# 询问是否压缩传输
read -p "是否压缩后传输（推荐，可加快传输速度）？(y/n): " compress_choice

if [ "$compress_choice" = "y" ] || [ "$compress_choice" = "Y" ]; then
    echo ""
    echo "正在压缩文件..."
    tar -czf finbert_project.tar.gz \
        data1.csv \
        data2.csv \
        finbert_classification.ipynb \
        Dockerfile \
        requirements.txt \
        docker-compose.yml \
        部署说明.md
    
    echo "✓ 压缩完成"
    echo ""
    echo "开始传输压缩文件到服务器..."
    scp -P $SERVER_PORT finbert_project.tar.gz $SERVER_USER@$SERVER_IP:~/
    
    if [ $? -eq 0 ]; then
        echo "✓ 传输成功"
        echo ""
        echo "正在服务器上解压..."
        ssh -p $SERVER_PORT $SERVER_USER@$SERVER_IP << 'EOF'
            cd ~
            rm -rf finbert
            mkdir -p finbert
            tar -xzf finbert_project.tar.gz -C finbert/
            rm finbert_project.tar.gz
            echo "✓ 解压完成"
            ls -lh finbert/
EOF
        
        # 删除本地压缩文件
        rm finbert_project.tar.gz
        echo ""
        echo "✓ 部署完成！"
    else
        echo "✗ 传输失败，请检查网络连接和服务器配置"
        rm finbert_project.tar.gz
        exit 1
    fi
else
    echo ""
    echo "开始直接传输文件到服务器..."
    
    # 在服务器上创建目录
    ssh -p $SERVER_PORT $SERVER_USER@$SERVER_IP "mkdir -p $REMOTE_DIR"
    
    # 使用rsync传输文件（显示进度）
    rsync -avz --progress -e "ssh -p $SERVER_PORT" \
        data1.csv \
        data2.csv \
        finbert_classification.ipynb \
        Dockerfile \
        requirements.txt \
        docker-compose.yml \
        部署说明.md \
        $SERVER_USER@$SERVER_IP:$REMOTE_DIR/
    
    if [ $? -eq 0 ]; then
        echo ""
        echo "✓ 传输成功"
    else
        echo ""
        echo "✗ 传输失败，请检查网络连接和服务器配置"
        exit 1
    fi
fi

echo ""
echo "=========================================="
echo "部署完成！"
echo "=========================================="
echo ""
echo "下一步操作："
echo "1. 连接到服务器："
echo "   ssh -p $SERVER_PORT $SERVER_USER@$SERVER_IP"
echo ""
echo "2. 进入项目目录："
echo "   cd $REMOTE_DIR"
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
echo "详细说明请参考 部署说明.md"
echo ""

