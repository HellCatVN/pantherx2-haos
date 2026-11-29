                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                #!/bin/bash

# =============================================================================
# Script: zwgusb2haos_open.sh
# Description: Write Home Assistant OS to ZWG USB devices
# Author: WaxGourd
# License: MIT
# Copyright (c) 2026
# Build Time: 2026-02-26 20:13:31
# =============================================================================

# 配置变量
APP_VER="V4.4"
SL="en"
O_UBOOT=""
SHOW="1"
AUTO="1"
IMODE="l"
UMODE="no"
FIDFILE="ufid"
DISIMAGE=""
SGHCR=""
SGH=""
LED_SLEEP="0.03"
LED_STAT="/tmp/led_stat"
END_POWEROFF="5"
N_UBOOT=""
EMMC_LIFE_LIMIT="10"
YES="1"
DEFAULT_DTB=""
EMMC_LOWER_LIMIT="2"
allow_machines='panther_x2(黑豹x2)'

user_choice=""
select_ghcr=''
select_gh=''
select_uboot=''
countdown_seconds=10
split_line="--------------------------------------------------------------------------------------"

# 通用函数

# choice_img
function choice_img() {
    # 如果是仅写uboot模式或禁用镜像写入,则直接返回
    if [ -n "$O_UBOOT" -o -n "$DISIMAGE" ]; then
        return
    fi

    # 如果IMODE为no则跳过镜像写入
    if [ "$IMODE" == "no" ]; then
        return
    fi

    echo "====================================================="
    show "$SL" "select wghaos system image file:" "选择冬瓜haos系统镜像文件:"

    # 查找所有以haos开头的img.xz文件并按修改时间排序
    local img_files=($(ls -t haos*.img.xz 2>/dev/null))
    local count_img_file=${#img_files[@]}

    if [ "$count_img_file" = 0 ]; then
        show "$SL" "No haos*.img.xz files found , Exit!" "没有找到冬瓜haos系统镜像文件(haos*.img.xz),退出!" "warn"
        write_err "choice_img" "NO_HAOS_IMAGE"
    fi

    # 显示所有可用镜像文件
    for ((i = 0; i < ${#img_files[@]}; i++)); do
        local img_name=$(basename "${img_files[$i]}" .img.xz)
        echo "$((i + 1)) - $img_name"
    done

    # 自动选择逻辑
    if [ "$AUTO" == "1" -a "$count_img_file" == "1" ]; then
        select_img="${img_files[0]}"
        show "$SL" "=>auto select $select_img" "=>自动选择了 $select_img"
        echo ""
        return
    fi

    # 手动选择逻辑
    if [ "$SL" == "en" ]; then
        read -p "Please enter a number for the image file name[1-$count_img_file]: " fdonum
    else
        read -p "请输入压缩镜像文件的编号[1-$count_img_file]: " fdonum
    fi

    # 验证输入
    if [[ "$fdonum" =~ ^[0-9]+$ ]] && [ "$fdonum" -ge 1 ] && [ "$fdonum" -le "$count_img_file" ]; then
        select_img="${img_files[$((fdonum - 1))]}"
    else
        show "$SL" "Invalid selection, please try again" "无效的选择,请重试" "warn"
        exit 0
    fi

    # 验证选择的文件
    if [ ! -f "$select_img" ]; then
        show "$SL" "Error select image file , Exit!" "错误的选择压缩镜像文件,退出!"
        write_err "choice_img" "INVALID_IMAGE"
    fi

    # 显示选择结果
    show "$SL" "=>select $select_img" "=>选择了 $select_img"
    echo ""
}

# choice_uboot
function choice_uboot() {
    # 如果设置了跳过选择uboot或没有boot设备,直接返回
    if [ -n "$skip_uboot" ]; then
        return
    fi

    if [ ! -b "/dev/$BOOT_DISK" ]; then
        show "$SL" "don't write uboot file mode" "没有找到引导设备,不进行引导uboot写入操作"
        BOOT_DISK=
        return
    fi

    echo "====================================================="
    show "$SL" "select uboot file:" "选择引导uboot文件"

    # 查找所有u-boot*.bin文件并按修改时间排序
    local uboot_files=($(ls -t u-boot*.bin 2>/dev/null))
    local count_uboot_file=${#uboot_files[@]}

    if [ "$count_uboot_file" = 0 ]; then
        show "$SL" "No uboot bin files found , Exit!" "没有找到引导uboot文件,退出!" "warn"
        write_err "choice_uboot" "NO_UBOOT"
    fi

    # 显示所有可用uboot文件
    for ((i = 0; i < ${#uboot_files[@]}; i++)); do
        local uboot_name=$(basename "${uboot_files[$i]}" .bin)
        echo "$((i + 1)) - $uboot_name"
    done

    # 自动选择逻辑
    if [ "$AUTO" == "1" -a "$count_uboot_file" == "1" ]; then
        select_uboot="${uboot_files[0]}"
        show "$SL" "=>auto select $select_uboot" "=>自动选择了 $select_uboot"
        echo ""
        return
    fi

    # 手动选择逻辑
    if [ "$SL" == "en" ]; then
        read -p "Please enter a number for the uboot file name[1-$count_uboot_file]: " udonum
    else
        read -p "请输入uboot文件的编号[1-$count_uboot_file]: " udonum
    fi

    # 验证输入
    if [[ "$udonum" =~ ^[0-9]+$ ]] && [ "$udonum" -ge 1 ] && [ "$udonum" -le "$count_uboot_file" ]; then
        select_uboot="${uboot_files[$((udonum - 1))]}"
    else
        show "$SL" "error select uboot file , Exit!" "错误的uboot选择文件,退出!"
        exit 0
    fi

    # 验证选择的文件
    if [ ! -f "$select_uboot" ]; then
        show "$SL" "Selected uboot file not found: $select_uboot" "未找到所选uboot文件: $select_uboot" "warn"
        write_err "choice_uboot" "INVALID_UBOOT"
    fi

    # 显示选择结果
    show "$SL" "=>select $select_uboot" "=>选择了 $select_uboot"
    echo ""
}

# led
LED_TRIGGER='/sys/class/leds/power_led/trigger'

# emmc 问题/烧录失败：0.05s 闪烁一次
# p0 0.2s 闪烁一次
# p1 0.5s 闪烁一次
# p2 1s 闪烁一次
# 正常完成 心跳（2次快速绿+一次红色）

# 设置LED的timer触发器
function set_led_timer() {
    local delay_on=$1
    local delay_off=$2

    [ -f "$LED_TRIGGER" ] || return 0
    echo 'timer' > "$LED_TRIGGER"
    echo "$delay_on" > /sys/class/leds/power_led/delay_on
    echo "$delay_off" > /sys/class/leds/power_led/delay_off
}

# 设置LED闪烁频率
function set_led_flash_rate() {
    local rate=$1
    
    # 清理状态文件
    [ -f "$LED_STAT" ] && rm -rf "$LED_STAT"
    sleep 1
    
    case "$rate" in
        "emmc_error")
            # emmc 问题/烧录失败 - 快速闪烁
            set_led_timer 50 50
            ;;
        "p0")
            # p0 - 较快闪烁
            set_led_timer 200 200
            ;;
        "p1")
            # p1 - 中速闪烁
            set_led_timer 500 500
            ;;
        "p2")
            # p2 - 慢速闪烁
            set_led_timer 1000 1000
            ;;
        "complete")
            # 正常完成 - 心跳模式
            [ -f "$LED_TRIGGER" ] && echo 'heartbeat' > "$LED_TRIGGER"
            ;;
    esac
}

# mid
function mid() {
    if [ "$SL" == 'en' ]; then
        s=$1
    else
        s=$2
    fi

    # 使用分隔线长度作为基准宽度
    local width=${#split_line}

    # 计算显示宽度
    local str="$s"

    # 移除 ANSI 转义序列后再计算长度
    local clean_str=$(echo "$str" | sed 's/\x1b\[[0-9;]*m//g')

    # 获取清理后字符串的字节长度
    local bytes=$(echo -n "$clean_str" | wc -c)
    # 获取清理后字符串的字符数
    local chars=$(echo -n "$clean_str" | wc -m)
    # 计算中文字符数（每个中文字符占3个字节）
    local chinese_count=$(((bytes - chars) / 2))
    # 计算总显示宽度：ASCII字符占1个位置，中文字符占2个位置
    local display_length=$((chars + chinese_count))

    # 计算填充
    local padding=$(((width - display_length) / 2))

    # 生成填充空格
    local left_padding=$(printf "%${padding}s" "")
    local right_padding=$(printf "%${padding}s" "")

    # 如果宽度差是奇数，右边多加一个空格
    if (((width - display_length) % 2 != 0)); then
        right_padding="$right_padding "
    fi

    # 打印结果
    echo "${left_padding}${s}${right_padding}"
}

# set_mirror
function set_ghcr() {
    # 如果未启用 SGHCR，直接返回
    [ -z "$SGHCR" ] && return 0

    # 定义镜像源数组
    declare -A mirrors=(
        [1]="ghcr.nju.edu.cn:南京大学"
        [2]="ghcr.dockerproxy.com:华中某云服务商"
        [3]="ghcr.linkos.org:某云原生服务商"
        [4]="ghcr.fastgh.com:某云加速"
        [5]="ghcr.io:原始源"
    )

    echo "====================================================="
    show "$SL" "Select ghcr.io mirror source: " "请选择ghcr.io的国内镜像源："

    # 显示可用的镜像源
    for i in "${!mirrors[@]}"; do
        local mirror_info=(${mirrors[$i]//:/ })
        show "$SL" \
            "$i. ${mirror_info[0]}" \
            "$i. ${mirror_info[1]}: ${mirror_info[0]}"
    done

    # 获取用户输入
    local max_choice=${#mirrors[@]}
    local choice
    if [ "$SL" == "en" ]; then
        read -p "Please enter a number for the ghcr.io mirror source [1-$max_choice]: " choice
    else
        read -p "请输入ghcr.io网站镜像源的编号[1-$max_choice]: " choice
    fi

    # 验证输入
    if [[ "$choice" =~ ^[1-$max_choice]$ ]]; then
        show "$SL" "Invalid selection, please try again" "无效的选择，请重试" "warn"
        exit 0
    fi

    # 设置选择的镜像源
    local mirror_info=(${mirrors[$choice]//:/ })
    select_ghcr=${mirror_info[0]}

    # 显示选择结果
    show "$SL" \
        "Selected ghcr.io mirror site: $select_ghcr" \
        "选择 ghcr.io 的国内镜像站: $select_ghcr"
    echo ""
}

function set_gh() {
    # 如果未启用 SGH，直接返回
    [ -z "$SGH" ] && return 0

    # 定义镜像源数组
    declare -A mirrors=(
        [1]="mirror.ghproxy.com:国外代理"
        [2]="gh-proxy.com:华中某云服务商"
        [3]="gh.fastgh.com:某云加速"
        [4]="github.com:原始源"
    )

    echo "====================================================="
    show "$SL" "Select github.com mirror source: " "请选择github.com的国内镜像源："

    # 显示可用的镜像源
    for i in "${!mirrors[@]}"; do
        local mirror_info=(${mirrors[$i]//:/ })
        show "$SL" \
            "$i. ${mirror_info[0]}" \
            "$i. ${mirror_info[1]}: ${mirror_info[0]}"
    done

    # 获取用户输入
    local max_choice=${#mirrors[@]}
    local choice
    if [ "$SL" == "en" ]; then
        read -p "Please enter a number for the github.com mirror source [1-$max_choice]: " choice
    else
        read -p "请输入github.com网站镜像源的编号[1-$max_choice]: " choice
    fi

    # 验证输入
    if [[ "$choice" =~ ^[1-$max_choice]$ ]]; then
        show "$SL" "Invalid selection, please try again" "无效的选择，请重试" "warn"
        exit 0
    fi

    # 设置选择的镜像源
    local mirror_info=(${mirrors[$choice]//:/ })
    select_gh=${mirror_info[0]}

    # 显示选择结果
    show "$SL" \
        "Selected github.com mirror site: $select_gh" \
        "选择 github.com 的国内镜像站: $select_gh"
    echo ""
}

# show
function show() {
    local sl=$1
    local en=$2
    local cn=$3
    local color=$4
    local s1=
    local s0=
    case "$color" in
    warn)
        s1="\033[41;37m" # 红底白字
        s0="\033[0m"
        ;;
    info)
        s1="\033[44;37m" # 蓝底白字
        s0="\033[0m"
        ;;
    success)
        s1="\033[42;37m" # 绿底白字
        s0="\033[0m"
        ;;
    *)
        s1=""
        s0=""
        ;;
    esac
    if [ -z "$cn" -o "$sl" == "en" ]; then
        echo -e "${s1}$en${s0}"
    else
        echo -e "${s1}$cn${s0}"
    fi
}

# skip_uboot
function skip_uboot_or_no() {
    # 如果已经设置了skip_uboot,直接返回
    [ -n "$skip_uboot" ] && return 0

    # 检查是否需要自动选择uboot
    if [ -n "$AUTO" ] && [ -f "$FIDFILE" ] && [ -n "$MANFID" ]; then
        # 忽略ufid
        if [ -z "${N_UBOOT}" ]; then
            # 首先尝试根据MANFID匹配
            select_uboot=$(grep "$MANFID" "$FIDFILE" | tail -1 | awk '{print $1}')

            # 如果找到匹配的uboot文件
            if [ -f "$select_uboot" ]; then
                skip_uboot=1
                show "$SL" "=>auto matched uboot by MANFID: $select_uboot" "=>根据厂商ID自动匹配到uboot: $select_uboot"
                return 0
            fi

            # 如果没找到,尝试使用通用uboot
            select_uboot=$(grep "*" "$FIDFILE" | tail -1 | awk '{print $1}')
            if [ -f "$select_uboot" ]; then
                skip_uboot=1
                show "$SL" "=>auto selected generic uboot: $select_uboot" "=>自动选择通用uboot: $select_uboot"
                return 0
            fi

            show "$SL" "No suitable uboot found in $FIDFILE" "在 $FIDFILE 中未找到合适的uboot"
        fi
    fi

    # 检查UMODE参数
    case "${UMODE,,}" in
    "no" | "u0" | "uboot0")
        skip_uboot=1
        show "$SL" "Skip uboot write by mode: $UMODE" "根据模式跳过uboot写入: $UMODE"
        ;;
    esac

    return 0
}

# warning
function wg_waring() {
    echo "${split_line}"
    name=$(basename -- $0 | sed 's#.sh##' | awk -F'_' '{print $2}')
    mid "WaxGroud HAOS ${name} serial Install Soft ${APP_VER}" "WaxGroud HAOS ${name} 系列安装工具 ${APP_VER}"
    mid $'\e[41;37m Warning \e[0m' $'\e[41;37m 警告 \e[0m'
    mid 'Brushing the machine carries risks and requires careful operation' '刷机有风险，操作需谨慎'
    mid 'Please make sure that important data has been backed up' '请确保已经备份了重要数据'
    echo "${split_line}"
    show "$SL" 'This HAOS has been tested on the following machines, Other models welcome testing feedback: ' '本HAOS已经测试过以下的机型,其他机型欢迎测试反馈：'
    echo -e "$allow_machines" | sed 's/^/• /'
    echo "${split_line}"
}

# write_boot_disk
function write_boot_disk() {
    # 如果没有uboot文件或设备不存在,直接返回
    if [ ! -f "$select_uboot" ] || [ ! -b "/dev/$BOOT_DISK" ]; then
        return
    fi

    echo "====================================================="

    # 如果UMODE为no则跳过uboot写入
    if [ "$UMODE" == "no" ]; then
        return
    fi

    # 解锁emmc引导分区
    show "$SL" 'unlock emmc now.' "解锁emmc的引导分区中."
    echo 0 >/sys/block/$BOOT_DISK/force_ro
    echo 0 >/sys/block/$BOOTB_DISK/force_ro
    show "$SL" 'unlock emmc ok!' "解锁emmc的引导分区完成."
    echo ""

    show "$SL" "Start write ${select_uboot}" "开始写入${select_uboot}"

    # 根据不同模式执行写入
    case "$UMODE" in
    "u3" | "uboot3")
        show "$SL" '=>write mode uboot3' "=>写模式 uboot3"
        write_uboot_mode3
        ;;
    "u2" | "uboot2")
        show "$SL" '=>write mode uboot2' "=>写模式 uboot2"
        write_uboot_mode2
        ;;
    *)
        show "$SL" '=>write mode uboot1' "=>写模式 uboot1"
        write_uboot_mode1
        ;;
    esac

    show "$SL" "Complete u-boot.bin" "写入uboot.bin完成"
    echo ""
}

# uboot模式3写入函数
function write_uboot_mode3() {
    dd if=$select_uboot of=/dev/$BOOT_DISK \
        conv=fsync,notrunc bs=512 skip=1 seek=1 || write_err 'write_uboot_mode3:boot'

    dd if=$select_uboot of=/dev/$BOOTB_DISK \
        conv=fsync,notrunc bs=512 skip=1 seek=1 || write_err 'write_uboot_mode3:bootb'
}

# uboot模式2写入函数
function write_uboot_mode2() {
    # 写入前440字节
    dd if=$select_uboot of=/dev/$BOOT_DISK \
        conv=fsync,notrunc bs=1 count=440 || write_err 'write_uboot_mode2:boot_header'

    dd if=$select_uboot of=/dev/$BOOTB_DISK \
        conv=fsync,notrunc bs=1 count=440 || write_err 'write_uboot_mode2:bootb_header'

    # 写入剩余部分
    dd if=$select_uboot of=/dev/$BOOT_DISK \
        conv=fsync,notrunc bs=512 skip=1 seek=1 || write_err 'write_uboot_mode2:boot_body'

    dd if=$select_uboot of=/dev/$BOOTB_DISK \
        conv=fsync,notrunc bs=512 skip=1 seek=1 || write_err 'write_uboot_mode2:bootb_body'
}

# uboot模式1写入函数
function write_uboot_mode1() {
    dd if=$select_uboot of=/dev/$BOOT_DISK \
        conv=fsync,notrunc || write_err 'write_uboot_mode1:boot'

    dd if=$select_uboot of=/dev/$BOOTB_DISK \
        conv=fsync,notrunc || write_err 'write_uboot_mode1:bootb'
}

# write_img_disk
function write_img_disk() {
    # 如果是仅写uboot模式或禁用镜像写入,则直接返回
    if [ -n "$O_UBOOT" -o -n "$DISIMAGE" ]; then
        return
    fi

    # 如果IMODE为no则跳过镜像写入
    if [ "$IMODE" == "no" ]; then
        return
    fi

    echo "====================================================="
    show "$SL" "Start write $select_img to emmc" "开始写入镜像 $select_img 到 emmc"

    case "$IMODE" in
    "" | "l" | "linux")
        write_wghaos_image
        ;;
    "a1" | "android1")
        write_android_mode1
        ;;
    "a2" | "android2")
        write_android_mode2
        ;;
    *)
        show "$SL" "Invalid image mode: $IMODE" "无效的镜像模式: $IMODE" "warn"
        write_err 'write_img_disk' 'INVALID_MODE'
        ;;
    esac

    show "$SL" "Complete write $select_img to emmc" "完成写入镜像 $select_img 到 emmc"
}

# 写入冬瓜HAOS标准镜像
function write_wghaos_image() {
    show "$SL" "=>write mode wghaos image" "=>写模式 冬瓜haos的标准镜像"
    xz -d - <$select_img | dd of=/dev/$IMAGE_DISK \
        conv=fsync,notrunc \
        bs=1M \
        status=progress || write_err 'write_wghaos_image'
}

# 写入类安卓模式1镜像
function write_android_mode1() {
    show "$SL" '=>write mode like android image 1' "=>写模式 类安卓模式1"

    # 备份原有数据
    dd if=/dev/$IMAGE_DISK of=/tmp/test.img \
        conv=fsync,notrunc \
        bs=1M skip=624 count=16 \
        status=progress || write_err 'write_android_mode1:backup'

    # 写入新镜像
    xz -d - <$select_img | dd of=/dev/$IMAGE_DISK \
        conv=fsync,notrunc \
        bs=1M \
        status=progress || write_err 'write_android_mode1:write_image'

    # 恢复备份数据
    dd if=/tmp/test.img of=/dev/$IMAGE_DISK \
        conv=fsync,notrunc \
        bs=1M seek=624 count=16 \
        status=progress || write_err 'write_android_mode1:restore'

    # 如果需要则重写uboot
    rewrite_uboot_if_needed
}

# 写入类安卓模式2镜像
function write_android_mode2() {
    show "$SL" '=>write mode like android image 2' "=>写模式 类安卓模式2"

    # 备份原有数据
    dd if=/dev/$IMAGE_DISK of=/tmp/test.img \
        conv=fsync,notrunc \
        bs=1M skip=4 count=691 \
        status=progress || write_err 'write_android_mode2:backup'

    # 写入新镜像
    xz -d - <$select_img | dd of=/dev/$IMAGE_DISK \
        conv=fsync,notrunc \
        bs=1M \
        status=progress || write_err 'write_android_mode2:write_image'

    # 恢复备份数据
    dd if=/tmp/test.img of=/dev/$IMAGE_DISK \
        conv=fsync,notrunc \
        bs=1M seek=4 \
        status=progress || write_err 'write_android_mode2:restore'

    # 如果需要则重写uboot
    rewrite_uboot_if_needed
}

# 如果存在uboot且模式不为no,则重写uboot
function rewrite_uboot_if_needed() {
    if [ -f "$select_uboot" -a "$UMODE" != "no" ]; then
        show "$SL" '=>rewrite uboot' "=>重写uboot"

        # 写入uboot前440字节
        dd if=$select_uboot of=/dev/$IMAGE_DISK \
            conv=fsync,notrunc \
            bs=1 count=440 || write_err 'rewrite_uboot:write_header'

        # 写入uboot剩余部分
        dd if=$select_uboot of=/dev/$IMAGE_DISK \
            conv=fsync,notrunc \
            bs=512 skip=1 seek=1 || write_err 'rewrite_uboot:write_body'
    fi
}



# 模式特定函数

# check_boot
function check_boot() {
    # 1. 检查并卸载已挂载的boot分区
    local CHK_BOOT_MOUNT
    CHK_BOOT_MOUNT=$(lsblk -l | grep "/root/boot" | awk '{print $1}')
    if [ -n "$CHK_BOOT_MOUNT" ]; then
        show "$SL" "卸载 $CHK_BOOT_MOUNT => boot" "卸载 $CHK_BOOT_MOUNT => boot"
        umount /dev/$CHK_BOOT_MOUNT
    fi

    # 2. 初始化磁盘变量
    BOOT_DISK=
    BOOTB_DISK=
    IMAGE_DISK=
    local BLOCK_DISK
    BLOCK_DISK=$(lsblk -l | grep "/boot" | awk '{print $1}' | awk -Fp '{print $1}')

	# 如果获取不到，则查找 “/”目录挂载
	if [ -z "$BLOCK_DISK" ]; then
		BLOCK_DISK=$(lsblk -o NAME,MOUNTPOINTS -J | jq -r '.blockdevices[] | select(type == "object") | select(.mountpoints[]? == "/" or (.children[]? | select(type == "object") | .mountpoints[]?) == "/") | (.name) | tostring')
	fi

    # 3. 检测设备
    if [ -b "/dev/$BLOCK_DISK" ]; then
        BOOT_DISK=$(lsblk -l | grep -v p | grep -v $BLOCK_DISK | grep boot0 | awk '{print $1}')
        BOOTB_DISK=$(lsblk -l | grep -v p | grep -v $BLOCK_DISK | grep boot1 | awk '{print $1}')
        IMAGE_DISK=$(lsblk -l | grep -v p | grep -v $BLOCK_DISK | grep mmcblk | grep -v boot | awk '{print $1}')
    fi

    # 4. 验证设备可用性
    if [ ! -b "/dev/$IMAGE_DISK" ]; then
        show "$SL" "No USB boot or no writable EMMC device found" "没有从usb引导,或没有找到可写的emmc设备"
        exit 0
    fi

    # 5. 获取EMMC信息
    _get_emmc_info

    # 6. 显示设备信息
    _display_device_info

    # 7. 检查EMMC寿命
    _check_emmc_life

    # 8. 检查系统兼容性
    _check_system_compatibility
}

# 获取EMMC信息
function _get_emmc_info() {
    # 基本设备信息
    MANFID=$(cat /sys/class/block/$IMAGE_DISK/device/manfid)
    OEMID=$(cat /sys/class/block/$IMAGE_DISK/device/oemid)
    OEMNAME=$(cat /sys/class/block/$IMAGE_DISK/device/name)
    OEMDATE=$(cat /sys/class/block/$IMAGE_DISK/device/date)
    OEMSER=$(cat /sys/class/block/$IMAGE_DISK/device/serial)

    # EMMC寿命信息
    OEM_ID=$(ls /sys/class/block/$IMAGE_DISK/device/driver/ | grep mmc | tail -1)
    OEM_IDD=$(echo $OEM_ID | awk -F: '{print $1}')
    OEM_MMC=$(cat /sys/kernel/debug/$OEM_IDD/$OEM_ID/state)
    OEM_LIFE_OLD="9"
    [ -n "$OEM_MMC" ] && OEM_LIFE_OLD=$(printf "%d\n" $OEM_MMC)

    # 获取A/B类型寿命
    OEM_LIFE_A="10"
    OEM_LIFE_B="10"
    read OEM_MMC_A OEM_MMC_B <<<$(cat /sys/block/$IMAGE_DISK/device/life_time | awk '{print $1,$2}')

    if [ -n "$OEM_MMC_A" ]; then
        OEM_LIFE_A=$(printf "%d\n" $OEM_MMC_A)
        [ $OEM_LIFE_A -lt 1 ] && OEM_LIFE_A=10
    fi

    if [ -n "$OEM_MMC_B" ]; then
        OEM_LIFE_B=$(printf "%d\n" $OEM_MMC_B)
        [ $OEM_LIFE_B -lt 1 ] && OEM_LIFE_B=10
    fi

    # 计算最终寿命值
    OEM_LIFE=$(echo "$OEM_LIFE_A $OEM_LIFE_B" | awk '{print ($1<$2) ? $1 :$2}')
    OEM_LIFE=$(echo "$OEM_LIFE_OLD $OEM_LIFE" | awk '{print ($1<$2) ? $1 :$2}')

    # 设置寿命标签
    case "$OEM_LIFE" in
    0) OEM_LIFE_TAG="--" ;;
    1) OEM_LIFE_TAG="0 - 10%" ;;
    2) OEM_LIFE_TAG="10 - 20%" ;;
    3) OEM_LIFE_TAG="20 - 30%" ;;
    4) OEM_LIFE_TAG="30 - 40%" ;;
    5) OEM_LIFE_TAG="40 - 50%" ;;
    6) OEM_LIFE_TAG="50 - 60%" ;;
    7) OEM_LIFE_TAG="60 - 70%" ;;
    8) OEM_LIFE_TAG="70 - 80%" ;;
    9) OEM_LIFE_TAG="80 - 90%" ;;
    10) OEM_LIFE_TAG="90 - 100%" ;;
    *) OEM_LIFE_TAG="100%" ;;
    esac
}

