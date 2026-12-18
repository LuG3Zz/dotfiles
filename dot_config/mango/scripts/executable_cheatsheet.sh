#!/bin/bash

# 配置文件和输出临时文件
CONFIG_DIR="$HOME/.config/mango"
MAIN_CONFIG="$CONFIG_DIR/bind.conf"
TEMP_FILE="/tmp/mangowc_cheatsheet.txt"
declare -A VARS

# 颜色定义（可选，用于终端显示）
HEADER_COLOR="\033[1;34m"
RESET_COLOR="\033[0m"

# 清空临时文件
>"$TEMP_FILE"

# 递归解析 source 文件并提取绑定
function parse_file() {
  local file="$1"
  if [[ ! -f "$file" ]]; then
    return
  fi

  # 读取文件，去除注释和空行，提取分区横幅与 bind/mousebind/axisbind 行
  while IFS= read -r line; do
    # 分区横幅先识别 (含 ═ 的整行注释; 必须在去行内注释之前, 否则会被切成空行)
    [[ "$line" == *"═"* ]] && { echo -e "" >>"$TEMP_FILE"; echo -e "$line" >>"$TEMP_FILE"; continue; }
    line="${line%%#*}"
    [[ -z "$line" ]] && continue

    # 处理 source 指令
    if [[ "$line" =~ ^source=(.+) ]]; then
      sub_file="${BASH_REMATCH[1]}"
      # 处理相对路径：如果以 ./ 开头，则相对于当前文件目录；否则可能是绝对路径或相对于主目录
      if [[ "$sub_file" =~ ^\./ ]]; then
        sub_file="$(dirname "$file")/${sub_file#./}"
      elif [[ "$sub_file" != /* ]]; then
        sub_file="$CONFIG_DIR/$sub_file"
      fi
      parse_file "$sub_file"
      continue
    fi

    # 记录变量定义
    if [[ "$line" =~ ^var=([a-zA-Z_][a-zA-Z0-9_]*),(.*)$ ]]; then
      VARS["${BASH_REMATCH[1]}"]="${BASH_REMATCH[2]}"
      continue
    fi

    # 提取 bind 系行, 并展开 $var 变量
    if [[ "$line" =~ ^(bind[a-z]*|mousebind|axisbind|gesturebind)=(.+)$ ]]; then
      type="${BASH_REMATCH[1]}"
      rest="${BASH_REMATCH[2]}"
      for k in "${!VARS[@]}"; do
        rep="${VARS[$k]}"      # 先取值再替换 (bash 替换字段里不能直接嵌套 ${VARS[$k]})
        rest="${rest//\$${k}/${rep}}"
      done
      echo -e "$type\t$rest" >>"$TEMP_FILE"
    fi
  done <"$file"
}

# 开始解析主配置文件
parse_file "$MAIN_CONFIG"

# 检查是否提取到内容
if [[ ! -s "$TEMP_FILE" ]]; then
  echo "未找到任何绑定配置。" >"$TEMP_FILE"
fi

# 显示方式选择：可以终端分页显示，也可以用 rofi 显示
# 这里提供两种选项，通过命令行参数控制：./cheatsheet.sh [rofi|term]
{
  echo -e "${HEADER_COLOR}Mango 按键绑定速查表${RESET_COLOR}\n"
  echo "类型    按键组合             动作/命令"
  echo "----------------------------------------"
  column -t -s $'\t' "$TEMP_FILE"
} | less -R
