#!/bin/bash
# ==============================================================================
#  Q-Setup v2.0 | Interactive Debian/Ubuntu Provisioning & Diagnostic Tool
#  Author: Mohammed Al-Mekhlafi (almekhlafi.me | @CyberSecurity_Q)
# ==============================================================================

KIT="./my_distro_kit"
REPORT_FILE="$HOME/qsetup_error_prompt.txt"

# ألوان الواجهة
R='\033[0;31m'
G='\033[0;32m'
Y='\033[1;33m'
B='\033[0;34m'
M='\033[0;35m'
C='\033[0;36m'
W='\033[1;37m'
NC='\033[0m'

SUCCESS_LOG=()
FAIL_LOG=()
ERROR_COUNT=0

# متغيرات مواصفات النظام
SYS_OS=""
SYS_KERNEL=""
SYS_CPU=""
SYS_GPU=""
SYS_RAM=""
SYS_SWAP=""
SYS_DISK=""
SYS_SESSION=""
SYS_SB=""

log_ok()   { echo -e "${G}[✔] $1${NC}"; SUCCESS_LOG+=("$1"); }
log_err()  { echo -e "${R}[✘] $1${NC}"; FAIL_LOG+=("$1"); }
log_info() { echo -e "${C}[i] $1${NC}"; }
log_warn() { echo -e "${Y}[!] $1${NC}"; }

pause_menu() {
  echo ""
  read -rp "$(echo -e "${Y}اضغط Enter للعودة إلى القائمة الرئيسية...${NC}")"
}

check_not_root() {
  if [ "$EUID" -eq 0 ]; then
    echo -e "${R}[✘] لا تشغّل Q-Setup بصلاحية root مباشرة.${NC}"
    echo -e "${Y}شغّله بالمستخدم العادي: ./q-setup.sh وسيطلب sudo تلقائياً عند الحاجة.${NC}"
    exit 1
  fi
}

ensure_sudo() {
  if ! sudo -v; then
    record_error_prompt "التحقق من صلاحية sudo" "sudo -v" "1" "المستخدم الحالي لا يملك صلاحيات sudo أو كلمة المرور خاطئة."
    return 1
  fi
  return 0
}

# ==============================================================================
# جمع وعرض مواصفات النظام والهاردوير
# ==============================================================================
collect_sys_info() {
  SYS_OS=$(grep -m1 '^PRETTY_NAME=' /etc/os-release 2>/dev/null | cut -d= -f2- | tr -d '"')
  [ -z "$SYS_OS" ] && SYS_OS=$(uname -o)

  SYS_KERNEL=$(uname -r)

  SYS_CPU=$(lscpu 2>/dev/null | awk -F: '/Model name/ {gsub(/^[ \t]+/, "", $2); print $2; exit}')
  [ -z "$SYS_CPU" ] && SYS_CPU=$(grep -m1 'model name' /proc/cpuinfo 2>/dev/null | cut -d: -f2- | sed 's/^[ \t]*//')

  if command -v lspci >/dev/null 2>&1; then
    SYS_GPU=$(lspci | grep -iE "vga|3d|display" | sed 's/.*: //' | paste -sd " | " -)
  else
    SYS_GPU="غير محدد (حزمة pciutils غير مثبتة)"
  fi

  SYS_RAM=$(free -h | awk '/^Mem:/ {print $3 " / " $2}')
  SYS_SWAP=$(free -h | awk '/^Swap:/ {print $3 " / " $2}')
  SYS_DISK=$(df -h / | awk 'NR==2 {print $4 " متاح من " $2 " (" $5 " مستخدم)"}')
  SYS_SESSION="${XDG_CURRENT_DESKTOP:-Unknown} (${XDG_SESSION_TYPE:-tty})"

  if command -v mokutil >/dev/null 2>&1; then
    SYS_SB=$(mokutil --sb-state 2>/dev/null | head -n 1)
  elif [ -d /sys/firmware/efi ]; then
    SYS_SB="UEFI (ثبّت mokutil لفحص Secure Boot)"
  else
    SYS_SB="Legacy BIOS"
  fi
}

print_sys_dashboard() {
  collect_sys_info
  echo -e "${B}┌──────────────────── مواصفات النظام والهاردوير ────────────────────┐${NC}"
  echo -e "${B}│${NC} ${W}النظام:${NC}      $SYS_OS"
  echo -e "${B}│${NC} ${W}النواة:${NC}      $SYS_KERNEL  |  ${W}الواجهة:${NC} $SYS_SESSION"
  echo -e "${B}│${NC} ${W}المعالج:${NC}     $SYS_CPU"
  echo -e "${B}│${NC} ${W}كرت الشاشة:${NC}  $SYS_GPU"
  echo -e "${B}│${NC} ${W}الرام/Swap:${NC}  RAM: $SYS_RAM  |  Swap: $SYS_SWAP"
  echo -e "${B}│${NC} ${W}القرص (/):${NC}   $SYS_DISK"
  echo -e "${B}│${NC} ${W}Secure Boot:${NC} $SYS_SB"
  echo -e "${B}└──────────────────────────────────────────────────────────────────┘${NC}\n"
}