# 显示设备信息
function _display_device_info() {
    if [ -n "$SHOW" ]; then
        show "$SL" "BOOT DISK   : $BOOT_DISK" "引导设备 : $BOOT_DISK"
        show "$SL" "SOURCE DISK : $BLOCK_DISK" "来源设备 : $BLOCK_DISK"
        show "$SL" "TARGET DISK : $IMAGE_DISK" "目标设备 : $IMAGE_DISK"
        show "$SL" "FACTORY ID  : $MANFID" "厂商编号 : $MANFID"
        show "$SL" "OEM ID      : $OEMID" "OEM 编号 : $OEMID"
        show "$SL" "OEM NAME    : $OEMNAME" "OEM 名称 : $OEMNAME"
        show "$SL" "OEM DATE    : $OEMDATE" "OEM 日期 : $OEMDATE"
        show "$SL" "OEM SERIAL  : $OEMSER" "OEM 序号 : $OEMSER"
        show "$SL" "EMMC LIFE   : $OEM_LIFE_TAG" "已用寿命 : $OEM_LIFE_TAG"
        echo ""
    else
        show "$SL" "FACTORY ID  : $MANFID" "厂商编号 : $MANFID"
        show "$SL" "OEM ID      : $OEMID" "OEM 编号 : $OEMID"
        show "$SL" "OEM NAME    : $OEMNAME" "OEM 名称 : $OEMNAME"
        show "$SL" "OEM DATE    : $OEMDATE" "OEM 日期 : $OEMDATE"
        show "$SL" "OEM SERIAL  : $OEMSER" "OEM 序号 : $OEMSER"
        show "$SL" "EMMC LIFE   : $OEM_LIFE_TAG" "已用寿命 : $OEM_LIFE_TAG"
        echo ""
    fi
}

