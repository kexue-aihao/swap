#!/bin/bash

# 检查是否以root用户运行
if [ "$(id -u)" -ne 0 ]; then
    echo "错误：此脚本需要以root权限运行。请使用sudo或切换到root用户。" >&2
    exit 1
fi

# 检查系统发行版
check_distro() {
    if [ -f /etc/os-release ]; then
        . /etc/os-release
        if [[ $ID == "debian" || $ID == "ubuntu" || $ID_LIKE == *"debian"* || $ID_LIKE == *"ubuntu"* ]]; then
            return 0
        else
            echo "错误：此脚本仅支持Debian和Ubuntu系统。" >&2
            return 1
        fi
    else
        echo "错误：无法检测系统发行版。" >&2
        return 1
    fi
}

# 检查交换内存大小输入
get_swap_size() {
    read -p "请输入要配置的交换内存大小（1-32G）：" SIZE
    
    # 检查输入是否为数字
    if ! [[ $SIZE =~ ^[0-9]+$ ]]; then
        echo "错误：请输入有效的数字。" >&2
        return 1
    fi
    
    # 检查输入是否在有效范围内
    if [ $SIZE -lt 1 ] || [ $SIZE -gt 32 ]; then
        echo "错误：交换内存大小必须在1G到32G之间。" >&2
        return 1
    fi
    
    return 0
}

# 配置交换内存
configure_swap() {
    local SIZE=$1
    local SWAP_FILE="/swapfile"
    
    echo "正在配置${SIZE}G交换内存..."
    
    # 检查是否已存在交换文件
    if [ -f "$SWAP_FILE" ]; then
        echo "检测到已存在交换文件，正在禁用并删除..."
        swapoff "$SWAP_FILE"
        rm -f "$SWAP_FILE"
    fi
    
    # 创建交换文件
    echo "创建${SIZE}G交换文件..."
    if command -v fallocate &> /dev/null; then
        fallocate -l "${SIZE}G" "$SWAP_FILE"
    else
        echo "fallocate命令不可用，使用dd命令创建交换文件..."
        dd if=/dev/zero of="$SWAP_FILE" bs=1G count=$SIZE status=progress
    fi
    
    # 设置文件权限
    chmod 600 "$SWAP_FILE"
    
    # 设置交换文件
    mkswap "$SWAP_FILE"
    
    # 启用交换文件
    swapon "$SWAP_FILE"
    
    # 配置开机自动挂载
    echo "配置开机自动挂载..."
    if ! grep -q "$SWAP_FILE" /etc/fstab; then
        echo "$SWAP_FILE none swap sw 0 0" >> /etc/fstab
    fi
    
    echo "交换内存配置完成！"
    echo "当前交换内存状态："
    free -h
}

# 主程序
main() {
    # 检查系统
    if ! check_distro; then
        exit 1
    fi
    
    # 获取有效的交换内存大小
    while ! get_swap_size; do
        true
    done
    
    # 配置交换内存
    configure_swap $SIZE
}

# 运行主程序
main
    
