@echo off
REM FinBERT 项目部署脚本 (Windows版本)
REM 用于将代码和数据传输到远程服务器

echo ==========================================
echo FinBERT 项目部署脚本 (Windows版本)
echo ==========================================
echo.

REM 配置信息
set SERVER_IP=104.224.158.247
set SERVER_PORT=4332
set SERVER_USER=root
set REMOTE_DIR=~/finbert

echo 检查必要文件...
if not exist "data1.csv" (
    echo 错误: 找不到文件 data1.csv
    exit /b 1
)
if not exist "data2.csv" (
    echo 错误: 找不到文件 data2.csv
    exit /b 1
)
if not exist "finbert_classification.ipynb" (
    echo 错误: 找不到文件 finbert_classification.ipynb
    exit /b 1
)
if not exist "Dockerfile" (
    echo 错误: 找不到文件 Dockerfile
    exit /b 1
)
if not exist "requirements.txt" (
    echo 错误: 找不到文件 requirements.txt
    exit /b 1
)
if not exist "docker-compose.yml" (
    echo 错误: 找不到文件 docker-compose.yml
    exit /b 1
)

echo 完成 所有必要文件都存在
echo.

echo 注意: Windows下需要安装SSH客户端或使用WinSCP等工具
echo.
echo 请选择传输方式:
echo 1. 使用SCP命令行传输（需要OpenSSH）
echo 2. 显示手动传输指令
echo.
set /p choice=请输入选择 (1/2): 

if "%choice%"=="1" (
    echo.
    echo 开始传输文件到服务器...
    echo.
    
    REM 创建远程目录
    ssh -p %SERVER_PORT% %SERVER_USER%@%SERVER_IP% "mkdir -p %REMOTE_DIR%"
    
    REM 传输文件
    scp -P %SERVER_PORT% data1.csv %SERVER_USER%@%SERVER_IP%:%REMOTE_DIR%/
    scp -P %SERVER_PORT% data2.csv %SERVER_USER%@%SERVER_IP%:%REMOTE_DIR%/
    scp -P %SERVER_PORT% finbert_classification.ipynb %SERVER_USER%@%SERVER_IP%:%REMOTE_DIR%/
    scp -P %SERVER_PORT% Dockerfile %SERVER_USER%@%SERVER_IP%:%REMOTE_DIR%/
    scp -P %SERVER_PORT% requirements.txt %SERVER_USER%@%SERVER_IP%:%REMOTE_DIR%/
    scp -P %SERVER_PORT% docker-compose.yml %SERVER_USER%@%SERVER_IP%:%REMOTE_DIR%/
    scp -P %SERVER_PORT% 部署说明.md %SERVER_USER%@%SERVER_IP%:%REMOTE_DIR%/
    
    echo.
    echo 传输完成！
) else (
    echo.
    echo ==========================================
    echo 手动传输指令
    echo ==========================================
    echo.
    echo 方法1: 使用WinSCP（推荐）
    echo 1. 下载并安装 WinSCP: https://winscp.net/
    echo 2. 新建连接:
    echo    - 文件协议: SFTP
    echo    - 主机名: %SERVER_IP%
    echo    - 端口号: %SERVER_PORT%
    echo    - 用户名: %SERVER_USER%
    echo 3. 连接后，创建目录 finbert
    echo 4. 将所有文件拖拽到 finbert 目录
    echo.
    echo 方法2: 使用命令行SCP
    echo 请在PowerShell或CMD中执行以下命令:
    echo.
    echo scp -P %SERVER_PORT% data1.csv %SERVER_USER%@%SERVER_IP%:%REMOTE_DIR%/
    echo scp -P %SERVER_PORT% data2.csv %SERVER_USER%@%SERVER_IP%:%REMOTE_DIR%/
    echo scp -P %SERVER_PORT% finbert_classification.ipynb %SERVER_USER%@%SERVER_IP%:%REMOTE_DIR%/
    echo scp -P %SERVER_PORT% Dockerfile %SERVER_USER%@%SERVER_IP%:%REMOTE_DIR%/
    echo scp -P %SERVER_PORT% requirements.txt %SERVER_USER%@%SERVER_IP%:%REMOTE_DIR%/
    echo scp -P %SERVER_PORT% docker-compose.yml %SERVER_USER%@%SERVER_IP%:%REMOTE_DIR%/
    echo.
)

echo.
echo ==========================================
echo 下一步操作
echo ==========================================
echo.
echo 1. 连接到服务器:
echo    ssh -p %SERVER_PORT% %SERVER_USER%@%SERVER_IP%
echo.
echo 2. 进入项目目录:
echo    cd %REMOTE_DIR%
echo.
echo 3. 构建并启动Docker容器:
echo    docker-compose up -d --build
echo.
echo 4. 查看容器日志:
echo    docker logs finbert_classification
echo.
echo 5. 建立SSH隧道（在本地电脑执行）:
echo    ssh -p %SERVER_PORT% -L 8888:localhost:8888 %SERVER_USER%@%SERVER_IP%
echo.
echo 6. 在浏览器中访问:
echo    http://localhost:8888
echo.
echo 详细说明请参考 部署说明.md
echo.
pause