# 检查EMMC寿命
function _check_emmc_life() {
    # 交互模式，检查EMMC寿命
    if [[ "$OEM_LIFE" -gt "$EMMC_LIFE_LIMIT" ]]; then
        echo "========================================================================"
        show "$SL" "EMMC lifespan exceeded expectations, stop!" "emmc寿命超出预期,中止!" "warn"
        echo "========================================================================"
        write_err "check_emmc_life:${OEM_LIFE_TAG}" "${OEM_LIFE_TAG}"
        exit 0
    elif [[ "$OEM_LIFE" -gt 1 ]]; then
        echo "========================================================================"
        show "$SL" "EMMC lifespan exceeded expectations(10%)!" "emmc寿命超出预期(10%)!" "warn"
        echo "========================================================================"
    fi
}

# 检查系统兼容性
function _check_system_compatibility() {
    # 读取 armbian-release 文件中的 LINUXFAMILY
    local armbian_release='/etc/armbian-release'
    if [ -f "$armbian_release" ]; then
        LINUXFAMILY=$(grep "LINUXFAMILY=" "$armbian_release" | cut -d'=' -f2 | tr -d '"')

        if [[ "$LINUXFAMILY" =~ "rockchip"* ]] || [[ "$LINUXFAMILY" =~ "sunxi"* ]]; then
            show "$SL" "this $LINUXFAMILY system. not write uboot." "${LINUXFAMILY}系统,不写uboot."
            echo ""
            skip_uboot=1
        fi
    fi
}
# ---- 检查EMMC寿命 结束 ----

