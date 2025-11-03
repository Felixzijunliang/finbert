# 使用NVIDIA CUDA基础镜像，支持GPU加速
FROM nvidia/cuda:11.8.0-cudnn8-runtime-ubuntu22.04

# 设置工作目录
WORKDIR /workspace

# 避免交互式安装
ENV DEBIAN_FRONTEND=noninteractive

# 配置HuggingFace镜像源（解决国内网络访问问题）
ENV HF_ENDPOINT=https://hf-mirror.com

# 安装Python和必要的系统依赖
RUN apt-get update && apt-get install -y \
    python3.9 \
    python3-pip \
    python3-dev \
    git \
    wget \
    vim \
    && rm -rf /var/lib/apt/lists/*

# 升级pip
RUN pip3 install --upgrade pip

# 复制requirements文件
COPY requirements.txt /workspace/

# 安装Python依赖
RUN pip3 install --no-cache-dir -r requirements.txt

# 安装Jupyter
RUN pip3 install jupyter jupyterlab

# 暴露Jupyter端口
EXPOSE 8888

# 设置Jupyter配置
RUN mkdir -p /root/.jupyter && \
    echo "c.NotebookApp.ip = '0.0.0.0'" >> /root/.jupyter/jupyter_notebook_config.py && \
    echo "c.NotebookApp.allow_root = True" >> /root/.jupyter/jupyter_notebook_config.py && \
    echo "c.NotebookApp.open_browser = False" >> /root/.jupyter/jupyter_notebook_config.py

# 默认命令：启动Jupyter Lab
CMD ["jupyter", "lab", "--ip=0.0.0.0", "--port=8888", "--no-browser", "--allow-root", "--NotebookApp.token=''", "--NotebookApp.password=''"]

