#!/bin/bash
# 文件名: bulk_cryptor.sh
# 用法：
#   单文件加密：./bulk_cryptor.sh encrypt input.txt output.enc --key-file secret.key
#   单文件解密：./bulk_cryptor.sh decrypt input.enc output.txt --key-file secret.key
#   批量加密：./bulk_cryptor.sh encrypt ./input_dir/ ./output_dir/ --key-file secret.key
#   批量解密：./bulk_cryptor.sh decrypt ./output_dir/ ./input_dir/ --key-file secret.key

set -euo pipefail

# 配置参数
CHUNK_SIZE=4M
CIPHER="aes-256-ctr"
THREADS=$(nproc)
KEY_FILE=""
LOG_FILE="cryptor.log"

show_help() {
    echo "Openssl文件加密/解密工具"
    echo "用法: $0 <encrypt|decrypt> <输入路径> <输出路径> --key-file <密钥文件>"
    echo ""
    echo "示例："
    echo "  # 加密单个文件"
    echo "  $0 encrypt input.txt output.enc --key-file secret.key"
    echo "  "
    echo "  # 解密单个文件"
    echo "  $0 decrypt input.enc output.txt --key-file secret.key"
    echo "  "
    echo "  # 批量加密目录"
    echo "  $0 encrypt ./input_dir/ ./output_dir/ --key-file secret.key"
    echo "  "
    echo "  # 批量解密目录"
    echo "  $0 decrypt ./output_dir/ ./input_dir/ --key-file secret.key"
    exit 0
}

# 密钥派生函数
derive_key() {
    local salt=$1
    local password=$2
    echo -n "${password}${salt}" | openssl dgst -sha256 -binary | xxd -p -c 32
}

# 单文件加密
encrypt_single() {
    local input=$1
    local output=$2
    local password=$3
    
    salt=$(openssl rand -hex 16)
    iv=$(openssl rand -hex 16)
    key=$(derive_key "$salt" "$password")
    
    # 确保输出目录存在
    mkdir -p "$(dirname "$output")"
    
    # 写入文件头
    echo -n "$salt$iv" | xxd -r -p > "$output"
    
    # 流式加密
    openssl enc -$CIPHER \
        -K "$key" \
        -iv "$iv" \
        -in "$input" \
        >> "$output" 2>>"$LOG_FILE"
    
    echo "$(date +'%Y-%m-%d %T') ENCRYPTED: $input -> $output" | tee -a "$LOG_FILE"
}

# 单文件解密
decrypt_single() {
    local input=$1
    local output=$2
    local password=$3
    
    # 读取文件头
    header=$(dd if="$input" bs=32 count=1 2>/dev/null | xxd -p -c 32)
    salt=${header:0:32}
    iv=${header:32:32}
    key=$(derive_key "$salt" "$password")
    
    # 确保输出目录存在
    mkdir -p "$(dirname "$output")"
    
    # 流式解密
    dd if="$input" bs=32 skip=1 2>/dev/null | \
    openssl enc -d -$CIPHER \
        -K "$key" \
        -iv "$iv" \
        -out "$output" 2>>"$LOG_FILE"
    
    echo "$(date +'%Y-%m-%d %T') DECRYPTED: $input -> $output" | tee -a "$LOG_FILE"
}

# 从密钥文件读取密码
get_password() {
    [[ -f "$KEY_FILE" ]] || {
        echo "错误：密钥文件 $KEY_FILE 不存在" >&2
        exit 1
    }
    head -n 1 "$KEY_FILE" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//'
}

# 批量处理函数
batch_process() {
    local operation=$1
    local input_path=$2
    local output_path=$3
    local password=$4
    local pattern=${5:-*}
    
    # 单文件模式
    if [[ -f "$input_path" ]]; then
        # 直接使用用户指定的输出路径
        if [[ "$operation" == "encrypt" ]]; then
            encrypt_single "$input_path" "$output_path" "$password"
        else
            decrypt_single "$input_path" "$output_path" "$password"
        fi
        return 0
    fi
    
    # 目录批量模式
    [[ -d "$input_path" ]] || {
        echo "错误：输入路径 $input_path 无效" >&2
        exit 1
    }
    
    mkdir -p "$output_path"
    local counter=0
    local files=()
    
    # 查找所有匹配的文件
    while IFS= read -r -d $'\0' file; do
        files+=("$file")
    done < <(find "$input_path" -type f -name "$pattern" -print0)
    
    for input_file in "${files[@]}"; do
        # 计算相对路径
        local rel_path="${input_file#$input_path}"
        [[ "${rel_path:0:1}" == '/' ]] && rel_path="${rel_path:1}"
        
        # 构建输出路径
        local output_file="${output_path%/}/${rel_path}"
        
        # 添加/移除扩展名
        if [[ "$operation" == "encrypt" ]]; then
            output_file="${output_file}.enc"
        elif [[ "$operation" == "decrypt" && "${output_file##*.}" == "enc" ]]; then
            output_file="${output_file%.enc}"
        fi
        
        # 并行执行
        if [[ "$operation" == "encrypt" ]]; then
            encrypt_single "$input_file" "$output_file" "$password" &
        else
            decrypt_single "$input_file" "$output_file" "$password" &
        fi
        
        # 控制并行数量
        counter=$((counter + 1))
        if (( counter % THREADS == 0 )); then
            wait
        fi
    done
    
    wait
    echo "批量操作完成! 共处理 ${#files[@]} 个文件"
    echo "查看详细日志: $LOG_FILE"
}

# 初始化日志
GLOBAL_START=$(date +%s.%N)
echo "==== 操作开始 ====" > "$LOG_FILE"
echo "时间: $(date)" >> "$LOG_FILE"
echo "参数: $*" >> "$LOG_FILE"

# 参数解析
OPERATION=""
INPUT_PATH=""
OUTPUT_PATH=""
PATTERN="*"

while [[ $# -gt 0 ]]; do
    case "$1" in
        encrypt|decrypt)
            OPERATION="$1"
            INPUT_PATH="$2"
            OUTPUT_PATH="$3"
            shift 3
            ;;
        --key-file)
            KEY_FILE="$2"
            shift 2
            ;;
        --pattern)
            PATTERN="$2"
            shift 2
            ;;
        -h|--help)
            show_help
            ;;
        *)
            echo "未知选项: $1" >&2
            show_help
            ;;
    esac
done

# 验证参数
if [[ -z "$OPERATION" || -z "$INPUT_PATH" || -z "$OUTPUT_PATH" || -z "$KEY_FILE" ]]; then
    echo "错误：缺少必要参数！" >&2
    show_help
fi

# 获取密码
PASSWORD=$(get_password)
[[ -n "$PASSWORD" ]] || {
    echo "错误：密钥文件内容为空" >&2
    exit 1
}

echo "使用密钥文件: $KEY_FILE" | tee -a "$LOG_FILE"

# 执行操作
batch_process "$OPERATION" "$INPUT_PATH" "$OUTPUT_PATH" "$PASSWORD" "$PATTERN"

GLOBAL_END=$(date +%s.%N)
total_time=$(echo "$GLOBAL_END - $GLOBAL_START" | bc)
time_print="===== 操作结束 (总耗时: ${total_time}s) ====="
echo $time_print
echo $time_print >> "$LOG_FILE"