# help
function countdown() {
    local secs=$1
    while [ $secs -gt 0 ]; do
        sleep 1
        ((secs--))
        if [ -n "$user_choice" ]; then
            break
        fi
    done

    echo
    if [ -z "$user_choice" ]; then
        show "$SL" 'use default language' "使用默认语言..."
    else
        if [ "$user_choice" == '1' ]; then
            SL=cn
        elif [ "$user_choice" == '2' ]; then
            SL=en
        else
            SL=cn
        fi
    fi
}

function choice_lang() {
    echo "Please select language number: (1: 中文/2: English) 请10秒内输入对应语言编号(1：中文/2： 英文):"
    read -t $countdown_seconds user_choice || user_choice=""
    countdown $countdown_seconds
}

function print_help() {
    # 参数-Y/--yes表示盲刷非交互模式，没有：选择语言、确认执行、检查EMMC
    echo -e "$(basename "$0") $APP_VER usage:"
    echo -e "    Paramaters:"
    echo -e "\t-A, --auto-scan            : generation auto scan file"
    echo -e "\t-L, --lang <lang-id>       : set ui language: en,cn"
    echo -e "\t-C, --cn                   : set ui cn language"
    echo -e "\t-U, --only-uboot           : only uboot write mode"
    echo -e "\t-N, --ignore-ufid          : ignore ufid file"
    echo -e "\t-S, --show                 : show more info"
    echo -e "\t-Y, --yes                  : skip confirm"
    echo -e "\t-E, --emmc-life <min>      : emmc life write restrictions, value: 0-10, default:10"
    echo -e "\t-F, --freq-div <num>       : emmc frequency divider when lowering speed, value: 2-4, default:2"
    echo -e "\t-h, --help                 : this help"
    exit 0
}