show_banner() {
  clear
  echo -e "${C}"
  cat << 'EOF'
   ██████╗        ███████╗███████╗████████╗██╗   ██╗██████╗ 
  ██╔═══██╗       ██╔════╝██╔════╝╚══██╔══╝██║   ██║██╔══██╗
  ██║   ██║ █████╗███████╗█████╗     ██║   ██║   ██║██████╔╝
  ██║▄▄ ██║ ╚════╝╚════██║██╔══╝     ██║   ██║   ██║██╔═══╝ 
  ╚██████╔╝       ███████║███████╗   ██║   ╚██████╔╝██║     
   ╚══▀▀═╝        ╚══════╝╚══════╝   ╚═╝    ╚═════╝ ╚═╝ v2.0
EOF
  echo -e "${M}  ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
  echo -e "${W}   Q-Series System Provisioner  ${C}|  ${Y}By Mohammed Al-Mekhlafi${NC}"
  echo -e "${M}   almekhalfi.me                ${C}|  ${G}@CyberSecurity_Q${NC}"
  echo -e "${M}  ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}\n"
  print_sys_dashboard
}

# ==============================================================================
# محرك التشخيص وتوليد برومت الأخطاء التلقائي
# ==============================================================================
init_error_report() {
  cat << EOF > "$REPORT_FILE"
أواجه مشكلة أثناء تجهيز نظام لينكس باستخدام أداة Q-Setup.
أريدك أن تشخّص السبب الدقيق لكل خطأ أدناه وتعطيني الأوامر الصحيحة لحلّه خطوة بخطوة:

=== مواصفات الجهاز ===
- النظام: $SYS_OS
- النواة: $SYS_KERNEL
- الواجهة: $SYS_SESSION
- المعالج: $SYS_CPU
- كرت الشاشة: $SYS_GPU
- الرام: $SYS_RAM | Swap: $SYS_SWAP
- القرص (/): $SYS_DISK
- Secure Boot: $SYS_SB

=== الأخطاء المسجلة ===
EOF
}