function init_var() {
    # shellcheck disable=SC2006
    O=$(getopt -l help -l auto-scan -l lang -l cn -l only-uboot -l ignore-ufid -l show -l yes -l emmc-life -l freq-div -l default-dtb -- hL:ACUNSYE:F:D: "$@") || exit 1
    eval set -- "$O"

    while true; do
        case "$1" in
        -A | --auto-scan)
            SCAN=1
            shift
            ;;
        -L | --lang)
            SL=$2
            shift 2
            ;;
        -C | --cn)
            SL=cn
            shift
            ;;
        -U | --only-uboot)
            O_UBOOT=1
            shift
            ;;
        -N | --ignore-ufi)
            N_UBOOT=1
            shift
            ;;
        -S | --show)
            SHOW=1
            shift
            ;;
        -Y | --yes)
            YES=1
            shift
            ;;
        -E | --emmc-life)
            EMMC_LIFE_LIMIT=$2
            shift 2
            ;;
        -F | --freq-div)
            EMMC_LOWER_DIVIDER=$2
            shift 2
            ;;
        -D | --default-dtb)
            DEFAULT_DTB=$2
            shift 2
            ;;
        -h | --help)
            shift
            print_help
            break
            ;;
        --)
            shift
            break
            ;;
        *) break ;;
        esac
    done

    if [[ -z "$SL" && -z "$YES" ]]; then
        choice_lang
    fi
}

function confirm() {
    if [ -z "$YES" ]; then
        show "$SL" "Are you sure to run?(y/n)" "你确定要运行吗？(确定y/取消n)"
        read user_input

        if [[ "$user_input" != "yes" && "$user_input" != "y" ]]; then
            show "$SL" "Command execution cancelled by user." "命令执行被用户取消。"
            exit 0
        fi
    fi
}

# lower
#################################################
# DTB降速脚本
# 用途：通过修改设备树文件来降低MMC频率
# 参数：
#   $1 - 降速倍数（可选，默认为2）
#################################################

# 全局变量定义
readonly LOWER_DTB_TEMP_WORK_DIR="/tmp/lower-dtb"
readonly LOWER_DTB_DTS_TEMP_FILE="/tmp/use-lower.dts"
readonly LOWER_DTB_BOOT_CONFIG_FILES=(
    "/boot/uEnv.txt"
    "/boot/armbianEnv.txt"
    "/boot/extlinux.conf"
)

# 清理临时文件
lower_dtb_cleanup() {
    [ -f "$LOWER_DTB_DTS_TEMP_FILE" ] && rm "$LOWER_DTB_DTS_TEMP_FILE"
    [ -d "$LOWER_DTB_TEMP_WORK_DIR" ] && rm -r "$LOWER_DTB_TEMP_WORK_DIR"
}

trap lower_dtb_cleanup EXIT

# 检查文件名是否包含降速标记
lower_dtb_check_file_name_exist_lower() {
    local name=$1
    local parts=()
    IFS='-' read -ra parts <<<"$name"

    # 遍历所有部分，检查是否存在"lower"标记
    for part in "${parts[@]}"; do
        [[ $part == "lower" ]] && return 0
    done
    return 1
}

# 创建降速后的文件名
lower_dtb_create_lower_file_name() {
    local name=$1
    local hex_num=$2

    # 如果文件名已经包含lower标记，则只更新最后的频率值
    if lower_dtb_check_file_name_exist_lower "$name"; then
        echo "${name%%-*}-lower-${hex_num}"
    else
        echo "${name}-lower-${hex_num}"
    fi
}