record_error_prompt() {
  local title="$1"
  local detail="$2"
  local rc="$3"
  local err_output="$4"

  if [ "$ERROR_COUNT" -eq 0 ]; then
    init_error_report
  fi
  ((ERROR_COUNT++))

  cat << EOF >> "$REPORT_FILE"

[خطأ #$ERROR_COUNT] العملية الفاشلة: $title
- رمز الخروج (Exit Code): $rc
- الإجراء / الأمر: $detail
- آخر تفاصيل الخطأ من التيرمنال:
\`\`\`text
$err_output
\`\`\`
EOF

  echo -e "\n${R}╔════════════════════ تنبيه خطأ من Q-Setup ════════════════════╗${NC}"
  echo -e "${R}║${NC} ${W}العملية التي فيها خطأ:${NC} $title (Exit Code: $rc)"
  echo -e "${R}║${NC} ${Y}تم حفظ برومت التشخيص الجاهز للنسخ في:${NC}"
  echo -e "${R}║${NC} ${C}$REPORT_FILE${NC}"
  echo -e "${R}║${NC} ${G}اختر الرقم (9) من القائمة الرئيسية لعرض البرومت ونسخه مباشرة.${NC}"
  echo -e "${R}╚══════════════════════════════════════════════════════════════╝${NC}\n"
}

run_step() {
  local title="$1"
  shift
  local tmp_log="/tmp/qsetup_step_$$.log"

  log_info "جاري تنفيذ: $title..."
  set -o pipefail
  "$@" 2>&1 | tee "$tmp_log"
  local rc=${PIPESTATUS[0]}
  set +o pipefail

  if [ "$rc" -eq 0 ]; then
    log_ok "$title"
    rm -f "$tmp_log"
    return 0
  else
    local err_tail
    err_tail=$(tail -n 25 "$tmp_log")
    log_err "$title (رمز الخطأ: $rc)"
    record_error_prompt "$title" "$*" "$rc" "$err_tail"
    rm -f "$tmp_log"
    return 1
  fi
}

show_diagnostic_prompt() {
  show_banner
  if [ "$ERROR_COUNT" -eq 0 ] || [ ! -f "$REPORT_FILE" ]; then
    log_ok "لا توجد أي أخطاء مسجلة في هذه الجلسة حتى الآن!"
    return
  fi

  echo -e "${Y}══════════════ انسخ البرومت التالي وأرسله للتشخيص ══════════════${NC}\n"
  cat "$REPORT_FILE"
  echo -e "\n${Y}════════════════════════ نهاية البرومت ════════════════════════${NC}"
  echo -e "${C}مسار الملف المحفوظ: $REPORT_FILE${NC}"
}

# ==============================================================================
# 1. تهيئة المستودعات وتحديث النظام
# ==============================================================================
_do_setup_repos() {
  if [ -f /etc/apt/sources.list ]; then
    sudo cp /etc/apt/sources.list /etc/apt/sources.list.qsetup.bak
    awk '
      /^[[:space:]]*(#|$)/ { print; next }
      /deb\.debian\.org|security\.debian\.org/ {
        if ($0 !~ /contrib/) $0 = $0 " contrib"
        if ($0 !~ /non-free([[:space:]]|$)/) $0 = $0 " non-free"
        if ($0 !~ /non-free-firmware/) $0 = $0 " non-free-firmware"
      }
      {
        delete seen; out=""
        for (i=1; i<=NF; i++) if (!seen[$i]++) out = (out ? out " " : "") $i
        print out
      }
    ' /etc/apt/sources.list.qsetup.bak | sudo tee /etc/apt/sources.list > /dev/null

    if grep -qi "trixie" /etc/os-release 2>/dev/null && ! grep -q "trixie-backports" /etc/apt/sources.list; then
      echo "" | sudo tee -a /etc/apt/sources.list > /dev/null
      echo "deb http://deb.debian.org/debian/ trixie-backports main contrib non-free non-free-firmware" | sudo tee -a /etc/apt/sources.list > /dev/null
    fi
  fi
  sudo apt update && sudo apt upgrade -y && \
  sudo apt install -y curl wget gpg jq git pciutils mokutil apt-transport-https ca-certificates
}

setup_repos_and_system() {
  ensure_sudo || return 1
  run_step "تهيئة المستودعات وتحديث النظام" _do_setup_repos
}

# ==============================================================================
# 2. تعريفات كرت الشاشة والمعالج (Intel / AMD / NVIDIA)
# ==============================================================================
add_grub_param() {
  local param="$1"
  local key="${param%%=*}"
  sudo cp /etc/default/grub /etc/default/grub.qsetup.bak
  if grep -qE "^GRUB_CMDLINE_LINUX_DEFAULT=.*${key}=" /etc/default/grub; then
    sudo sed -i -E "s|${key}=[^\" ]*|${param}|g" /etc/default/grub
  else
    sudo sed -i -E "s|^(GRUB_CMDLINE_LINUX_DEFAULT=\"[^\"]*)\"|\1 ${param}\"|" /etc/default/grub
  fi
}

_do_install_cpu_microcode() {
  if echo "$SYS_CPU" | grep -qi "intel"; then
    sudo apt install -y intel-microcode
  elif echo "$SYS_CPU" | grep -qi "amd"; then
    sudo apt install -y amd64-microcode
  else
    echo "لم يُتعرف على نوع المعالج لتثبيت microcode تلقائياً."
  fi
}

_do_install_intel_gpu() {
  sudo apt update && sudo apt install -y firmware-misc-nonfree mesa-vulkan-drivers intel-media-va-driver-non-free vainfo mesa-utils
}

_do_install_amd_gpu() {
  sudo apt update && sudo apt install -y firmware-amd-graphics firmware-misc-nonfree mesa-vulkan-drivers vainfo mesa-utils
}

_do_install_nvidia_gpu() {
  sudo apt update && \
  sudo apt install -y linux-headers-amd64 nvidia-driver firmware-misc-nonfree mesa-vulkan-drivers && \
  add_grub_param "nvidia-drm.modeset=1" && \
  sudo update-grub
}

menu_gpu_drivers() {
  ensure_sudo || return 1
  show_banner
  echo -e "${W}=== تثبيت تعريفات المعالج وكرت الشاشة ===${NC}\n"
  echo -e "${C}المعالج المكتشف:${NC} $SYS_CPU"
  echo -e "${C}كرت الشاشة المكتشف:${NC} $SYS_GPU\n"

  echo -e "  ${Y}1)${NC} اكتشاف وتثبيت تلقائي حسب الهاردوير الحالي (موصى به)"
  echo -e "  ${Y}2)${NC} تثبيت تعريفات Intel (Vulkan + تسريع الفيديو)"
  echo -e "  ${Y}3)${NC} تثبيت تعريفات AMD (Firmware + Vulkan)"
  echo -e "  ${Y}4)${NC} تثبيت تعريف NVIDIA الرسمي + تفعيل modeset لـ Wayland"
  echo -e "  ${Y}5)${NC} تحديث Microcode للمعالج فقط"
  echo -e "  ${R}0)${NC} رجوع\n"
  read -rp "$(echo -e "${Y}اختيارك: ${NC}")" gchoice

  case "$gchoice" in
    1)
      run_step "تثبيت تحديث المعالج (Microcode)" _do_install_cpu_microcode
      echo "$SYS_GPU" | grep -qi "intel"  && run_step "تعريفات كرت Intel" _do_install_intel_gpu
      echo "$SYS_GPU" | grep -qi "amd\|radeon" && run_step "تعريفات كرت AMD" _do_install_amd_gpu
      echo "$SYS_GPU" | grep -qi "nvidia" && run_step "تعريف كرت NVIDIA + GRUB" _do_install_nvidia_gpu
      ;;
    2) run_step "تعريفات كرت Intel" _do_install_intel_gpu ;;
    3) run_step "تعريفات كرت AMD" _do_install_amd_gpu ;;
    4) run_step "تعريف كرت NVIDIA + GRUB" _do_install_nvidia_gpu ;;
    5) run_step "تثبيت تحديث المعالج (Microcode)" _do_install_cpu_microcode ;;
    *) return ;;
  esac
}

# ==============================================================================
# 3. تفعيل السبات العميق (Hibernate)
# ==============================================================================
_do_enable_hibernate() {
  local swap_dev swap_uuid ram_bytes swap_bytes

  if echo "$SYS_SB" | grep -qi "enabled"; then
    echo "تحذير: Secure Boot مفعّل حالياً؛ لن يعمل السبات العميق حتى تعطّله من BIOS." >&2
    return 1
  fi

  swap_dev=$(swapon --show=NAME --noheadings 2>/dev/null | head -n 1)
  if [ -z "$swap_dev" ]; then
    echo "لا يوجد أي قسم Swap مفعّل في النظام حالياً." >&2
    return 1
  fi

  ram_bytes=$(free -b | awk '/^Mem:/ {print $2}')
  swap_bytes=$(free -b | awk '/^Swap:/ {print $2}')
  if [ "$swap_bytes" -lt "$ram_bytes" ]; then
    echo "تحذير: مساحة Swap ($SYS_SWAP) أصغر من حجم الرام ($SYS_RAM)؛ قد يفشل السبات عند امتلاء الذاكرة."
  fi

  swap_uuid=$(sudo blkid -s UUID -o value "$swap_dev" 2>/dev/null)
  if [ -z "$swap_uuid" ]; then
    echo "تعذر استخراج UUID لـ $swap_dev (يبدو أنه ملف Swapfile وليس قسماً مستقلاً، ويحتاج إعداد resume_offset يدوياً)." >&2
    return 1
  fi

  echo "تم العثور على قسم Swap: $swap_dev (UUID=$swap_uuid)"
  add_grub_param "resume=UUID=$swap_uuid"
  echo "RESUME=UUID=$swap_uuid" | sudo tee /etc/initramfs-tools/conf.d/resume > /dev/null
  sudo update-grub && sudo update-initramfs -u
}

setup_hibernate() {
  ensure_sudo || return 1
  show_banner
  echo -e "${W}=== تفعيل السبات العميق (Hibernate) ===${NC}\n"
  echo -e "سيتم فحص Secure Boot وقسم Swap ثم ربط معرّف الـ Swap مع GRUB و initramfs."
  read -rp "$(echo -e "${Y}هل تريد المتابعة؟ (y/n): ${NC}")" yn
  [[ "${yn,,}" != "y" ]] && return
  run_step "تفعيل السبات العميق (Hibernate)" _do_enable_hibernate
}

# ==============================================================================
# 4. تثبيت البرامج من الإنترنت (مجموعات أو فردي)
# ==============================================================================
_do_brave() {
  sudo curl -fsSLo /usr/share/keyrings/brave-browser-archive-keyring.gpg \
    https://brave-browser-apt-release.s3.brave.com/brave-browser-archive-keyring.gpg && \
  echo "deb [signed-by=/usr/share/keyrings/brave-browser-archive-keyring.gpg] https://brave-browser-apt-release.s3.brave.com/ stable main" | \
    sudo tee /etc/apt/sources.list.d/brave-browser-release.list > /dev/null && \
  sudo apt update && sudo apt install -y brave-browser
}

_do_chrome() {
  wget -qO- https://dl.google.com/linux/linux_signing_key.pub | gpg --dearmor | \
    sudo tee /usr/share/keyrings/google-chrome.gpg > /dev/null && \
  echo "deb [arch=amd64 signed-by=/usr/share/keyrings/google-chrome.gpg] https://dl.google.com/linux/chrome/deb/ stable main" | \
    sudo tee /etc/apt/sources.list.d/google-chrome.list > /dev/null && \
  sudo apt update && sudo apt install -y google-chrome-stable
}

_do_vscode() {
  wget -qO- https://packages.microsoft.com/keys/microsoft.asc | gpg --dearmor | \
    sudo tee /etc/apt/keyrings/packages.microsoft.gpg > /dev/null && \
  echo "deb [arch=amd64,arm64,armhf signed-by=/etc/apt/keyrings/packages.microsoft.gpg] https://packages.microsoft.com/repos/code stable main" | \
    sudo tee /etc/apt/sources.list.d/vscode.list > /dev/null && \
  sudo apt update && sudo apt install -y code
}

_do_localsend() {
  local url
  url=$(curl -fsSL "https://api.github.com/repos/localsend/localsend/releases/latest" | \
    jq -r '.assets[] | select(.name | endswith("linux-x86-64.deb")) | .browser_download_url' | head -n 1)
  [ -z "$url" ] || [ "$url" = "null" ] && { echo "فشل جلب رابط LocalSend من GitHub API" >&2; return 1; }
  curl -fsSL "$url" -o /tmp/localsend.deb && \
  sudo apt install -y /tmp/localsend.deb && \
  rm -f /tmp/localsend.deb
}

_do_toolbox() {
  local url dir="$HOME/.local/share/JetBrains/toolbox-launcher"
  url=$(curl -fsSL "https://data.services.jetbrains.com/products/releases?code=TBA&latest=true&type=release" | \
    jq -r '.TBA[0].downloads.linux.link')
  [ -z "$url" ] || [ "$url" = "null" ] && { echo "فشل جلب رابط JetBrains Toolbox" >&2; return 1; }
  mkdir -p "$dir"
  curl -fsSL "$url" -o /tmp/jb-toolbox.tar.gz && \
  tar -xzf /tmp/jb-toolbox.tar.gz -C "$dir" --strip-components=1 && \
  rm -f /tmp/jb-toolbox.tar.gz
  nohup "$dir/jetbrains-toolbox" >/dev/null 2>&1 &
}

_do_fuse() {
  sudo apt install -y libfuse2t64 || sudo apt install -y libfuse2
}

run_online_choice() {
  case "$1" in
    1)  run_step "تثبيت Brave Browser" _do_brave ;;
    2)  run_step "تثبيت Google Chrome" _do_chrome ;;
    3)  run_step "تثبيت VLC Media Player" sudo apt install -y vlc ;;
    4)  run_step "تثبيت OBS Studio" sudo apt install -y obs-studio ;;
    5)  run_step "تثبيت Telegram Desktop" sudo apt install -y telegram-desktop ;;
    6)  run_step "تثبيت LocalSend (.deb)" _do_localsend ;;
    7)  run_step "تثبيت VS Code" _do_vscode ;;
    8)  run_step "تثبيت بيئة Python الكاملة" sudo apt install -y python3 python3-pip python3-venv python3-full pipx ;;
    9)  run_step "تثبيت JetBrains Toolbox" _do_toolbox ;;
    10) run_step "تثبيت أدوات البناء (GCC/CMake/Git)" sudo apt install -y build-essential cmake gdb git ;;
    11) run_step "تثبيت Fastfetch و htop" sudo apt install -y fastfetch htop ;;
    12) run_step "تثبيت GNOME Tweaks و Extension Manager" sudo apt install -y gnome-tweaks gnome-shell-extensions gnome-shell-extension-manager ;;
    13) run_step "تثبيت مكتبات الحساسات (Vitals)" sudo apt install -y lm-sensors gir1.2-gtop-2.0 gir1.2-nm-1.0 gir1.2-clutter-1.0 ;;
    14) run_step "تثبيت كودكات الصوت والفيديو" sudo apt install -y libavcodec-extra gstreamer1.0-plugins-bad gstreamer1.0-plugins-ugly gstreamer1.0-libav ;;
    15) run_step "تثبيت دعم AppImage (FUSE)" _do_fuse ;;
  esac
}

menu_online_apps() {
  ensure_sudo || return 1
  show_banner
  echo -e "${W}=== تثبيت البرامج من الإنترنت (مثال: g1 7 8 أو all) ===${NC}\n"

  echo -e "${C}[G1] المجموعة الأولى: البرامج الأساسية والوسائط${NC}"
  echo -e "  ${Y}1)${NC} Brave Browser          ${Y}4)${NC} OBS Studio"
  echo -e "  ${Y}2)${NC} Google Chrome          ${Y}5)${NC} Telegram Desktop"
  echo -e "  ${Y}3)${NC} VLC Media Player       ${Y}6)${NC} LocalSend (.deb رسمي)\n"

  echo -e "${M}[G2] المجموعة الثانية: البرمجة والتطوير${NC}"
  echo -e "  ${Y}7)${NC} VS Code                ${Y}9)${NC} JetBrains Toolbox"
  echo -e "  ${Y}8)${NC} Python (pip/venv/pipx) ${Y}10)${NC} Build Tools (GCC/CMake/Git)\n"

  echo -e "${G}[G3] المجموعة الثالثة: أدوات النظام والواجهة${NC}"
  echo -e "  ${Y}11)${NC} Fastfetch & htop      ${Y}14)${NC} كودكات الصوت والفيديو"
  echo -e "  ${Y}12)${NC} GNOME Tweaks/ExtMgr   ${Y}15)${NC} دعم AppImage (libfuse2)"
  echo -e "  ${Y}13)${NC} حساسات الحرارة (Vitals)\n"

  echo -e "${W}خيارات سريعة:${NC} ${G}g1${NC} | ${G}g2${NC} | ${G}g3${NC} | ${G}all${NC} | ${R}0${NC} للرجوع"
  read -rp "$(echo -e "${Y}اختر ما تريد تثبيته: ${NC}")" selections
  [ -z "$selections" ] || [ "$selections" = "0" ] && return

  local expanded=""
  for tok in $selections; do
    case "${tok,,}" in
      all) expanded+=" 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15" ;;
      g1)  expanded+=" 1 2 3 4 5 6" ;;
      g2)  expanded+=" 7 8 9 10" ;;
      g3)  expanded+=" 11 12 13 14 15" ;;
      *)   expanded+=" $tok" ;;
    esac
  done

  run_step "تحديث فهرس الحزم (apt update)" sudo apt update
  local unique_list
  unique_list=$(echo "$expanded" | tr ' ' '\n' | awk '!seen[$0]++')
  for item in $unique_list; do
    run_online_choice "$item"
  done
}

# ==============================================================================
# 5. ماسح وتثبيت التطبيقات المحلية (.deb / .tar.gz / .AppImage)
# ==============================================================================
_do_offline_targz() {
  local file="$1"
  local base_name top_dir target_dir exec_path icon_path app_name desktop_id

  base_name=$(basename "$file" .tar.gz)
  top_dir=$(tar -tzf "$file" 2>/dev/null | head -n 1 | sed 's|^\./||' | cut -d/ -f1)
  [ -z "$top_dir" ] && { echo "الأرشيف تالف أو فارغ: $file" >&2; return 1; }

  sudo tar -xzf "$file" -C /opt/ || return 1
  target_dir="/opt/$top_dir"
  exec_path=""
  icon_path=""
  app_name="$top_dir"

  if [ -f "$target_dir/VentoyGUI.x86_64" ]; then
    exec_path="$target_dir/VentoyGUI.x86_64"
    icon_path="$target_dir/WebUI/static/img/VentoyLogo.png"
    app_name="Ventoy"
  elif [ -d "$target_dir/bin" ]; then
    exec_path=$(find "$target_dir/bin" -maxdepth 1 -type f -executable \( -name "*.sh" -o -name "clion" -o -name "goland" -o -name "webstorm" -o -name "pycharm" -o -name "idea" -o -name "rustrover" -o -name "datagrip" \) 2>/dev/null | grep -Ev "inspect|format|ltedit|remote-dev" | head -n 1)
    icon_path=$(find "$target_dir/bin" -maxdepth 1 -type f \( -name "*.svg" -o -name "*.png" \) 2>/dev/null | head -n 1)
    app_name=$(echo "$top_dir" | sed -E 's/-[0-9].*$//')
  fi

  [ -z "$exec_path" ] && exec_path=$(find "$target_dir" -maxdepth 2 -type f -executable 2>/dev/null | head -n 1)
  [ -z "$icon_path" ] && icon_path=$(find "$target_dir" -maxdepth 3 -type f \( -name "*.svg" -o -name "*.png" \) 2>/dev/null | head -n 1)
  [ -z "$icon_path" ] && icon_path="application-x-executable"

  [ -z "$exec_path" ] && { echo "تم فك الضغط في $target_dir لكن لم يُعثر على ملف تنفيذي لإنشاء أيقونة." >&2; return 1; }

  desktop_id=$(echo "$app_name" | tr '[:upper:]' '[:lower:]' | tr -cd 'a-z0-9_-')
  mkdir -p "$HOME/.local/share/applications"
  cat << EOF > "$HOME/.local/share/applications/qsetup-${desktop_id}.desktop"
[Desktop Entry]
Version=1.0
Type=Application
Name=$app_name
Icon=$icon_path
Exec="$exec_path" %f
Categories=Development;Utility;
Terminal=false
StartupNotify=true
EOF
  echo "تم التثبيت في $target_dir وإنشاء الأيقونة: qsetup-${desktop_id}.desktop"
}

_do_offline_appimage() {
  local file="$1"
  local fname app_name desktop_id dest icon_dir icon_path tmpdir found_icon

  if ! dpkg -s libfuse2t64 >/dev/null 2>&1 && ! dpkg -s libfuse2 >/dev/null 2>&1; then
    _do_fuse || true
  fi

  fname=$(basename "$file")
  app_name=$(echo "${fname%.AppImage}" | sed -E 's/[-_][0-9].*$//')
  desktop_id=$(echo "$app_name" | tr '[:upper:]' '[:lower:]' | tr -cd 'a-z0-9_-')
  dest="$HOME/Applications/$fname"
  icon_dir="$HOME/.local/share/icons/q-setup"

  mkdir -p "$HOME/Applications" "$icon_dir" "$HOME/.local/share/applications"
  cp "$file" "$dest" && chmod +x "$dest" || return 1

  icon_path="application-x-executable"
  tmpdir="/tmp/qsetup_appimg_$$"
  mkdir -p "$tmpdir"
  (
    cd "$tmpdir" && "$dest" --appimage-extract ".DirIcon" >/dev/null 2>&1 || \
    "$dest" --appimage-extract "*.png" >/dev/null 2>&1 || \
    "$dest" --appimage-extract "*.svg" >/dev/null 2>&1
  ) || true

  found_icon=$(find "$tmpdir/squashfs-root" -maxdepth 2 \( -name ".DirIcon" -o -name "*.png" -o -name "*.svg" \) 2>/dev/null | head -n 1)
  if [ -n "$found_icon" ] && [ -f "$found_icon" ]; then
    cp -L "$found_icon" "$icon_dir/${desktop_id}.png" 2>/dev/null && icon_path="$icon_dir/${desktop_id}.png"
  fi
  rm -rf "$tmpdir"

  cat << EOF > "$HOME/.local/share/applications/qsetup-${desktop_id}.desktop"
[Desktop Entry]
Version=1.0
Type=Application
Name=$app_name
Icon=$icon_path
Exec="$dest" %U
Categories=Utility;Application;
Terminal=false
StartupNotify=true
EOF
  echo "تم تثبيت $app_name في $dest مع أيقونته."
}

menu_offline_scanner() {
  ensure_sudo || return 1
  show_banner
  echo -e "${W}=== ماسح التطبيقات المحلية (.deb / .tar.gz / .AppImage) ===${NC}\n"
  echo -e "  ${Y}1)${NC} بحث تلقائي في الفلاشات والأقراص المتصلة (/media و /mnt و ~/Downloads)"
  echo -e "  ${Y}2)${NC} إدخال مسار مجلد محدد يدوياً"
  echo -e "  ${R}0)${NC} رجوع\n"
  read -rp "$(echo -e "${Y}اختر طريقة البحث: ${NC}")" mode

  local search_paths=()
  case "$mode" in
    1)
      [ -d "/media" ] && search_paths+=("/media")
      [ -d "/mnt" ] && search_paths+=("/mnt")
      [ -d "$HOME/Downloads" ] && search_paths+=("$HOME/Downloads")
      ;;
    2)
      read -rp "$(echo -e "${C}أدخل المسار الكامل للمجلد: ${NC}")" custom_path
      custom_path="${custom_path/#\~/$HOME}"
      [ ! -d "$custom_path" ] && { log_err "المسار غير موجود: $custom_path"; return; }
      search_paths+=("$custom_path")
      ;;
    *) return ;;
  esac

  log_info "جاري فحص الملفات..."
  local FOUND_FILES=()
  mapfile -d '' FOUND_FILES < <(
    find "${search_paths[@]}" -maxdepth 4 -type f \
      \( -iname "*.deb" -o -iname "*.tar.gz" -o -iname "*.AppImage" \) \
      ! -name "distro_kit.tar.gz" ! -name "Q-Setup-Kit.tar.gz" -print0 2>/dev/null
  )

  if [ ${#FOUND_FILES[@]} -eq 0 ]; then
    log_warn "لم يتم العثور على أي ملفات تطبيقات في المسار المحدد."
    return
  fi

  echo -e "\n${G}تم العثور على ${#FOUND_FILES[@]} ملف:${NC}\n"
  local i=1 f ext_tag
  for f in "${FOUND_FILES[@]}"; do
    case "${f,,}" in
      *.deb)      ext_tag="${G}[DEB]     ${NC}" ;;
      *.tar.gz)   ext_tag="${C}[TAR.GZ]  ${NC}" ;;
      *.appimage) ext_tag="${M}[AppImage]${NC}" ;;
    esac
    echo -e "  ${Y}${i})${NC} ${ext_tag} $(basename "$f")  ${B}($(dirname "$f"))${NC}"
    ((i++))
  done

  echo ""
  read -rp "$(echo -e "${Y}أدخل أرقام الملفات لتثبيتها (مثلاً: 1 3 5 أو all أو 0 للرجوع): ${NC}")" picks
  [ -z "$picks" ] || [ "$picks" = "0" ] && return

  local indices=()
  if [ "${picks,,}" = "all" ]; then
    for ((n=1; n<=${#FOUND_FILES[@]}; n++)); do indices+=("$n"); done
  else
    for n in $picks; do indices+=("$n"); done
  fi

  for idx in "${indices[@]}"; do
    if [[ "$idx" =~ ^[0-9]+$ ]] && [ "$idx" -ge 1 ] && [ "$idx" -le ${#FOUND_FILES[@]} ]; then
      local target="${FOUND_FILES[$((idx-1))]}"
      local bname
      bname=$(basename "$target")
      case "${target,,}" in
        *.deb)      run_step "تثبيت محلي ($bname)" sudo apt install -y "$target" ;;
        *.tar.gz)   run_step "تثبيت محلي وأيقونة ($bname)" _do_offline_targz "$target" ;;
        *.appimage) run_step "تثبيت AppImage ($bname)" _do_offline_appimage "$target" ;;
      esac
    fi
  done

  update-desktop-database "$HOME/.local/share/applications/" 2>/dev/null || true
}

# ==============================================================================
# 6. إعداد التيرمنال (Zsh + Oh My Zsh + إعداداتك)
# ==============================================================================
_do_setup_zsh() {
  sudo apt install -y zsh fonts-powerline git curl || return 1

  if [ ! -d "$HOME/.oh-my-zsh" ]; then
    RUNZSH=no CHSH=no sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" || return 1
  fi

  local zcustom="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}"
  [ ! -d "$zcustom/plugins/zsh-autosuggestions" ] && \
    git clone https://github.com/zsh-users/zsh-autosuggestions "$zcustom/plugins/zsh-autosuggestions"
  [ ! -d "$zcustom/plugins/zsh-syntax-highlighting" ] && \
    git clone https://github.com/zsh-users/zsh-syntax-highlighting "$zcustom/plugins/zsh-syntax-highlighting"

  if [ -d "$KIT/terminal" ]; then
    cp "$KIT/terminal/.zshrc" "$HOME/" 2>/dev/null || true
    cp "$KIT/terminal/.p10k.zsh" "$HOME/" 2>/dev/null || true
    cp "$KIT/terminal/.profile" "$HOME/" 2>/dev/null || true
    [ -d "$KIT/terminal/oh-my-zsh-custom" ] && cp -r "$KIT/terminal/oh-my-zsh-custom/"* "$zcustom/" 2>/dev/null || true
    [ -f "$KIT/terminal/gnome_terminal.dconf" ] && dconf load /org/gnome/terminal/ < "$KIT/terminal/gnome_terminal.dconf" 2>/dev/null || true
  fi

  sudo chsh -s "$(which zsh)" "$USER"
}

setup_terminal_zsh() {
  ensure_sudo || return 1
  run_step "إعداد التيرمنال (Zsh + Oh My Zsh + إعداداتك)" _do_setup_zsh
}

# ==============================================================================
# 7. استعادة واجهة GNOME وإضافاتك
# ==============================================================================
_do_setup_gnome() {
  [ ! -d "$KIT/gnome" ] && { echo "مجلد $KIT/gnome غير موجود بجانب السكربت!" >&2; return 1; }

  sudo apt install -y gnome-tweaks gnome-shell-extensions gnome-shell-extension-manager \
    python3-pip pipx lm-sensors gir1.2-gtop-2.0 gir1.2-nm-1.0 gir1.2-clutter-1.0 || return 1

  pipx ensurepath >/dev/null 2>&1 || true
  export PATH="$HOME/.local/bin:$PATH"
  pipx install gnome-extensions-cli --system-site-packages || true

  if [ -f "$KIT/gnome/enabled_extensions.txt" ]; then
    while IFS= read -r ext; do
      [ -z "$ext" ] && continue
      gext install "$ext" 2>/dev/null || true
      gnome-extensions enable "$ext" 2>/dev/null || true
    done < "$KIT/gnome/enabled_extensions.txt"
  fi

  if [ -d "$KIT/fonts" ] && [ -n "$(ls -A "$KIT/fonts" 2>/dev/null)" ]; then
    mkdir -p "$HOME/.local/share/fonts"
    cp -r "$KIT/fonts/"* "$HOME/.local/share/fonts/"
    fc-cache -fv >/dev/null 2>&1
  fi

  [ -f "$KIT/gnome/extensions_settings.dconf" ] && dconf load /org/gnome/shell/extensions/ < "$KIT/gnome/extensions_settings.dconf"
  [ -f "$KIT/gnome/interface_settings.dconf" ]  && dconf load /org/gnome/desktop/interface/ < "$KIT/gnome/interface_settings.dconf"
  [ -f "$KIT/gnome/wm_settings.dconf" ]         && dconf load /org/gnome/desktop/wm/preferences/ < "$KIT/gnome/wm_settings.dconf"
  return 0
}

setup_gnome_interface() {
  ensure_sudo || return 1
  run_step "استعادة واجهة وإضافات GNOME" _do_setup_gnome
}

# ==============================================================================
# التقرير النهائي والقائمة الرئيسية
# ==============================================================================
show_summary() {
  echo -e "\n${M}━━━━━━━━━━━━━━━ تقرير Q-Setup النهائي ━━━━━━━━━━━━━━━${NC}"
  if [ ${#SUCCESS_LOG[@]} -gt 0 ]; then
    echo -e "${G}تم بنجاح (${#SUCCESS_LOG[@]}):${NC}"
    for s in "${SUCCESS_LOG[@]}"; do echo -e "  ${G}✔${NC} $s"; done
  fi
  if [ ${#FAIL_LOG[@]} -gt 0 ]; then
    echo -e "\n${R}عمليات فيها أخطاء (${#FAIL_LOG[@]}):${NC}"
    for f in "${FAIL_LOG[@]}"; do echo -e "  ${R}✘${NC} $f"; done
    echo -e "\n${Y}تم تجهيز برومت التشخيص الكامل في: ${C}$REPORT_FILE${NC}"
    read -rp "$(echo -e "${Y}هل تريد طباعة برومت التشخيص الآن لنسخه؟ (y/n): ${NC}")" show_p
    [[ "${show_p,,}" == "y" ]] && show_diagnostic_prompt
  fi
  echo -e "${Y}\nملاحظة: أعد تشغيل الجهاز (reboot) لتفعيل التعريفات وZsh وترتيب إضافات GNOME.${NC}"
}

main_menu() {
  check_not_root
  while true; do
    show_banner
    echo -e "${W}اختر العملية المطلوبة:${NC}\n"
    echo -e "  ${Y}1)${NC} ${C}تهيئة المستودعات وتحديث النظام${NC}    (contrib / non-free / backports)"
    echo -e "  ${Y}2)${NC} ${G}تعريفات كرت الشاشة والمعالج${NC}        (Intel / AMD / NVIDIA + Microcode)"
    echo -e "  ${Y}3)${NC} ${B}تفعيل السبات العميق (Hibernate)${NC}   (فحص Swap + Secure Boot + GRUB)"
    echo -e "  ${Y}4)${NC} ${G}تثبيت البرامج من الإنترنت${NC}         (مجموعات: أساسية / برمجة / نظام)"
    echo -e "  ${Y}5)${NC} ${M}ماسح التطبيقات المحلية (أوفلاين)${NC}   (.deb / .tar.gz / .AppImage + أيقونات)"
    echo -e "  ${Y}6)${NC} ${C}تجهيز التيرمنال${NC}                    (Zsh + Oh My Zsh + إعداداتك)"
    echo -e "  ${Y}7)${NC} ${C}استعادة واجهة GNOME وإضافاتك${NC}       (Extensions + dconf)"
    echo -e "  ${Y}8)${NC} ${W}التجهيز الشامل التلقائي${NC}            (1 + البرامج الأساسية + التيرمنال + GNOME)"
    if [ "$ERROR_COUNT" -gt 0 ]; then
      echo -e "  ${R}9) عرض برومت التشخيص للأخطاء المسجلة (${ERROR_COUNT} خطأ)${NC}"
    else
      echo -e "  ${Y}9)${NC} عرض سجل/برومت التشخيص            (لا توجد أخطاء حالياً)"
    fi
    echo -e "  ${R}0)${NC} خروج وعرض التقرير النهائي\n"

    read -rp "$(echo -e "${Y}اختيارك [0-9]: ${NC}")" choice
    case "$choice" in
      1) setup_repos_and_system; pause_menu ;;
      2) menu_gpu_drivers; pause_menu ;;
      3) setup_hibernate; pause_menu ;;
      4) menu_online_apps; pause_menu ;;
      5) menu_offline_scanner; pause_menu ;;
      6) setup_terminal_zsh; pause_menu ;;
      7) setup_gnome_interface; pause_menu ;;
      8)
        setup_repos_and_system
        for id in 1 3 4 5 6 7 8 9 11 12 13 14 15; do run_online_choice "$id"; done
        setup_terminal_zsh
        setup_gnome_interface
        read -rp "$(echo -e "${Y}هل تريد أيضاً تشغيل تثبيت تعريفات كرت الشاشة الآن؟ (y/n): ${NC}")" ans_gpu
        [[ "${ans_gpu,,}" == "y" ]] && menu_gpu_drivers
        read -rp "$(echo -e "${Y}هل تريد أيضاً تفعيل السبات العميق (Hibernate) الآن؟ (y/n): ${NC}")" ans_hib
        [[ "${ans_hib,,}" == "y" ]] && setup_hibernate
        pause_menu
        ;;
      9) show_diagnostic_prompt; pause_menu ;;
      0) show_summary; exit 0 ;;
      *) log_warn "اختيار غير صحيح!"; sleep 1 ;;
    esac
  done
}

main_menu