# 修改DTB频率
lower_dtb_modify_frequency() {
    local divide_by=$1
    local input_file=$2
    local output_file=$3
    local hex_num=""
    local in_mmc_section=false
    local temp_file=$(mktemp)

    if [ ! -f "$input_file" ]; then
        show "$SL" "Input file not found: $input_file" "输入文件不存在: $input_file" "warn"
        return 1
    fi

    while IFS= read -r line; do
        local indent=$(echo "$line" | sed 's/[^ ].*//')
        local trimmed_line=$(echo "$line" | sed 's/[[:space:]]//g; s/\/\/.*//')

        if [[ $trimmed_line =~ ^[Mm][Mm][Cc][0-9]*@[0-9a-fA-F]+[[:space:]]*\{ ]]; then
            in_mmc_section=true
        elif [[ $trimmed_line =~ "^};" ]]; then
            in_mmc_section=false
        fi

        if $in_mmc_section && [[ $trimmed_line =~ max-frequency ]]; then
            local current_freq=$(echo "$line" | awk -F '[<>]' '{print $2}')
            local dec_freq=$(printf "%d" $current_freq)
            local new_freq=$(($dec_freq / $divide_by))
            hex_num=$(printf "0x%x" "$new_freq")
            echo "${indent}max-frequency = <$hex_num>;" >>"$temp_file"
        else
            echo "$line" >>"$temp_file"
        fi
    done <"$input_file"

    if [ -z "$hex_num" ]; then
        show "$SL" "Max frequency configuration not found" "未找到max-frequency配置" "warn"
        rm -f "$temp_file"
        return 1
    fi

    mv "$temp_file" "$output_file"
    echo "$hex_num"
    return 0
}

# 获取当前使用的DTB配置文件
lower_dtb_get_config() {
    local config_file=""
    local dtb_path=""

    for file in "${LOWER_DTB_BOOT_CONFIG_FILES[@]}"; do
        if [ -f "$file" ]; then
            config_file=$file
            if [[ $file == *"uEnv.txt" ]]; then
                dtb_path=$(grep -E "FDT=" "$file" | cut -d'=' -f2)
            elif [[ $file == *"armbianEnv.txt" ]]; then
                local dtb_file=$(grep -E "fdtfile=" "$file" | cut -d'=' -f2)
                dtb_path="/dtb/$dtb_file"
            fi
            break
        fi
    done

    [ -z "$dtb_path" ] && return 1
    echo "$config_file:$dtb_path"
}

lower_dtb_main() {
    local lower_num=${1:-2}

    if ! [[ "$lower_num" =~ ^[0-9]+$ ]]; then
        show "$SL" "Divider must be a positive integer" "降速倍数必须是正整数"
        exit 1
    fi

    if [ "$lower_num" -lt 1 ]; then
        show "$SL" "Divider must be greater than 0" "降速倍数必须大于0"
        exit 1
    fi

    local config_info=$(lower_dtb_get_config)
    [ $? -ne 0 ] && show "$SL" "Failed to get DTB configuration" "无法获取DTB配置" "warn" && exit 1

    local config_file=$(echo "$config_info" | cut -d':' -f1)
    local dtb_path=$(echo "$config_info" | cut -d':' -f2)

    local dtb_file="/boot${dtb_path}"
    local file_name=$(basename "$dtb_file")
    local file_dir=$(dirname "$dtb_file")
    local base_name="${file_name%.*}"
    local extension="${file_name##*.}"

    mkdir -p "$LOWER_DTB_TEMP_WORK_DIR" || {
        show "$SL" "Failed to create work directory" "无法创建工作目录" "warn"
        exit 1
    }

    local work_dtb="$LOWER_DTB_TEMP_WORK_DIR/$file_name"
    local work_dts="$LOWER_DTB_TEMP_WORK_DIR/${base_name}.dts"

    cp "$dtb_file" "$work_dtb" || {
        show "$SL" "Failed to copy DTB file" "复制DTB文件失败" "warn"
        exit 1
    }

    if ! dtc -I dtb -O dts -o "$work_dts" "$work_dtb" 2>/dev/null; then
        show "$SL" "Failed to decompile DTB" "DTB反编译失败" "warn"
        exit 1
    fi

    local new_hex_freq=$(lower_dtb_modify_frequency "$lower_num" "$work_dts" "$LOWER_DTB_DTS_TEMP_FILE")
    [ $? -ne 0 ] && exit 1

    local new_name
    if lower_dtb_check_file_name_exist_lower "$base_name"; then
        # 如果已经包含lower标记，提取基础名称（移除所有lower和频率相关部分）
        new_name=$(echo "$base_name" | sed 's/-lower-[0-9a-fA-Fx]*//g')
        new_name="${new_name}-lower-${new_hex_freq}"
    else
        new_name="${base_name}-lower-${new_hex_freq}"
    fi
    local new_dtb="$file_dir/${new_name}.${extension}"

    if ! dtc -I dts -O dtb -o "$new_dtb" "$LOWER_DTB_DTS_TEMP_FILE" 2>/dev/null; then
        show "$SL" "Failed to generate new DTB file" "生成新的DTB文件失败" "warn"
        exit 1
    fi

    if ! sed -i "s|$file_name|${new_name}.${extension}|g" "$config_file"; then
        show "$SL" "Failed to update boot configuration" "更新启动配置失败" "warn"
        exit 1
    fi

    rm -rf "$LOWER_DTB_TEMP_WORK_DIR" "$LOWER_DTB_DTS_TEMP_FILE"
    show "$SL" "Frequency lowering completed: new frequency $new_hex_freq" "降速完成：新频率 $new_hex_freq"
}

# openvfd
function on_default_openvfd() {
    if [ -f "/etc/conf.d/YAopenvfD.conf" ]; then
        return
    fi
    vfd='/usr/sbin/armbian-openvfd'
    if [ -f "$vfd" -a -x "$vfd" -a "$VFD_NUM" ]; then
        armbian-openvfd "$VFD_NUM"
    fi
}

function off_default_openvfd() {
    if [ -f "/etc/conf.d/YAopenvfD.conf" ]; then
        sync
        systemctl stop YAopenvfD.service
        return 
    fi
    vfd='/usr/sbin/armbian-openvfd'
    if [ -f "$vfd" -a -x "$vfd" -a "$VFD_NUM" -a -n "$END_POWEROFF" ]; then
        armbian-openvfd 0
    fi
}

function on_openvfd() {
    if [ -f "/etc/conf.d/YAopenvfD.conf" ]; then
        sync
        systemctl restart YAopenvfD.service
        return
    fi
    vfd='/usr/sbin/armbian-openvfd'
    if [ -f "$vfd" -a -x "$vfd" -a "$VFD_NUM" ]; then
        armbian-openvfd "$VFD_NUM"
    fi
}

# over
function over() {
    [ -f "$LED_STAT" ] && {
        rm -rf "$LED_STAT"
    }

    # 计算执行时间
    END_TIME=$(date +%s)
    EXECUTION_TIME=$((END_TIME - START_TIME))

    # 转换为分钟和秒
    MINUTES=$((EXECUTION_TIME / 60))
    SECONDS=$((EXECUTION_TIME % 60))

    echo -e "\n$split_line\n"
    show "$SL" '🎉  WaxGroud HAOS Install complete!' '🎉  恭喜，完成冬瓜haos安装'
    show "$SL" "⏱️  Total execution time: ${MINUTES}m ${SECONDS}s" "⏱️  总执行时间：${MINUTES}分${SECONDS}秒"
    echo -e "\n$split_line\n"
}

function shutdown_it() {
    [ -n "$END_POWEROFF" ] && {
        show "$SL" "Wait $END_POWEROFF seconds before shutting down the system Restart, please remove the USB drive or TF card" "等待 $END_POWEROFF 秒后关闭系统. 重启请移除U盘或TF卡."
        sleep "$END_POWEROFF"
        sync
        shutdown now
    }
}

# select_model
# ---- 选择dtb 开始 ----
function select_model() {
    # 1. 预检查阶段
    if [[ "$LINUXFAMILY" =~ "rockchip"* ]] || [[ "$LINUXFAMILY" =~ "sunxi"* ]]; then
        show "$SL" "${LINUXFAMILY} system detected, skipping model selection" "${LINUXFAMILY}系统,跳过型号选择"
        return 0
    fi

    # 2. 设备检查阶段
    if ! _check_device_and_mount; then
        return 1
    fi

    # 3. 从系统配置获取并设置DTB
    _copy_system_dtb

    # 4. 型号选择阶段
    _select_device_model

    # 5. 清理阶段
    _cleanup_mount
}

# 检查设备并挂载
function _check_device_and_mount() {
    # 检查设备是否存在且可访问
    if [[ ! -b /dev/"$IMAGE_DISK" ]]; then
        show "$SL" "Device /dev/$IMAGE_DISK not found" "未找到设备 /dev/$IMAGE_DISK" "warn"
        return 1
    fi

    # 检查分区数量
    local partition_count
    partition_count=$(lsblk | grep "${IMAGE_DISK}"p | wc -l)
    if [ "$partition_count" -ne 9 ]; then
        show "$SL" "Invalid partition count: $partition_count (expected 9)" "分区数量不正确: $partition_count (应为9)" "warn"
        return 1
    fi

    # 创建挂载点
    mkdir -p boot

    # 尝试挂载
    if ! mount /dev/"${IMAGE_DISK}"p1 boot; then
        show "$SL" "Failed to mount /dev/${IMAGE_DISK}p1" "挂载 /dev/${IMAGE_DISK}p1 失败" "warn"
        rm -rf boot
        return 1
    fi

    # 验证必要文件
    if [ ! -d "boot/dtbs/" ] || [ ! -f "boot/uList.txt" ] || [ ! -f "boot/nBoot.txt" ]; then
        show "$SL" "Required files not found in boot partition" "启动分区中缺少必要文件" "warn"
        umount /dev/${IMAGE_DISK}p1
        rm -rf boot
        return 1
    fi

    return 0
}

# 清理挂载
function _cleanup_mount() {
    if mountpoint -q boot; then
        umount /dev/${IMAGE_DISK}p1
    fi
    rm -rf boot
}

# 从系统配置复制DTB文件
function _copy_system_dtb() {
    # 获取系统当前DTB配置
    local config_info
    config_info=$(lower_dtb_get_config)
    if [ $? -ne 0 ]; then
        show "$SL" "Failed to get DTB configuration" "无法获取DTB配置" "warn"
        return 1
    fi

    # 解析配置信息
    local config_file=$(echo "$config_info" | cut -d':' -f1)
    local dtb_path=$(echo "$config_info" | cut -d':' -f2)

    # 确保dtb_path是完整路径
    local system_dtb_file
    if [[ "$dtb_path" == /dtb/* ]]; then
        system_dtb_file="/boot${dtb_path}"
    else
        system_dtb_file="/boot/dtb/${dtb_path}"
    fi

    # 验证系统DTB文件是否存在
    if [ ! -f "$system_dtb_file" ]; then
        show "$SL" "System DTB file not found: $system_dtb_file" "系统DTB文件不存在：$system_dtb_file" "warn"
        return 1
    fi

    # 获取文件名
    local dtb_filename=$(basename "$system_dtb_file")

    # 检查是否存在同名文件
    if [ -f "boot/dtbs/$dtb_filename" ]; then
        return 0
    fi

    # 复制DTB文件
    if ! cp -rf "$system_dtb_file" "boot/dtbs/$dtb_filename"; then
        show "$SL" "Failed to copy DTB file" "复制DTB文件失败" "warn"
        return 1
    fi
}

# 选择设备型号
function _select_device_model() {
    # 统计dtb文件数量
    local count_dtb_files
    count_dtb_files=$(ls -1 boot/dtbs/*.dtb 2>/dev/null | wc -l)

    if [ "$count_dtb_files" -eq 0 ]; then
        show "$SL" "No supported device models found" "未找到支持的设备型号" "warn"
        return 1
    fi

    echo "====================================================="
    show "$SL" "Please read carefully, confirm your machine model:" "请认真看清楚，确认你的机器的型号："

    # 构建设备列表
    declare -A dtbarr
    local countd=0

    while IFS= read -r entry; do
        dtb_file_name=$(basename "$entry")
        ((countd++))
        dtbarr[$countd]=$dtb_file_name

        # 检查是否为默认DTB
        if [ -n "$DEFAULT_DTB" ] && [ "${DEFAULT_DTB}" == "${dtb_file_name}" ]; then
            select_dtb="$DEFAULT_DTB"
        fi

        # 获取并显示设备名称
        _display_device_name "$countd" "$dtb_file_name"

    done < <(ls -1 boot/dtbs/*.dtb)

    # 选择设备
    _process_device_selection "$countd" "dtbarr"
}

# 显示设备名称
function _display_device_name() {
    local index=$1
    local dtb_file=$2

    local dtb_name
    dtb_name=$(basename "$dtb_file" .dtb | awk -F- '{for(i=3;i<=NF;i=i+1)printf " "$i;print ""}' | sed 's/ /-/g' | sed 's/^-//')

    # 检查是否有自定义显示名称
    local display_name="$dtb_name"
    # 检查 dtbs 数组是否已声明且包含对应键值
    if declare -p dtbs >/dev/null 2>&1 && [[ "${dtbs[$dtb_name]+_}" ]]; then
        display_name="${dtbs[$dtb_name]}"
    fi

    echo "$index - $display_name"
}

# 处理设备选择
function _process_device_selection() {
    local count=$1
    local -n arr=$2

    # 手动选择
    local selection
    if [ "$SL" == "en" ]; then
        read -p "Please enter a number for device model [1-$count]: " selection
    else
        read -p "请输入设备型号的编号[1-$count]: " selection
    fi

    # 验证选择
    if ! [[ "$selection" =~ ^[0-9]+$ ]] || [ "$selection" -lt 1 ] || [ "$selection" -gt "$count" ]; then
        show "$SL" "Invalid selection" "无效的选择" "warn"
        return 1
    fi

    select_dtb=${arr[$selection]}
    _write_device_config
}

# 写入设备配置
function _write_device_config() {
    if [ ! -f "boot/dtbs/$select_dtb" ]; then
        show "$SL" "Selected DTB file not found" "所选DTB文件未找到" "warn"
        return 1
    fi

    select_dev=$(basename "$select_dtb" .dtb | awk -F- '{for(i=3;i<=NF;i=i+1)printf " "$i;print ""}' | sed 's/ /-/g' | sed 's/^-//')
    show "$SL" "=>selected device model: $select_dev" "=>选择了设备型号: $select_dev"

    # 写入配置文件
    {
        echo "FDT=dtbs/$select_dtb" >boot/uEnv.txt
        echo "FDT_DEFAULT=dtbs/$select_dtb" >>boot/uEnv.txt
        sync
    } || {
        show "$SL" "Failed to write device configuration" "写入设备配置失败" "warn"
        return 1
    }
}

# write_err
function write_err() {
    # 设置LED为快速闪烁，表示EMMC错误
    set_led_flash_rate "emmc_error"
    
    show "$SL" "Writing to EMMC failed: $1" "写入EMMC失败: $1"

    if [[ $1 != write_* ]]; then
        exit 1
    fi

    # 只在配置了 low_freq = true 时询问是否降频
    if [[ "${LOW_FREQ}" == "true" ]]; then
        show "$SL" "Would you like to try lowering EMMC frequency?" "是否尝试降低EMMC频率来解决问题？"
        read -p "[y/N]: " response
        if [[ "$response" =~ ^[Yy]$ ]]; then
            # 使用配置文件中的默认值
            local divider=${EMMC_LOWER_DIVIDER:-2}

            show "$SL" "Lowering EMMC frequency, please wait..." "正在降低EMMC频率, 请稍后..."

            # 直接调用降频函数
            if lower_dtb_main "$divider"; then
                show "$SL" "EMMC frequency lowered successfully. Please reboot and try again." \
                    "EMMC频率已降低，请重启后重试。" "success"
            else
                show "$SL" "Failed to lower EMMC frequency" "降低EMMC频率失败" "warn"
            fi
        else
            show "$SL" "Exiting the attempt" "退出尝试" "warn"
        fi
    fi

    exit 0
}

# write_patch
function write_patch() {
    if [ -n "$select_ghcr" -a -n "$select_gh" -a -b /dev/$IMAGE_DISK ]; then
        if [ $(lsblk | grep ${IMAGE_DISK}p | wc -l) -eq 9 ]; then
            echo "====================================================="
            show "$SL" "write $select_ghcr and $select_gh to boot" "写 $select_ghcr 与 $select_gh 到 boot分区"
            mkdir -p boot
            mount /dev/${IMAGE_DISK}p1 boot
            echo "$select_ghcr" >boot/ghcrproxy
            echo "$select_gh" >boot/ghproxy
            echo "change" >boot/initmode
            sync
            umount /dev/${IMAGE_DISK}p1
            rm -rf boot
        else
            show "$SL" "error $IMAGE_DISK, not wghaos system" "错误的 $IMAGE_DISK,不是冬瓜haos的系统"
        fi
    fi

    if [ "$SCAN" == 1 ]; then
        # 自动扫描镜像站，检查速度标识
        PARTITION_COUNT=$(lsblk | grep -c "${IMAGE_DISK}p")
        if [ "$PARTITION_COUNT" -gt 3 ]; then
            mkdir -p boot
            MOUNT_POINT="/dev/${IMAGE_DISK}p1"
            if [ -b "$MOUNT_POINT" ]; then
                mount "$MOUNT_POINT" boot
                touch boot/uAutoScanMirrors
                sync
                umount "$MOUNT_POINT"
                rm -rf boot
            else
                echo "Error: $MOUNT_POINT is not a block device."
            fi
        else
            echo "No 3 partitions found starting with ${IMAGE_DISK}."
        fi
    fi
}



# 主程序
function main() {
    START_TIME=$(date +%s)
    init_var "$@"
    on_default_openvfd
    wg_waring
    confirm
    check_boot
    set_ghcr
    set_gh
    skip_uboot_or_no
    choice_uboot
    choice_img
    loop_led_write &
    write_boot_disk
    write_img_disk
    sync
    write_patch
    select_model
    sync
    over
    shutdown_it
    off_default_openvfd
}

# 执行主函数
main "$@"
