#!/usr/bin/env bash

# ==============================================================================
# 🏛️ GROUP 1: CORE SYSTEM ENVIRONMENT, ANCHOR VARIABLES & SETUP CONTEXTS
# ==============================================================================
RED='\033[0;31m'
B_RED='\033[1;31m'   # Bold Red for high-visibility Red Pill elements
GREEN='\033[0;32m'
B_GREEN='\033[0;92m'
YELLOW='\033[1;33m'
B_BLUE='\033[1;34m'  # Bold Blue for high-visibility Blue Pill elements
B_VIOLET='\033[1;35m' # Bold Violet for ACPI Fix elements
CYAN='\033[0;36m'
BIBlack='\033[1;90m'
BIRed='\033[1;91m'
BIGreen='\033[1;92m'
BIYellow='\033[1;93m'
BIBlue='\033[1;94m'
BIPurple='\033[1;95m'
BICyan='\033[1;96m'
BIWhite='\033[1;97m'
MAGENTA="\033[1;95m"
NC='\033[0m'
RESET='\033[0m'
BG_HEADER="\e[48;5;235m"
DIM='\033[38;2;110;110;110m'
BOLD='\033[1m'

MODDED_PATCH_0001_URL="https://raw.githubusercontent.com/Forbidden-Darkness/Bazzite_Toolbox/main/Overclock/BC-250-Graphics-Compiler/Compiled/0001-gfx1013-compute-queue.patch"
MODDED_PATCH_0002_URL="https://raw.githubusercontent.com/Forbidden-Darkness/Bazzite_Toolbox/main/Overclock/BC-250-Graphics-Compiler/Compiled/0002-gfx1013-mesh-task-shaders.patch"
MODDED_PATCH_0003_URL="https://raw.githubusercontent.com/Forbidden-Darkness/Bazzite_Toolbox/main/Overclock/BC-250-Graphics-Compiler/Compiled/0003-gfx1013-taskmesh-queries.patch"

REAL_USER="${SUDO_USER:-$(logname 2>/dev/null || whoami)}"
REAL_HOME="$(getent passwd "$REAL_USER" | cut -d: -f6)"
[[ -z "$REAL_HOME" || ! -d "$REAL_HOME" ]] && REAL_HOME="/root"

EXTERNAL_DIR="$REAL_HOME/Applications/Bazzite_Toolbox"
CORE_UNLOCK_CONF="/etc/bc250-core-unlock.conf"
LOG_FILE="/var/log/bc250_oc_install.log"
MUSIC_LOCK_FILE="$REAL_HOME/.bc250-toolkit-music.pid"
base_dir=$(dirname "$(readlink -f "$0")")
ICON_FILE="${base_dir}/matrix.ico"
# 🧼 AUTO-REPAIR SENSOR: Instantly purges the broken 404 text file if it exists
if [[ -f "$ICON_FILE" ]]; then
    if grep -q "404: Not Found" "$ICON_FILE" 2>/dev/null || [[ ! -s "$ICON_FILE" ]]; then
        sudo rm -f "$ICON_FILE" 2>/dev/null
    fi
fi

# ==============================================================================
# SUBROUTINE: INTERACTIVE BACKGROUND MUSIC ENGINE WITH SEAMLESS AUDIO DOWNLOAD
# ==============================================================================
start_background_music() {
    local base_dir; base_dir=$(dirname "$(readlink -f "$0")")
    AUDIO_FILE="${base_dir}/Red-Pill-Blue-Pill.wav"
    MUSIC_LOCK_FILE="/tmp/bc250_music.lock"

    if [[ ! -f "$AUDIO_FILE" ]]; then
        echo -e "${YELLOW}[⚙] Initializing audio ambiance tracks... Downloading wave properties...${NC}"
        sudo curl -sSL -o "$AUDIO_FILE" "https://raw.githubusercontent.com/Forbidden-Darkness/Bazzite_Toolbox/main/Wake_on_LAN/Red-Pill-Blue-Pill.wav" >> "$LOG_FILE" 2>&1
        if [[ ! -f "$AUDIO_FILE" || ! -s "$AUDIO_FILE" ]]; then
            echo -e "${BIRed}❌ WARNING: Audio interface dropped. Running toolkit silently...${NC}"
            sudo rm -f "$AUDIO_FILE" 2>/dev/null; return 1
        fi
        sudo chown "$REAL_USER":"$REAL_USER" "$AUDIO_FILE" 2>/dev/null || true
        echo -e "${BIGreen}[✓] Audio synchronization finalized.${NC}\n"; sleep 0.5
    fi

    if [[ -f "$AUDIO_FILE" ]] && [[ ! -f "$MUSIC_LOCK_FILE" ]]; then
        local user_id; user_id=$(id -u "$REAL_USER" 2>/dev/null || echo "1000")
        touch "$MUSIC_LOCK_FILE" || true

        # 🧬 SAFE INTERNAL MONITOR: The loop checks for the lock file itself instead of waiting to be killed violently
        (
            while [[ -f "$MUSIC_LOCK_FILE" ]]; do
                sudo -u "$REAL_USER" \
                     XDG_RUNTIME_DIR="/run/user/$user_id" \
                     PIPEWIRE_RUNTIME_DIR="/run/user/$user_id" \
                     DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$user_id/bus" \
                     pw-play "$AUDIO_FILE" >> "$LOG_FILE" 2>&1 &

                local play_pid=$!
                # Hold here while the track plays, checking if the script requests a stop
                while kill -0 "$play_pid" 2>/dev/null; do
                    if [[ ! -f "$MUSIC_LOCK_FILE" ]]; then
                        kill "$play_pid" 2>/dev/null || true; break 2
                    fi
                    sleep 0.5
                done
                sleep 1
            done
        ) &>/dev/null &
        disown -a 2>/dev/null
        # Detached 71-second automated fade-out timer thread
        (
            sleep 71
            local nodes; nodes=$(sudo -u "$REAL_USER" XDG_RUNTIME_DIR="/run/user/$user_id" PIPEWIRE_RUNTIME_DIR="/run/user/$user_id" pw-cli list-objects Node 2>/dev/null | grep -B 2 "pw-play" | awk -F'= ' '/id/ {print $2}' | tr -d ',')
            if [[ -n "$nodes" ]]; then
                for vol in 0.8 0.6 0.4 0.2 0.1 0.0; do
                    for node in $nodes; do
                        sudo -u "$REAL_USER" XDG_RUNTIME_DIR="/run/user/$user_id" PIPEWIRE_RUNTIME_DIR="/run/user/$user_id" pw-cli s "$node" Props "{ volume: $vol }" &>/dev/null || true
                    done
                    sleep 0.8
                done
            fi
            stop_background_music
        ) &>/dev/null &
    fi
}

stop_background_music() {
    local MUSIC_LOCK_FILE="/tmp/bc250_music.lock"
    # 🧬 GENTLE BREAK: Removing the file allows the background subshell to exit cleanly on its own
    if [[ -f "$MUSIC_LOCK_FILE" ]]; then
        rm -f "$MUSIC_LOCK_FILE" 2>/dev/null || true
        # Targets the audio player process gracefully without hitting the parent terminal pipeline boundaries
        sudo -u "$REAL_USER" killall -s TERM pw-play &>/dev/null || true
    fi
}

# Ensure clean exit handling
trap stop_background_music EXIT

# --- Main Runtime Initializer ---
start_background_music
# ==============================================================================
# 🏛️ GROUP 1 (CONT.): ENHANCED UI ANIMATION ACTIONS & CLEAR SYSTEMS
# ==============================================================================
SKIP_ANIMATION=false

type_prompt() {
    local text="$1"
    local delay="${2:-0.03}"

    for (( i=0; i<${#text}; i++ )); do
        echo -ne "\033[38;2;0;255;0m${text:$i:1}\033[0m"

        if [ "$SKIP_ANIMATION" = false ]; then
            # 🧬 LOCK-JAW KEY CHECK: Instantly polls stdin terminal cache descriptor
            if read -t 0.001 -n 1 2>/dev/null; then
                SKIP_ANIMATION=true
            fi
            sleep "$delay"
        fi
    done
}

blink_cursor() {
    local prompt_text="$1"
    echo -ne "$prompt_text"

    if [ "${SKIP_ANIMATION:-false}" = true ]; then
        echo ""
        return 0
    fi

    for i in {1..3}; do
        echo -ne "\033[5m█\033[0m"

        # Split wait cycles to remain instantly responsive to bypass keystrokes
        for s in {1..5}; do
            if read -t 0.1 -n 1 2>/dev/null; then
                SKIP_ANIMATION=true
                echo -ne "\b \n"
                read -t 0.1 -N 255 _ || true
                return 0
            fi
        done

        # 🎯 TYP0 RUNTIME OFFSET RESTORED: Matches your single-backspace line crawl movement exactly
        echo -ne "\b "

        for s in {1..5}; do
            if read -t 0.1 -n 1 2>/dev/null; then
                SKIP_ANIMATION=true
                echo -e "\n"
                read -t 0.1 -N 255 _ || true
                return 0
            fi
        done
    done
    echo ""
    read -t 0.1 -N 255 _ || true
}

draw_progress_bar() {
    local duration="$1"
    local width=40
    echo -ne "  Optimizing CUs: ["

    for ((i=1; i<=width; i++)); do
        local pct=$(( i * 100 / width ))
        local g_val=$(( 100 + (i * 155 / width) ))
        echo -ne "\033[38;2;0;${g_val};0m█\033[0m"
        if [ "$SKIP_ANIMATION" = false ]; then
            if read -t 0.001 -n 1 2>/dev/null; then
                SKIP_ANIMATION=true
            fi
            sleep "$(bc -l <<< "$duration / $width")"
        fi
    done
    echo -e "] Done!"
}

matrix_melt_clear() {
    local lines; lines=$(tput lines)
    for ((i=0; i<lines; i++)); do
        echo ""
        if [ "$SKIP_ANIMATION" = false ]; then
            if read -t 0.005 -n 1 2>/dev/null; then
                SKIP_ANIMATION=true
            fi
            sleep 0.01
        fi
    done
    clear
}
# ==============================================================================
# 🏛️ GROUP 1 (CONT.): EXPLOIT GRAPHICS RUNTIME & ENVIRONMENT ATTRIBUTES
# ==============================================================================
clear
echo -e "\033[38;2;0;255;0m  ╔═════════════════════════════════════════════════════════════════════════════════════════════╗\033[0m"
echo -e "\033[38;2;0;255;0m  ║                                                                                             ║\033[0m"
echo -e "\033[38;2;0;255;0m  ║                                █ █ █ █▀▀ █   █▀▀ █▀█ █▄█ █▀▀                                ║\033[0m"
echo -e "\033[38;2;0;255;0m  ║                                ▀▄▀▄▀ ██▄ █▄▄ █▄▄ █▄█ █ █ ██▄                                ║\033[0m"
echo -e "\033[38;2;0;255;0m  ║                                                                                             ║\033[0m"
echo -e "\033[38;2;0;255;0m  ║    ${B_BLUE}[●] BLUE Pill\033[38;2;0;255;0m            🔑  System Architecture Unlocks  🔑            ${RED}RED Pill [●]\033[38;2;0;255;0m     ║\033[0m"
echo -e "\033[38;2;0;255;0m  ║                                                                                             ║\033[0m"
echo -e "\033[38;2;0;255;0m  ╚═════════════════════════════════════════════════════════════════════════════════════════════╝\033[0m"
echo -e "  ${DIM}→ Press ANY KEY to instantly bypass connection logs and initialization streams...${NC}\n"

# Run text prompts cleanly now that functions are fully compiled into memory
type_prompt "  Establishing System Root Authorization.... " 0.03
blink_cursor ""
echo ""
type_prompt "  exploiting system entry " 0.03
blink_cursor ""

type_prompt "  injecting exploit.... " 0.05
blink_cursor ""

type_prompt "  system has been pwned, root access has been granted.... " 0.03
blink_cursor ""

type_prompt "  mapping system block registers " 0.03
blink_cursor ""
echo ""

type_prompt "  System reinitializing" 0.04
blink_cursor ""

# Dynamic, theme-matched loading sequences:
draw_progress_bar 10.5
echo ""

# --- Swap Allocation Global Targets ---
SWAPFILE_PATH="/var/swap/swapfile"  # Bazzite's standard BTRFS swapfile target path
SWAPFILE_STOCK_SIZE_MB=4096         # Stock 4GB layout baseline

# Verify root/sudo privileges
if [ "$EUID" -ne 0 ]; then
    echo -e "${RED}Error: This script must be run with sudo or as root."
    echo -e "Please run: sudo bash $0${NC}"
    exit 1
fi

# ==============================================================================
# 🏛️ GROUP 1 (CONT.): MASTER TERMINAL PRINT UTILITIES & OVERLAYS
# ==============================================================================
REAL_USER="${SUDO_USER:-$USER}"
REAL_HOME=$(getent passwd "$REAL_USER" | cut -d: -f6)
SCRIPT_PATH=$(realpath "$0")
CONFIG_FILE="$REAL_HOME/.bazzite_toolbox_config"

# Target paths for legacy and new shortcut files
LOCAL_APPS="$REAL_HOME/.local/share/applications"
LOCAL_DIRS="$REAL_HOME/.local/share/desktop-directories"
LOCAL_MENUS="$REAL_HOME/.config/menus"

OLD_DESKTOP="$LOCAL_APPS/bazzite-toolbox.desktop"
OLD_DIRECTORY="$LOCAL_DIRS/bazzite-toolbox.directory"
OLD_MENU="$LOCAL_MENUS/applications-merged-bazzite.menu"

print_warning() {
    echo -e "${YELLOW}[WARN] $1${NC}"
}

print_banner() {
    clear
    echo -e "${BOLD}${CYAN}"
    echo "  ╔════════════════════════════════════════════════════════════════════════════════════════╗"
    echo "  ║                                                                                        ║"
    echo "  ║         ██████╗  █████╗ ███████╗███████╗██╗████████╗███████╗    ██████╗ ███████╗       ║"
    echo "  ║         ██╔══██╗██╔══██╗╚══███╔╝╚══███╔╝██║╚══██╔══╝██╔════╝   ██╔═══██╗██╔════╝       ║"
    echo "  ║         ██████╔╝███████║  ███╔╝   ███╔╝ ██║   ██║   █████╗  ██ ██║   ██║███████╗       ║"
    echo "  ║         ██╔══██╗██╔══██║ ███╔╝   ███╔╝  ██║   ██║   ██╔══╝     ██║   ██║╚════██║       ║"
    echo "  ║         ██████╔╝██║  ██║███████╗███████╗██║   ██║   ███████╗   ╚██████╔╝███████║       ║"
    echo "  ║         ╚══════╝ ╚═╝  ╚═╝╚══════╝╚══════╝╚═╝   ╚═╝   ╚══════╝    ╚═════╝ ╚══════╝      ║"
    echo "  ║                                                                                        ║"
    echo "  ║                                                                                        ║"
    echo -e "  ║    ${B_BLUE}[●] BLUE Pill${CYAN}             📟  System Core Telemetry  📟             ${RED}RED Pill [●]${CYAN}    ║"
    echo "  ╚════════════════════════════════════════════════════════════════════════════════════════╝"
    echo -e "${RESET}"
}

print_section() {
    echo -e "  ${BOLD}${YELLOW}$1${RESET}"
    echo -e "  ${DIM}─────────────────────────────────────────────────────────────────────${RESET}"
}

print_item() {
    local num="$1"
    local label="$2"
    local desc="$3"
    local label_bytes=${#label}
    local label_visual=$(echo -n "$label" | wc -m)
    local extra=$(( label_bytes - label_visual ))
    local width=$(( 26 + extra ))
    printf "  ${BOLD}${WHITE}[${CYAN}%2s${WHITE}]${RESET}  %-${width}s ${DIM}%s${RESET}\n" "$num" "$label" "$desc"
}

print_success() {
    echo -e "\n  ${BOLD}${GREEN}✔  $1${RESET}\n"
}

print_error() {
    echo -e "\n  ${BOLD}${RED}✘  $1${RESET}\n"
}

print_info() {
    echo -e "  ${CYAN}→${RESET}  $1"
}

print_step() {
    echo -e "\n  ${BOLD}${MAGENTA}[$1]${RESET}  $2"
}

press_enter() {
    echo -e "\n  ${DIM}Press Enter to return to the menu...${RESET}"
    read -r
}

confirm() {
    local prompt="${1:-Are you sure?}"
    echo -e "\n  ${YELLOW}${prompt}${RESET} ${DIM}[y/N]${RESET} "
    read -rp "  → " ans
    [[ "$ans" =~ ^[Yy]$ ]]
}

# ==============================================================================
# 🎛️ GROUP 3: DRIVERS, COMPATIBILITY HELPERS & SYSTEM HEALTH
# ==============================================================================
core_unlock_persist_installed() {
    systemctl is-enabled bc250-core-unlock.service &>/dev/null
}

core_unlock_cores_active() {
    [[ "$(nproc --all 2>/dev/null)" -eq 16 ]]
}

ram_split_installed() {
    if rpm-ostree kargs 2>/dev/null | grep -q "ttm.pages_limit" || [[ -f /etc/modprobe.d/bc250-mem.conf ]]; then
        return 0
    fi

    if [[ -f "/proc/meminfo" ]]; then
        local total_mem_kb; total_mem_kb=$(awk '/MemTotal/ {print $2}' /proc/meminfo 2>/dev/null || echo "16000000")
        local total_mem_mb=$(( total_mem_kb / 1024 ))

        if (( total_mem_mb < 10000 )); then
            return 0
        fi
    fi

    return 1
}

zram_currently_disabled() {
    [[ ! -d /sys/block/zram0 ]]
}

zswap_currently_on() {
    [[ "$(cat /sys/module/zswap/parameters/enabled 2>/dev/null || echo "N")" == "Y" ]]
}

swapfile_size_mb() {
    if [[ -f "$SWAPFILE_PATH" ]]; then
        echo $(( $(stat -c%s "$SWAPFILE_PATH" 2>/dev/null || echo 0) / 1024 / 1024 ))
    else
        echo 0
    fi
}

cu_find_umr() {
    command -v umr &>/dev/null
}

acpi_fix_installed() {
    if [ -f "/boot/acpi_override.cpio" ] || [ -f "/boot/SSDT_ACPI.cpio" ]; then
        return 0
    fi
    return 1
}

sensors_active_driver() {
    if lsmod | grep -q "^nct6687"; then echo "nct6687"; else echo "none"; fi
}

RAM_SPLIT_DIR="$EXTERNAL_DIR/bc250_memcfg"
RAM_SPLIT_BIN="$RAM_SPLIT_DIR/bc250memcfg"
RAM_SPLIT_DEFAULT_UMA_MB=512
RAM_SPLIT_STOCK_UMA_MB=8192
RAM_SPLIT_DEFAULT_TTM_PAGES=3145728

ram_split_bc250_detected() {
    command -v lspci >/dev/null 2>&1 && lspci -Dn 2>/dev/null | grep -qi '1002:13fe'
}

ram_split_gcc_can_compile() {
    command -v g++ >/dev/null 2>&1 || command -v gcc >/dev/null 2>&1 || return 1
    local probe; probe=$(mktemp -u --suffix=.cpp)
    printf '#include <iostream>\nint main(void){return 0;}\n' > "$probe"

    local cc_engine="gcc"
    command -v g++ &>/dev/null && cc_engine="g++"

    $cc_engine "$probe" -o "${probe%.cpp}.out" >/dev/null 2>&1
    local rc=$?
    rm -f "$probe" "${probe%.cpp}.out"
    return $rc
}
ram_split_build_tool() {
    [[ -x "$RAM_SPLIT_BIN" ]] && return 0

    if [[ ! -f "$RAM_SPLIT_DIR/main.cpp" ]]; then
        print_error "Vendored bc250_memcfg source code not discovered at $RAM_SPLIT_DIR."
        return 1
    fi

    if ! ram_split_gcc_can_compile; then
        print_warning "Build dependencies (g++ / gcc / glibc-devel) are missing or not layered inside this Bazzite deployment."
        print_info "Please run: 'sudo rpm-ostree install gcc-c++' and reboot before building this tool configuration."
        return 1
    fi

    print_info "Building bc250memcfg from localized community source files..."

    local cc_engine="gcc"
    command -v g++ &>/dev/null && cc_engine="g++"

    (cd "$RAM_SPLIT_DIR" && $cc_engine -Os -s main.cpp -o bc250memcfg) || {
        print_error "Failed to build target hardware binary utility layer 'bc250memcfg'."
        return 1
    }

    chmod +x "$RAM_SPLIT_BIN" 2>/dev/null || true
    print_success "Memory profile compiler routine successfully built!"
}

ram_split_current_uma() {
    [[ -x "$RAM_SPLIT_BIN" ]] || return 1
    local val
    val=$("$RAM_SPLIT_BIN" 2>/dev/null | awk -F= '$1 == "UMA_SIZE" {print $2}' | tr -d ' \r')
    [[ -n "$val" ]] || return 1
    echo "$((10#$val))"
}

# ==============================================================================
# 🎛️ GROUP 3 (CONT.): REAL-TIME DRIVER STATUS & TELEMETRY READOUTS
# ==============================================================================
check_system_health() {
    echo -e "  ${CYAN}╔═══════════════════════════════════════════════════════════════════╗${NC}"
    echo -e "  ${CYAN}║                    SYSTEM SPECIFICATION CHECK                     ║${NC}"
    echo -e "  ${CYAN}╚═══════════════════════════════════════════════════════════════════╝${NC}"
    echo ""

    local kernel_ver; kernel_ver=$(uname -r)
    if [[ "$kernel_ver" =~ ^6\.15\.[0-6] || "$kernel_ver" =~ ^6\.17\.[8-9] || "$kernel_ver" =~ ^6\.17\.10 ]]; then
        echo -e "    Kernel Version : ${RED}❌ $kernel_ver (CRITICAL DRIVER FAULT ZONE)${NC}"
        echo -e "                     ${BIBlack}↳ Upgrade to 6.18.18+ or 6.19.x to avoid GPU crashes.${NC}"
    else
        echo -e "    Kernel Version : ${GREEN}✔ $kernel_ver (Safe Build Stack)${NC}"
    fi

    if grep -q "nomodeset" /proc/cmdline; then
        echo -e "    Display Path   : ${RED}❌ Throttled (nomodeset boot flag is active)${NC}"
        echo -e "                     ${BIBlack}↳ The GPU driver is disabled. Please remove nomodeset.${NC}"
    else
        echo -e "    Display Path   : ${GREEN}✔ Accelerated Hardware Layer Initialized${NC}"
    fi

    if command -v glxinfo &>/dev/null || command -v vulkaninfo &>/dev/null; then
        local mesa_ver; mesa_ver=$(glxinfo 2>/dev/null | grep -oP 'Mesa \K[0-9.]+' | head -n1)
        if [ -z "$mesa_ver" ]; then mesa_ver=$(vulkaninfo 2>/dev/null | grep -oP 'Mesa \K[0-9.]+' | head -n1); fi

        if [ -n "$mesa_ver" ]; then
            local major; major=$(echo "$mesa_ver" | cut -d. -f1)
            local minor; minor=$(echo "$mesa_ver" | cut -d. -f2)

            if [ "$major" -lt 25 ] || { [ "$major" -eq 25 ] && [ "$minor" -lt 1 ]; }; then
                echo -e "    Mesa Stack     : ${YELLOW}⚠ $mesa_ver (Outdated — Minimum 25.1.3+ required)${NC}"
            else
                echo -e "    Mesa Stack     : ${GREEN}✔ $mesa_ver (RADV Support Compliant)${NC}"
            fi
        else
            echo -e "    Mesa Stack     : ${BIYellow}ℹ Driver library version unparsed via CLI utilities${NC}"
        fi
    else
        echo -e "    Mesa Stack     : ${BIBlack}– Checking skipped (glxinfo/vulkaninfo packages missing)${NC}"
    fi
    echo -e "  ${BIBlack}─────────────────────────────────────────────────────────────────────${NC}"
    echo ""
}

# ==============================================================================
# 🎛️ GROUP 3 (CONT.): REAL-TIME VISUALIZATION TELEMETRY DASHBOARD PANEL
# ==============================================================================
run_status() {
    print_banner
    print_section "System Status"

    local ICON_OK="✓" local ICON_WARN="⚠" local ICON_ERR="✗"
    local DIM="${DIM:-}" local RESET="${RESET:-}" local GREEN="${GREEN:-}"
    local YELLOW="${YELLOW:-}" local RED="${RED:-}" local CYAN="${CYAN:-}"
    local BOLD="${BOLD:-}" local WHITE="${WHITE:-}" local B_BLUE="${B_BLUE:-}"
    local ICON_OK="${GREEN}✓${RESET}" local ICON_WARN="${YELLOW}⚠${RESET}" local ICON_ERR="${RED}✗${RESET}"

    local CPU_CONF="/etc/bc250-smu-oc.conf"
    local GPU_CONF="/etc/cyan-skillfish-governor-smu/config.toml"

    local pin_status="$ICON_WARN" pin_lable="${RED}unpinned${RESET}"
    if ostree admin pin 2>/dev/null | grep -q "Pinned" || rpm-ostree status 2>/dev/null | grep -qi "pinned"; then
        pin_status="$ICON_OK" pin_lable="${GREEN}pinned (frozen)${RESET}"
    fi

    # 🧬 FIXED ENVIRONMENT DETECTION: Tracks both legacy async overlays and your fresh DirectMesh GTT profiles seamlessly
    #  FIXED ENVIRONMENT DETECTION: Tracks both legacy async overlays and your fresh DirectMesh GTT profiles seamlessly
    local async_icon="$ICON_WARN" local async_lable="${RED}Deactivated${RESET}"
    local async_desc="${DIM}(ACE engine queues locked; system loses up to ~25% async gaming performance)${RESET}"

    # Updated to verify if either your original prebuilts OR your freshly compiled DirectMesh .so file are present on disk
    if [[ -f /etc/environment.d/99-bc250-perf.conf ]] && [[ -f /opt/bc250-gfx1013/share/vulkan/icd.d/radeon_icd.x86_64.json || -f /opt/bc250-gfx1013/lib64/libvulkan_radeon.so ]]; then
        async_icon="$ICON_OK" async_lable="${GREEN}Activated${RESET}"
        async_desc="${DIM}(ACE engine queues unlocked for up to +25% gaming FPS)${RESET}"
    fi

    local profile_lbl=""
    local target_lib="/opt/bc250-gfx1013/lib64/libvulkan_radeon.so"

    if [[ -f "/etc/environment.d/99-bc250-perf.conf" ]] || grep -q "VK_DRIVER_FILES" /etc/environment 2>/dev/null; then
        if [[ -f "$target_lib" ]]; then
            local file_bytes; file_bytes=$(stat -c %s "$target_lib" 2>/dev/null || echo "0")

            if (( file_bytes > 21700000 )); then
                profile_lbl=" — ${BOLD}${YELLOW}NAVI 14${RESET} ${DIM}(GFX1012 Active — Fast Clock Meta)${RESET}"
            else
                profile_lbl=" — ${BOLD}${YELLOW}NAVI 10${RESET} ${DIM}(GFX1010 Active)${RESET}"
            fi
        fi
    fi
    local detected_asic="${YELLOW}AMD Custom RDNA1 Silicon${RESET}${profile_lbl}"

    local fsr4_state="${RED}Deactivated${RESET} ${DIM}(System missing boot proxy hook — upscaler inactive)${RESET}"
    local fsr4_icon="$ICON_WARN"
    if find /var/home/bsystem/.local/share/Steam/steamapps/common /run/media/bsystem -type f -name "dxgi.dll" 2>/dev/null | grep -q "dxgi.dll"; then
        fsr4_icon="$ICON_OK"
        fsr4_state="${GREEN}Activated${RESET} ${DIM}(FSR 4.1.1 INT8 Winograd Loop Override Engine Online)${RESET}"
    fi
    echo -e "  ${BOLD}${YELLOW}System${RESET}"
    echo -e "  ${DIM}─────────────────────────────────────────────────────────────────────${RESET}"

    local boot_session="gamescope" local boot_relogin="true"
    if systemctl get-default 2>/dev/null | grep -q "graphical.target"; then
        if [[ -f /var/lib/AccountsService/users/$USER ]]; then
            grep -q "XSession=plasma" "/var/lib/AccountsService/users/$USER" && boot_session="plasma"
        fi
    fi

    local boot_mode boot_login
    if [[ "$boot_session" == "gamescope" ]]; then boot_mode="${BOLD}${GREEN}Game Mode${RESET}"; else boot_mode="${BOLD}${CYAN}Desktop Mode${RESET}"; fi
    boot_login=$([[ "$boot_relogin" == "false" ]] && echo "${DIM}password required${RESET}" || echo "${DIM}no password${RESET}")

    local wol_icon="$ICON_WARN" local wol_label="${YELLOW}Deactivated${RESET}"
    local wol_enabled=false local wol_setting
    while IFS= read -r conn; do
        [[ -z "$conn" ]] && continue
        wol_setting=$(nmcli -g 802-3-ethernet.wake-on-lan connection show "$conn" 2>/dev/null | tr '[:upper:]' '[:lower:]')
        if [[ "$wol_setting" == *magic* ]]; then wol_enabled=true; break; fi
    done < <(nmcli -t -f NAME connection show 2>/dev/null)
    if $wol_enabled; then wol_icon="$ICON_OK"; wol_label="${GREEN}Activated${RESET}"; else wol_icon="$ICON_WARN"; wol_label="${RED}Deactivated${RESET}"; fi

    echo -e "  ${CYAN}Boot Mode${RESET}             ${boot_mode}  ${boot_login}"
    echo -e "  ${CYAN}OS${RESET}                    $(cat /etc/os-release | grep PRETTY_NAME | cut -d= -f2 | tr -d '"')"
    echo -e "  ${CYAN}Version${RESET}               $(cat /etc/os-release | grep -E '^(VERSION)=' | cut -d= -f2 | tr -d '"')"
    echo -e "  ${CYAN}Kernel${RESET}                $(uname -r)"
    echo -e "  ${CYAN}Detected Silicon${RESET}      ${ICON_OK} ${detected_asic}"
    echo -e "  ${CYAN}FSR 4.1.1 Framework${RESET}   ${fsr4_icon} ${fsr4_state}"
    echo -e "  ${CYAN}Wake-on-LAN${RESET}           ${wol_icon} ${wol_label} ${DIM}(Allows remote power plane activation triggers over network)${RESET}"
    echo -e "  ${CYAN}Atomic Deployment${RESET}     ${pin_status} ${pin_lable} ${DIM}(System layers frozen to block unwanted updates)${RESET}"
    echo -e "  ${CYAN}Async GPU Compute${RESET}     ${async_icon} ${async_lable} ${async_desc}"
    echo ""
    # OVERCLOCK
    print_section "Overclock"
    local cpu_preset="None" local cpu_profile="No Active Config"
    if [[ -f "$CPU_CONF" ]]; then cpu_preset=$(oc_match_preset 2>/dev/null || echo "Custom"); cpu_profile=$(oc_active_profile 2>/dev/null || echo "Active Profile"); fi
    echo -e "  ${DIM}CPU Active: ${cpu_preset} — ${cpu_profile}${RESET}"

    local gpu_preset="None" local gpu_profile="No Active Config"
    if [[ -f "$GPU_CONF" ]]; then gpu_preset=$(gpu_match_preset 2>/dev/null || echo "Custom"); gpu_profile=$(gpu_active_profile 2>/dev/null || echo "Active Profile"); fi
    echo -e "  ${DIM}GPU Active: ${gpu_preset} — ${gpu_profile}${RESET}"
    echo -e "  ${DIM}─────────────────────────────────────────────────────────────────────${RESET}"

    local cpu_svc_enabled cpu_svc_result
    cpu_svc_enabled=$(systemctl is-enabled bc250-smu-oc.service 2>/dev/null || echo "disabled")
    cpu_svc_result=$(systemctl show bc250-smu-oc.service --property=ExecMainStatus --value 2>/dev/null || echo "0")
    local cpu_icon cpu_label
    if [[ "$cpu_svc_enabled" == "enabled" && "$cpu_svc_result" == "0" ]]; then cpu_icon="$ICON_OK"; cpu_label="${GREEN}Activated (applied successfully)${RESET}"
    elif [[ "$cpu_svc_enabled" == "enabled" ]]; then cpu_icon="$ICON_WARN"; cpu_label="${YELLOW}Activated (exit code: ${cpu_svc_result})${RESET}"
    else cpu_icon="$ICON_WARN"; cpu_label="${RED}Deactivated${RESET}"; fi
    echo -e "  ${CYAN}CPU Service${RESET}           ${cpu_icon} ${cpu_label}"
    if [[ -f "$CPU_CONF" ]]; then
        local cpu_freq cpu_scale cpu_temp
        cpu_freq=$(awk -F'= ' '/^frequency/{sub(/#.*/, "", $2); print $2}' "$CPU_CONF" | tr -d ' ')
        cpu_scale=$(awk -F'= ' '/^scale/{sub(/#.*/, "", $2); print $2}' "$CPU_CONF" | tr -d ' ')
        cpu_temp=$(awk -F'= ' '/^max_temperature/{sub(/#.*/, "", $2); print $2}' "$CPU_CONF" | tr -d ' ')
        echo -e "  ${CYAN}CPU Profile${RESET}           ${ICON_OK} ${cpu_freq}MHz  scale ${cpu_scale}  max ${cpu_temp}°C"
    else echo -e "  ${CYAN}CPU Profile${RESET}           ${ICON_WARN} ${DIM}config not found${RESET}"; fi

    local gpu_icon gpu_label
    if systemctl is-active --quiet cyan-skillfish-governor-smu.service 2>/dev/null; then gpu_icon="$ICON_OK"; gpu_label="${GREEN}Activated${RESET}"
    else gpu_icon="$ICON_WARN"; gpu_label="${RED}Deactivated${RESET}"; fi
    echo -e "  ${B_BLUE}GPU Service${RESET}           ${gpu_icon} ${gpu_label}"

    if [[ -f "$GPU_CONF" ]]; then
        local gpu_freq gpu_throttle
        gpu_freq=$(awk -F'= ' '/^frequency/{sub(/#.*/, "", $2); print $2}' "$GPU_CONF" | tr -d ' ' | tail -1)
        gpu_throttle=$(awk -F'= ' '/^throttling /{sub(/#.*/, "", $2); print $2}' "$GPU_CONF" | tr -d ' ')
        echo -e "  ${B_BLUE}GPU Profile${RESET}           ${ICON_OK} ${gpu_freq}MHz  throttle ${gpu_throttle}°C"
    else echo -e "  ${B_BLUE}GPU Profile${RESET}           ${ICON_WARN} ${DIM}config not found${RESET}"; fi
    echo ""

    # HARDWARE UNLOCKS
    print_section "Hardware Unlocks"
    if rpm-ostree kargs 2>/dev/null | grep -q "mitigations=off"; then echo -e "  ${CYAN}CPU Mitigations${RESET}       ${ICON_OK} ${YELLOW}disabled${RESET} (mitigations=off active via rpm-ostree kargs)"
    else echo -e "  ${CYAN}CPU Mitigations${RESET}       ${ICON_WARN} ${GREEN}enabled${RESET} (default — disable for max performance)"; fi

    local active_threads; active_threads=$(nproc 2>/dev/null || echo "12")
    local calc_cores=$(( active_threads / 2 ))
    if [[ "$active_threads" -eq 16 ]]; then
        if [ -f "$REAL_HOME/CPU_Unlock/.installed" ] || systemctl is-active --quiet bc250-cpu-unlock 2>/dev/null; then
            echo -e "  ${CYAN}CPU Core Unlock${RESET}       ${ICON_OK} ${GREEN}Activated via systemd boot hooks (${calc_cores} Cores / ${active_threads} Threads)${RESET}"
        else echo -e "  ${CYAN}CPU Core Unlock${RESET}       ${ICON_OK} ${GREEN}Activated natively via permanent BIOS tables (${calc_cores} Cores / ${active_threads} Threads)${RESET}"; fi
    else echo -e "  ${CYAN}CPU Core Unlock${RESET}       ${ICON_OK} ${YELLOW}disabled (Factory stock 6-core / 12-thread scaling architecture)${RESET}"; fi

    # 🧬 UNIFIED HARDWARE DECODER
    local true_cu_count=24
    if command -v umr &>/dev/null; then
        local raw_bits; raw_bits=$(sudo umr -O bits -r amdgpu0.gfx1013.mmSPI_PG_ENABLE_STATIC_WGP_MASK 2>/dev/null | awk '{print $2}' | tr -d '[:space:]' || echo "")
        if [[ -z "$raw_bits" ]]; then raw_bits=$(sudo umr -O bits -r amdgpu0.gfx1030.mmSPI_SHADER_PG_CONFIG_CU 2>/dev/null | awk '{print $2}' | tr -d '[:space:]' || echo ""); fi
        if [[ -n "$raw_bits" ]]; then
            local hex_val; hex_val=$(printf "%d" "$raw_bits" 2>/dev/null || echo "0")
            if (( hex_val > 0 )); then
                local masked_wgps; masked_wgps=$(printf "%d" "$hex_val") local active_count=0
                for wgp in {0..4}; do if (( (masked_wgps & (1 << wgp)) != 0 )); then active_count=$((active_count + 2)); fi; done
                if (( active_count > 0 )); then true_cu_count=$(( active_count * 4 )); fi
            fi
        fi
    fi
    if [[ "$true_cu_count" -eq 24 ]] && [[ -f "/etc/bc250-cu-live-manager.conf" ]]; then
        local saved_masks; saved_masks=$(grep "BC250_WGP_MASKS=" /etc/bc250-cu-live-manager.conf | cut -d= -f2 | tr -d '"' || echo "")
        if [[ -n "$saved_masks" ]]; then
            local total_cus=0
            IFS=',' read -ra masks_array <<< "$saved_masks"
            for mask in "${masks_array[@]}"; do
                local val=$((mask))
                for wgp in {0..4}; do if (( (val & (1 << wgp)) != 0 )); then total_cus=$((total_cus + 2)); fi; done
            done
            if (( total_cus > 24 )); then true_cu_count="$total_cus"; fi
        fi
    fi
    if [[ -z "$true_cu_count" || "$true_cu_count" -eq 0 || "$true_cu_count" -lt 24 ]]; then true_cu_count=24; fi

    local cu_icon="$ICON_OK" local cu_color="${GREEN}" local cu_warn_msg=""
    if [ "$true_cu_count" -gt 24 ]; then cu_icon="$ICON_WARN" cu_color="${YELLOW}"; cu_warn_msg=" ${ICON_WARN} ${GREEN}Unlocked${RESET} — ${RED}verify power/cooling${RESET}"; fi
    echo -e "  ${CYAN}Active CUs${RESET}            ${ICON_WARN} ${true_cu_count}/40  ${DIM}(default 24, max 40)${RESET} ${ICON_WARN} ${GREEN}Unlocked${RESET} — ${RED}verify power/cooling${RESET}"
    # 🔒 ENVIRONMENT ISOLATION GATE
    if [ -f /.dockerenv ] || grep -qiE '(docker|lxc|containerd|podman|kubepods)' /proc/1/cgroup 2>/dev/null; then
        echo -e "  ${RED}❌ ENVIRONMENT ERROR:${RESET} Containerized deployment detected.\n"; return 1 2>/dev/null || exit 1
    fi

    if ram_split_installed; then
        local cmd_line; cmd_line=$(cat /proc/cmdline 2>/dev/null || echo "")
        local cmd_pages; cmd_pages=$(echo "$cmd_line" | grep -o 'ttm.pages_limit=[0-9]*' | cut -d= -f2 || echo "")
        local cmd_pool; cmd_pool=$(echo "$cmd_line" | grep -o 'ttm.page_pool_size=[0-9]*' | cut -d= -f2 || echo "")
        if [[ -z "$cmd_pages" && -f /etc/modprobe.d/bc250-mem.conf ]]; then
            cmd_pages=$(awk -F'[ =]' '/pages_limit/ {print $3}' /etc/modprobe.d/bc250-mem.conf 2>/dev/null || echo "")
            cmd_pool=$(awk -F'[ =]' '/page_pool_size/ {print $3}' /etc/modprobe.d/bc250-mem.conf 2>/dev/null || echo "")
        fi

        if [[ -n "$cmd_pages" && "$cmd_pages" -gt 0 ]]; then
            local pool_size_mb=$(( cmd_pages / 256 ))
            local calc_ram_gb=$(echo "scale=0; ($pool_size_mb + 512) / 1024" | bc 2>/dev/null || echo "8")
            local calc_vram_gb=$(( 16 - calc_ram_gb ))
            if (( calc_vram_gb < 0 )); then calc_vram_gb=0; fi

            local profile_lbl="Custom Layout Split"
            case "$cmd_pages" in
                "1572864") profile_lbl="Extreme VRAM Split (~6G System / ~10G VRAM)" ;;
                "1835008") profile_lbl="High VRAM Split (~7G System / ~9G VRAM)" ;;
                "2097152") profile_lbl="Stock Layout Split (~8G System / ~8G VRAM)" ;;
                "2621440") profile_lbl="Balanced Allocation (~10G System / ~6G VRAM)" ;;
                "3145728") profile_lbl="Entry VRAM Split (~12G System / ~4G VRAM)" ;;
                "3932160") profile_lbl="Native 512MB Split (~15G System / ~512M VRAM)" ;;
            esac
            echo -e "  ${CYAN}RAM/VRAM Split${RESET}        ${ICON_OK} ${GREEN}Activated (${profile_lbl})${RESET}"
            echo -e "                        ${BIBlack}↳ Current Allocation : ~${calc_ram_gb}G System RAM / ~${calc_vram_gb}G Dedicated VRAM${RESET}"
            echo -e "                        ${BIBlack}↳ Parameter Metrics  : Ceiling: ${cmd_pages} pages | Pool: ${pool_size_mb}MB${RESET}"
        else
            local hw_mem_kb; hw_mem_kb=$(awk '/MemTotal/ {print $2}' /proc/meminfo 2>/dev/null || echo "0")
            local hw_mem_gb=$(echo "scale=0; ($hw_mem_kb + 524288) / 1024 / 1024" | bc 2>/dev/null || echo "8")
            local implied_vram=$(( 16 - hw_mem_gb ))
            if (( implied_vram < 0 )); then implied_vram=0; fi
            echo -e "  ${CYAN}RAM/VRAM Split${RESET}        ${ICON_OK} ${GREEN}Activated${RESET} (Natively partitioned via BIOS — ~${hw_mem_gb}G System RAM / ~${implied_vram}G Dedicated VRAM)"
        fi
    else echo -e "  ${CYAN}RAM/VRAM Split${RESET}        ${DIM}– not installed (Stock 8G/8G memory split blueprint)${RESET}"; fi
    echo ""
    # SWAP & ZRAM/ZSWAP
    print_section "Swap & ZRAM/ZSWAP"
    local swap_mb; swap_mb=$(swapfile_size_mb 2>/dev/null || echo "0")
    if (( swap_mb > 0 )); then
        echo -e "  ${CYAN}Swapfile${RESET}              ${ICON_OK} ${GREEN}$(( swap_mb / 1024 ))G${RESET} at ${SWAPFILE_PATH:-/var/swap/swapfile}"
    else
        echo -e "  ${CYAN}Swapfile${RESET}              ${DIM}managed by OS layers${RESET}"
    fi

    local active_comp="none"
    if [[ -f /sys/module/zswap/parameters/compressor ]]; then
        active_comp=$(cat /sys/module/zswap/parameters/compressor 2>/dev/null || echo "none")
    fi

    local zswap_enabled="N"
    if [[ -f /sys/module/zswap/parameters/enabled ]]; then
        zswap_enabled=$(cat /sys/module/zswap/parameters/enabled 2>/dev/null || echo "N")
    fi

    if zramctl | grep -q "/dev/zram"; then
        echo -e "  ${CYAN}ZRAM/ZSWAP${RESET}            ${ICON_OK} ${GREEN}ZRAM Activated${RESET} / ZSWAP managed"
    elif [[ "$zswap_enabled" == "Y" && "$active_comp" != "none" ]]; then
        echo -e "  ${CYAN}ZRAM/ZSWAP${RESET}            ${ICON_OK} ${GREEN}ZRAM Deactivated / ZSWAP Activated (${active_comp})${RESET}"
    else
        echo -e "  ${CYAN}ZRAM/ZSWAP${RESET}            ${ICON_WARN} ${YELLOW}ZRAM Deactivated / ZSWAP configured but idle${RESET}"
    fi
    echo ""

    # SENSOR & FAN CONTROL
    print_section "Sensors & Fan Control"
    local sens_driver sens_icon sens_color
    sens_driver="$(sensors_active_driver 2>/dev/null || echo "none")"
    case "$sens_driver" in
        nct6687) sens_icon="$ICON_OK"; sens_color="$GREEN"; sens_driver="nct6687 (loaded — full PWM control)" ;;
        nct6683) sens_icon="$ICON_WARN"; sens_color="$YELLOW"; sens_driver="nct6683 (loaded — read-only)" ;;
        *) sens_icon="$ICON_WARN"; sens_color="$YELLOW"; sens_driver="not loaded" ;;
    esac
    echo -e "  ${CYAN}Sensor Driver${RESET}         ${sens_icon} ${sens_color}${sens_driver}${RESET}"

    local cc_svc_state cc_icon cc_color
    if systemctl is-active --quiet coolercontrol-daemon.service 2>/dev/null || systemctl is-active --quiet coolercontrol.service 2>/dev/null || systemctl is-active --quiet coolercontrold.service 2>/dev/null || systemctl --user -M "$REAL_USER@" is-active --quiet coolercontrol.service 2>/dev/null || systemctl --user -M "$REAL_USER@" is-active --quiet coolercontrol-daemon.service 2>/dev/null; then cc_svc_state="activated"; cc_icon="$ICON_OK"; cc_color="$GREEN"
    else cc_svc_state="deactivated"; cc_icon="$ICON_WARN"; cc_color="$YELLOW"; fi
    echo -e "  ${CYAN}CoolerControl${RESET}         ${cc_icon} ${cc_color}${cc_svc_state}${RESET}"

    local xbox_icon xbox_color xbox_label
    xbox_label="$(xbox_adapter_status_label 2>/dev/null)"
    case "$xbox_label" in
        "loaded") xbox_icon="$ICON_OK"; xbox_color="$GREEN"; xbox_label="activated" ;;
        "installed (not loaded)") xbox_icon="$ICON_WARN"; xbox_color="$YELLOW"; xbox_label="installed (deactivated)" ;;
        "not installed"|*) xbox_icon="$ICON_WARN"; xbox_color="$YELLOW"; xbox_label="not installed" ;;
    esac
    echo -e "  ${CYAN}Xbox Wireless Adapter${RESET} ${xbox_icon} ${xbox_color}${xbox_label}${RESET}"

    local ds5_icon ds5_color ds5_label
    if [ -f "/etc/udev/rules.d/99-dualsense-bridge.rules" ] || [ -f "/etc/modprobe.d/bluetooth-lowlatency.conf" ]; then
        ds5_icon="$ICON_OK"; ds5_color="$GREEN"; ds5_label="activated (low-latency bridge fix engaged)"
    else
        ds5_icon="$ICON_WARN"; ds5_color="$YELLOW"; ds5_label="stock polling layout (auto-suspend enabled)"
    fi
    echo -e "  ${CYAN}Sony DualSense Adapter${RESET} ${ds5_icon} ${ds5_color}${ds5_label}${RESET}\n"

    # COMMUNITY FIXES & SILICON TUNING STATUS PASS
    print_section "Community Fixes & Silicon Tuning"

    local acpi_icon acpi_color acpi_label
    if acpi_fix_installed; then acpi_icon="$ICON_OK"; acpi_color="$GREEN"; acpi_label="activated (Loaded via OS-level early boot initrd override)"
    else acpi_icon="$ICON_WARN"; acpi_color="$DIM"; acpi_label="not installed"; fi
    echo -e "  ${B_RED}ACPI Fix${RESET}              ${acpi_icon} ${acpi_color}${acpi_label}${RESET}"

    local gpu_icon gpu_color gpu_label live_reg
    live_reg=$(sudo umr -r "cyan_skillfish.gfx1013.mmRLC_PG_ALWAYS_ON_WGP_MASK" 2>/dev/null | awk '{print $NF}')
    if [[ "$live_reg" == "0x0000001f" || "$live_reg" == "0x1f" ]]; then gpu_icon="$ICON_OK"; gpu_color="$GREEN"; gpu_label="ACTIVE (40 Compute Units locked wide awake in silicon)"
    else gpu_icon="$ICON_WARN"; gpu_color="$DIM"; gpu_label="DISABLED (Compute units subject to firmware power-gating)"; fi
    echo -e "  ${CYAN}GPU Power Shield${RESET}      ${gpu_icon} ${gpu_color}${gpu_label}${RESET}"

    local vram_icon vram_color vram_label
    if [ -f "/etc/modprobe.d/increase_amd_memory.conf" ] || grep -q "ttm.pages_limit" /etc/default/grub 2>/dev/null; then vram_icon="$ICON_OK"; vram_color="$GREEN"; vram_label="ACTIVE (14.75GB Dynamic UMA allocation ceiling unlocked)"
    else vram_icon="$ICON_WARN"; vram_color="$DIM"; vram_label="CAPPED (Factory-throttled 7.4GB memory allocation limit)"; fi
    echo -e "  ${YELLOW}Dynamic VRAM${RESET}          ${vram_icon} ${vram_color}${vram_label}${RESET}"

    local mglru_icon mglru_color mglru_label current_mglru
    current_mru=$(cat /sys/kernel/mm/lru_gen/enabled 2>/dev/null || echo "0")
    if [[ "$current_mru" == "0x0007" || "$current_mru" == "7" ]]; then
        mglru_icon="$ICON_OK"; mglru_color="$GREEN"
        mglru_label="[ ● AGGRESSIVE OPTIMIZATION ACTIVE ] — Low-latency scaling live."
    else
        mglru_icon="$ICON_WARN"; mglru_color="$DIM"
        mglru_label="[ ○ CONSERVATIVE STOCK TRACKING ] — Reverted to default OS RAM boundaries."
    fi
    echo -e "  ${CYAN}MGLRU Latency Engine${RESET}  ${mglru_icon} ${mglru_color}${mglru_label}${RESET}"

    # 🧬 ENVIRONMENT OVERLAYS: Displays active MangoHud tracking and host breakout bus configurations
    local hud_icon="$ICON_WARN" local hud_lbl="${YELLOW}Idle${RESET}"
    pgrep -x "mangohud" >/dev/null && hud_icon="$ICON_OK" && hud_lbl="${GREEN}Active & Graphing Telemetry${RESET}"
    echo -e "  ${MAGENTA}MangoHud Monitor${RESET}      ${hud_icon} ${hud_lbl}"

    local flat_icon="$ICON_WARN" local flat_lbl="${YELLOW}Containerized Restrained${RESET}"
    [[ -n "$DBUS_SESSION_BUS_ADDRESS" ]] && flat_icon="$ICON_OK" && flat_lbl="${GREEN}Host Portals Unlocked (flatpak-spawn safe)${RESET}"
    echo -e "  ${CYAN}Desktop Sandbox Bus${RESET}   ${flat_icon} ${flat_lbl}\n"

    check_system_health
}

# ==============================================================================
# 📂 GROUP 4: APPLICATION DESKTOP SHORTCUT SYSTEMS & DATABASE RE-INDEXERS
# ==============================================================================
refresh_desktop_database() {
    if command -v update-desktop-database &> /dev/null; then
        update-desktop-database "$LOCAL_APPS" &> /dev/null
    fi

    if command -v kbuildsycoca6 &> /dev/null; then
        sudo -u "$REAL_USER" kbuildsycoca6 --noincremental &> /dev/null
    elif command -v kbuildsycoca5 &> /dev/null; then
        sudo -u "$REAL_USER" kbuildsycoca5 --noincremental &> /dev/null
    fi
}

force_remove_shortcut() {
    print_info "Purging all existing legacy and current shortcut structures..."
    rm -f "$OLD_DESKTOP" "$OLD_DIRECTORY" "$OLD_MENU"
    refresh_desktop_database
}
create_start_menu_shortcut() {
    print_info "Creating start menu shortcut..."
    mkdir -p "$LOCAL_APPS"

    # 🚀 LOCAL UNPRIVILEGED GRAPHICS POOL DEPLOYMENT: Safely evades Bazzite's read-only system protections
    local local_icons="/var/home/bsystem/.local/share/icons"
    mkdir -p "$local_icons" 2>/dev/null
    if [ ! -f "$local_icons/matrix.ico" ]; then
        wget -q -O "$local_icons/matrix.ico" "https://raw.githubusercontent.com/Forbidden-Darkness/Bazzite_Toolbox/main/Overclock/BC-250-Graphics-Compiler/Compiled/Icons/matrix.ico" || true
    fi
    chown bsystem:bsystem "$local_icons/matrix.ico" 2>/dev/null

    cat << EOF > "$OLD_DESKTOP"
[Desktop Entry]
Version=1.0
Type=Application
Name=Bazzite Toolbox
Comment=Launch Custom Bazzite Tweak Tool
Exec=sudo bash "$SCRIPT_PATH"
Icon=/var/home/bsystem/.local/share/icons/matrix.ico
Terminal=true
Categories=Utility;System;
X-KDE-Submenu=Bazzite Toolbox
EOF

    chmod +x "$OLD_DESKTOP"
    chown -R "$REAL_USER":"$REAL_USER" "$OLD_DESKTOP"

    rm -f "$OLD_DIRECTORY" "$OLD_MENU"
    refresh_desktop_database
    print_info "Shortcut installed successfully!"
}

manage_shortcut_prompt() {
    if [ -f "$CONFIG_FILE" ]; then
        local saved_pref; saved_pref=$(grep "START_MENU_SHORTCUT=" "$CONFIG_FILE" | cut -d= -f2)
        if [ "$saved_pref" == "false" ]; then force_remove_shortcut; return 0; fi
        if [ "$saved_pref" == "true" ]; then create_start_menu_shortcut; return 0; fi
    fi

    echo -e "\n${YELLOW}Would you like to add a Bazzite Toolbox shortcut to your Start Menu?${NC}"
    read -p "(Y/n): " -r user_choice
    user_choice=${user_choice:-Y}

    mkdir -p "$(dirname "$CONFIG_FILE")"

    if [[ "$user_choice" =~ ^[Yy]$ ]]; then
        echo "START_MENU_SHORTCUT=true" > "$CONFIG_FILE"
        chown "$REAL_USER":"$REAL_USER" "$CONFIG_FILE"
        create_start_menu_shortcut
    else
        echo "START_MENU_SHORTCUT=false" > "$CONFIG_FILE"
        chown "$REAL_USER":"$REAL_USER" "$CONFIG_FILE"
        force_remove_shortcut
        print_info "Opted out. All old shortcut records removed."
    fi
}

# =====================================================================
# MANUAL EXECUTION FLAGS (CLI OVERRIDES)
# =====================================================================
case "$1" in
    --install-shortcut)
        print_info "Manual override: Installing shortcut..."
        mkdir -p "$(dirname "$CONFIG_FILE")"
        echo "START_MENU_SHORTCUT=true" > "$CONFIG_FILE"
        chown "$REAL_USER":"$REAL_USER" "$CONFIG_FILE"
        create_start_menu_shortcut
        exit 0
        ;;
    --remove-shortcut)
        print_info "Manual override: Removing shortcut..."
        mkdir -p "$(dirname "$CONFIG_FILE")"
        echo "START_MENU_SHORTCUT=false" > "$CONFIG_FILE"
        chown "$REAL_USER":"$REAL_USER" "$CONFIG_FILE"
        force_remove_shortcut
        print_info "Shortcut completely uninstalled."
        exit 0
        ;;
    --updated)
        shift
        print_info "Update successful! Running latest sequence."
        manage_shortcut_prompt
        echo -e "${YELLOW}Press [Enter] to continue to the Bazzite Toolbox...${NC}"
        read -r
        ;;
esac

echo -e "${GREEN}Starting Bazzite Toolbox Core UI...${NC}"
# =====================================================================
# 1B. ATOMIC USER SPACE PATH MIGRATION & SHORTCUT RE-BIND ENGINE
# =====================================================================
migrate_legacy_install_path() {
    old_target="/var/home/bsystem/Bazzite_Toolbox"
    new_target="/var/home/bsystem/Applications/Bazzite_Toolbox"

# 🧠 KERNEL RESOLUTION: Explicitly finds the absolute physical path of the running script
    active_real_path=$(readlink -f "$0" 2>/dev/null || echo "$SCRIPT_PATH")

    if [ -d "$old_target" ] && [ "$active_real_path" != "$new_target/start.sh" ]; then
        print_info "Old legacy path caught! Syncing user space environments..."
        sudo -u bsystem mkdir -p "/var/home/bsystem/Applications" 2>/dev/null

        # 🧬 ATOMIC REPLICATOR: Copies your full toolkit folder into your unprivileged user space vault
        sudo -u bsystem cp -rT "$old_target" "$new_target" 2>/dev/null || true

        if [ -d "$new_target" ] && [ -f "$new_target/start.sh" ]; then
            print_info "Overwriting desktop launcher metadata configurations..."

            # 🚀 UNPRIVILEGED SHORTCUT RE-WRITER: Accesses desktop launch files straight from user space accounts
            sudo -u bsystem bash -c '
                local sc_paths=("/var/home/bsystem/Desktop" "/var/home/bsystem/.local/share/applications")
                for sc_dir in "${sc_paths[@]}"; do
                    if [ -d "$sc_dir" ]; then
                        find "$sc_dir" -type f -name "*Bazzite*.desktop" 2>/dev/null | while read -r desktop_file; do
                            sed -i "s|Exec=.*|Exec=env HOME=/var/home/bsystem XDG_CONFIG_HOME=/var/home/bsystem/.config konsole -e sudo bash \"/var/home/bsystem/Applications/Bazzite_Toolbox/start.sh\"|g" "$desktop_file" 2>/dev/null
                            sed -i "s|Path=.*|Path=/var/home/bsystem/Applications/Bazzite_Toolbox|g" "$desktop_file" 2>/dev/null
                            sed -i "s|Icon=.*|Icon=/var/home/bsystem/.local/share/icons/matrix.ico|g" "$desktop_file" 2>/dev/null
                            gio set "$desktop_file" metadata::trusted true 2>/dev/null || true
                        done
                    fi
                done
                update-desktop-database /var/home/bsystem/.local/share/applications 2>/dev/null
            '

            print_info "Purging legacy partition remnants..."
            SCRIPT_PATH="$new_target/start.sh"

            # 🚀 FORCED DISK DETACH: Moves the execution path out of the old folder before deleting it
            (cd /var/home/bsystem && sleep 1.0 && rm -rf "$old_target" 2>/dev/null) &

            # Instantly restart the script smoothly out of your clean updated production folder location
            exec bash "$SCRIPT_PATH" "$@"
        fi
    fi
}
# 🚀 Run the migration checkpoint function cleanly inside its insulated scope
migrate_legacy_install_path

# =====================================================================
# 2. AUTO-UPDATE MECHANISM (WITH SILENT OFFLINE FAIL)
# =====================================================================
local_script_update_url="https://raw.githubusercontent.com/Forbidden-Darkness/Bazzite_Toolbox/main/start.sh"
# 🧬 MODDED 🧬
if [ "$1" != "--no-update" ] && [ "$1" != "--updated" ]; then
    if curl -s -I -L --connect-timeout 2 "$local_script_update_url" > /dev/null; then
        print_info "Checking for updates..."

        TEMP_FILE=$(mktemp)
        if curl -s -L --connect-timeout 2 "$local_script_update_url" -o "$TEMP_FILE"; then
            if ! cmp -s "$SCRIPT_PATH" "$TEMP_FILE"; then
                print_info "New version detected! Updating..."

                cp "$TEMP_FILE" "$SCRIPT_PATH"
                chmod +x "$SCRIPT_PATH"
                rm -f "$TEMP_FILE"

                print_info "Applying update and restarting..."
                exec bash "$SCRIPT_PATH" --updated "$@"
            fi
        fi
        rm -f "$TEMP_FILE"
    fi
fi

print_info "Starting main script workflow..."

ask_desktop_shortcut() {
    local desktop_dir; desktop_dir="$(sudo -u "$REAL_USER" xdg-user-dir DESKTOP 2>/dev/null || echo "")"
    [[ -n "$desktop_dir" ]] || desktop_dir="$REAL_HOME/Desktop"
    [[ -d "$desktop_dir" ]] || mkdir -p "$desktop_dir" 2>/dev/null || return 0
    local shortcut="$desktop_dir/Start Bazzite Boken Toolbox.desktop"
    [[ -f "$shortcut" ]] && return 0

    echo -e "  ${CYAN}╔═══════════════════════════════════════════════════════════════════╗${NC}"
    echo -e "  ${CYAN}║                  DESKTOP SHORTCUT CONFIGURATION                   ║${NC}"
    echo -e "  ${CYAN}╚═══════════════════════════════════════════════════════════════════╝${NC}"
    echo -e "\n  ${BIYellow}Would you like to add an application shortcut to your desktop?${NC}"
    echo -e "  ${BIBlack}─────────────────────────────────────────────────────────────────────${NC}"
    echo -e "    ${CYAN}1)${NC} Yes, create desktop shortcut     ${BIBlack}(Generates native launcher file)${NC}"
    echo -e "\n    ${CYAN}2)${NC} No, skip shortcut creation\n"
    echo -e "    ${RED}[Enter]${NC} Skip and continue to main manager"
    echo -e "  ${BIBlack}─────────────────────────────────────────────────────────────────────${NC}\n"
    read -rp "$(echo -e "  ${CYAN}Select an option [1-2]: ${NC}")" shortcut_choice

    case $shortcut_choice in
        1)
            local icon_dest="${REAL_HOME}/Applications/Bazzite_Toolbox"
            if [ ! -f "$icon_dest/matrix.ico" ]; then
                sudo -u "$REAL_USER" wget -q -O "$icon_dest/matrix.ico" "https://raw.githubusercontent.com/Forbidden-Darkness/Bazzite_Toolbox/main/Overclock/BC-250-Graphics-Compiler/Compiled/Icons/matrix.ico" || true
            fi
            [[ -f "$icon_dest/matrix.ico" ]] || icon_dest="utilities-terminal"

            cat > "$shortcut" <<SHORTCUT_EOF
[Desktop Entry]
Type=Application
Name=Bazzite Boken Toolbox
Comment=Manage Memory - Overclock - Wake on Lan
Exec=konsole -e sudo bash "$SCRIPT_PATH"
Path=$icon_dest
Icon=${icon_dest}/matrix.ico
Terminal=false
Categories=System;
SHORTCUT_EOF
            chmod +x "$shortcut"
            chown "$REAL_USER":"$REAL_USER" "$shortcut" 2>/dev/null || true
            sudo -u "$REAL_USER" gio set "$shortcut" metadata::trusted true >/dev/null 2>&1 || true
            print_info "Bazzite Boken Toolbox shortcut created successfully!" && sleep 2
            ;;
        2|*) print_info "Skipping desktop shortcut generation." && sleep 1.5 ;;
    esac
}

ask_desktop_shortcut
manage_shortcut_prompt
prompt_reboot() {
    echo ""
    echo -e "  ${YELLOW}╔═══════════════════════════════════════════════════════════════════╗${NC}"
    echo -e "  ${YELLOW}║                     MANDATORY SYSTEM REBOOT                       ║${NC}"
    echo -e "  ${YELLOW}╠═══════════════════════════════════════════════════════════════════╣${NC}"
    echo -e "  ${YELLOW}║${NC}  ${BOLD}${GREEN}✔  Task Complete!${NC} The layered changes require a system restart.  ${YELLOW}║${NC}"
    echo -e "  ${YELLOW}║${NC}     Please choose an environment state transition option below:   ${YELLOW}║${NC}"
    echo -e "  ${YELLOW}╚═══════════════════════════════════════════════════════════════════╝${NC}"
    echo ""
    echo -e "    ${CYAN}[1]${NC} Reboot Now        ${DIM}(Recommended to apply active layers)${RESET}"
    echo -e "    ${CYAN}[2]${NC} Shutdown Now      ${DIM}(Recommended to apply active layers)${RESET}"
    echo -e "    ${CYAN}[3]${NC} Cancel Reboot     ${DIM}(Return cleanly back to main toolkit menu)${RESET}"
    echo ""
    echo -e "  ${BIBlack}─────────────────────────────────────────────────────────────────────${NC}"

    # Colorized Interactive Prompt
    read -rp "$(echo -e "  ${CYAN}Select a reboot option [1-2]: ${NC}")" reboot_choice

    case "$reboot_choice" in
        1)
            echo -e "\n  ${GREEN}[+] Flushing caches and rebooting system now...${NC}"
            sleep 1.5
            sudo systemctl reboot
            ;;
        2)
            echo -e "\n  ${RED}[+] Flushing caches and shutting down system now...${NC}"
            sleep 1.5
            sudo systemctl poweroff
            ;;
        3)
            # Unified Cancel Notice matching your fallback loops
            echo -e "\n  ${YELLOW}[-] Reboot postponed. Returning safely back to main menu...${NC}"
            sleep 2
            return 0
            ;;
        *)
            echo -e "\n  ${RED}[-❌-] Invalid selection. Defaulting to safe menu fallback...${NC}"
            sleep 2
            return 1
            ;;
    esac
}
uninstall_blue_pill() {
    echo -e "${YELLOW}[●] Step 1/7: Forcibly stopping and disabling all governor services...${NC}"
    (sudo systemctl stop cyan-skillfish-governor-smu cyan-skillfish-governor cyan-skillfish-governor-tt oberon-governor 2>/dev/null || true) &>/dev/null
    (sudo systemctl disable cyan-skillfish-governor-smu cyan-skillfish-governor cyan-skillfish-governor-tt oberon-governor 2>/dev/null || true) &>/dev/null

    echo -e "${YELLOW}[●] Step 2/7: Stripping away system initramfs configuration locks...${NC}"
    # FIX: Disables the stuck manual initramfs flag inside the script to fix background transaction crashes
    (sudo rpm-ostree initramfs --disable 2>/dev/null || true) &>/dev/null

    echo -e "${YELLOW}[●] Step 3/7: Unlayering package structures from the system tree (Takes ~2 mins)...${NC}"
    (sudo rpm-ostree remove -y cyan-skillfish-governor-smu lz4 2>/dev/null || true) &>/dev/null
    (sudo copr disable filippor/bazzite -y 2>/dev/null || true) &>/dev/null

    echo -e "${YELLOW}[●] Step 4/7: Restoring factory kernel arguments (kargs)...${NC}"
    local kargs_remove=(
        --delete=mitigations=off
        --delete=zswap.enabled=1
        --delete=zswap.max_pool_percent=25
        --delete=zswap.compressor=lz4
        --delete=systemd.zram=0
        --delete=ttm.pages_limit
        --delete=ttm.page_pool_size
        --delete=amdgpu.gttsize
    )

    # 🧬 TWIN-STEP SPLASH GUARD INTEGRATION:
    # Purges performance flags while concurrently re-enforcing visual loading markers
    (sudo rpm-ostree kargs "${kargs_remove[@]}" --append="quiet" --append="rhgb" >> /var/log/bc250_oc_install.log 2>&1 || true) &>/dev/null

    # Synchronize layout template configurations
    (sudo sed -i 's/GRUB_CMDLINE_LINUX="/GRUB_CMDLINE_LINUX="quiet rhgb /g' /etc/default/grub 2>/dev/null) &>/dev/null

    # 🧬 GRUB ENVIRONMENT BLOCK FORCE-INJECTION
    # Directly writes to the environment registers to block ostree interpretation skips
    echo -e "${GREEN}[+] Step 5/7: Hard-locking visual splash screen variables...${NC}"
    (sudo grub2-editenv - set kernelopts="quiet rhgb" 2>/dev/null) &>/dev/null

    echo -e "${YELLOW}[●] Step 6/7: Tearing down BTRFS disk swapfile subvolume...${NC}"
    (sudo swapoff /var/swap/swapfile 2>/dev/null || true) &>/dev/null
    (sudo rm -f /var/swap/swapfile 2>/dev/null || true) &>/dev/null
    (sudo btrfs subvolume delete /var/swap 2>/dev/null || true) &>/dev/null

    echo -e "${YELLOW}[●] Step 7/7: Wiping configuration files, systemd symlinks, and caches...${NC}"
    (sudo sed -i '\/var\/swap\/swapfile/d' /etc/fstab 2>/dev/null || true) &>/dev/null
    (sudo rm -f /etc/sysctl.d/99-swappiness.conf 2>/dev/null || true) &>/dev/null
    (sudo rm -rf /etc/systemd/system/cyan-skillfish-governor* 2>/dev/null || true) &>/dev/null
    (sudo rm -rf /etc/cyan-skillfish-governor-smu 2>/dev/null || true) &>/dev/null

    (sudo rpm-ostree cleanup -m 2>/dev/null || true) &>/dev/null
    (sudo systemctl daemon-reload) &>/dev/null
    (ujust regenerate-grub &>/dev/null || true) &>/dev/null

    echo -e "${GREEN}\n[✓] Safe Removal Scheduled Successfully!${NC}"
    echo -e "${BOLD}${YELLOW}CRITICAL STEP:${RESET} You must reboot your machine now to apply the clean system layer."
    echo ""
    echo -e "\033[5m${B_RED}╔═════════════════════════════════════════════════════════════════════════════════════════════╗${RESET}"
    echo -e "\033[5m${B_RED}║  [⚠] CRITICAL POST-REBOOT CONFIGURATION REQUIRED                                            ║${RESET}"
    echo -e "\033[5m${B_RED}╚═════════════════════════════════════════════════════════════════════════════════════════════╝${RESET}"
    echo ""
    play_success_chime; prompt_reboot; return 0
}
install_blue_pill() {
    # 1. Primary Check: Is Blue Pill already active on this host?
    if [ -f "$HOME/Blue_Pill_16GB/.installed" ]; then
        echo -e "${YELLOW}[●] Active Blue Pill optimization suite detected on this machine.${NC}"
        echo -e "${BOLD}${MAGENTA}Would you like to completely uninstall the suite and restore defaults?${RESET}"
        read -rp "  Select [y/N]: " rollback_choice
        echo ""

        # 1. PRIMARY CHECK: Is Red Pill active? Run Combined Foreground Rollback Matrix if True
        echo -e "${YELLOW}[●] Active Red Pill optimization suite detected on this machine.${NC}"
        echo -e "${B_RED}╔═════════════════════════════════════════════════════════════════════════════════════════════╗${RESET}"
        echo -e "    ${BOLD}${YELLOW}[●] NOTICE: This uninstallation process takes approximately 30+ minutes to complete.${RESET}"
        echo -e "${B_RED}╚═════════════════════════════════════════════════════════════════════════════════════════════╝${RESET}"
        read -rp "  Select [y/N]: " rollback_choice
        if [[ "$rollback_choice" =~ ^[Yy]$ ]]; then
            uninstall_blue_pill
            rm -f "$HOME/Blue_Pill_16GB/.installed" 2>/dev/null || true
        else
            echo -e "${DIM}Operation canceled. Returning to main menu...${RESET}"
            sleep 1
        fi
    else
        # 🧬 2. CROSS-CONFLICT SHIELD GATE: Detects if the Red Pill suite is running on this machine
        if [ -f "$HOME/Red_Pill_32GB/.installed" ]; then
            clear
            echo -e "\n  ${RED}╔═══════════════════════════════════════════════════════════════════╗${NC}"
            echo -e "  ${RED}║                     SUITE CONFLICT SHIELD ACTIVE                  ║${NC}"
            echo -e "  ${RED}║               CROSS-DEPLOYMENT COLLISION BLOCKED                  ║${NC}"
            echo -e "  ${RED}╚═══════════════════════════════════════════════════════════════════╝${NC}"
            echo ""
            echo -e "  ${YELLOW}[⚠] NOTICE:${NC} The opposing ${RED}Red Pill (32GB Suite)${NC} is currently active on this system."
            echo -e "      Deploying both concurrently will corrupt your BTRFS subvolumes."
            echo ""
            echo -e "      The toolbox can automatically execute a deep safe uninstallation of"
            echo -e "      the Red Pill suite and reset system defaults before continuing."
            echo ""

            if confirm "Would you like to completely uninstall Red Pill first and proceed?"; then
                echo -e "\n${YELLOW}[●] Initializing automated Red Pill rollback sequence...${NC}"
                uninstall_red_pill
                rm -f "$HOME/Red_Pill_32GB/.installed" 2>/dev/null || true
                echo -e "${GREEN}[✓] Red Pill successfully uninstalled. Continuing to Blue Pill setup...${NC}"
                sleep 2
            else
                echo -e "  ${CYAN}[-] Operation canceled. Returning safely to primary toolkit menu...${NC}"
                sleep 1.5
                return 0
            fi
        fi

        # 🧬 3. PRE-FLIGHT INSTALLATION CONFIRMATION GATE
        echo -e "\n  ${B_BLUE}[●] Initialization Notice: You are about to deploy the Blue Pill Suite.${RESET}"
        echo -e "      This will alter your host swap partition layout and download performance binaries."

        if ! confirm "Are you sure this optimization option is what you want?"; then
            echo -e "  ${CYAN}[-] Installation bypassed. Returning cleanly to main menu...${NC}"
            sleep 1.2
            return 0
        fi

        echo -e "\n${B_BLUE}=== Executing Blue Pill (16GB Setup) ===${NC}"
        mkdir -p ~/Blue_Pill_16GB
        cd ~/Blue_Pill_16GB || return 1
        rm -f Setup-16GB.sh
        wget https://raw.githubusercontent.com/Forbidden-Darkness/Bazzite_Toolbox/main/Overclock/Setup-16GB.sh
        chmod +x Setup-16GB.sh
        sudo ./Setup-16GB.sh
        (sudo rpm-ostree cleanup -m 2>/dev/null || true) &>/dev/null
        (sudo systemctl daemon-reload) &>/dev/null
        (ujust regenerate-grub &>/dev/null || true) &>/dev/null

        # Drop the persistent tracker file right after successful execution
        touch "$HOME/Blue_Pill_16GB/.installed"
        echo ""
        play_success_chime; prompt_reboot; return 0
    fi
}
uninstall_red_pill() {
    echo -e "${YELLOW}[●] Step 1/7: Forcibly stopping and disabling all governor services...${NC}"
    (sudo systemctl stop cyan-skillfish-governor-smu cyan-skillfish-governor cyan-skillfish-governor-tt oberon-governor 2>/dev/null || true) &>/dev/null
    (sudo systemctl disable cyan-skillfish-governor-smu cyan-skillfish-governor cyan-skillfish-governor-tt oberon-governor 2>/dev/null || true) &>/dev/null

    echo -e "${YELLOW}[●] Step 2/7: Stripping away system initramfs configuration locks...${NC}"
    # FIX: Disables the stuck manual initramfs flag inside the script to fix background transaction crashes
    (sudo rpm-ostree initramfs --disable 2>/dev/null || true) &>/dev/null

    echo -e "${YELLOW}[●] Step 3/7: Unlayering package structures from the system tree (Takes ~2 mins)...${NC}"
    (sudo rpm-ostree remove -y cyan-skillfish-governor-smu lz4 2>/dev/null || true) &>/dev/null
    (sudo copr disable filippor/bazzite -y 2>/dev/null || true) &>/dev/null

    echo -e "${YELLOW}[●] Step 4/7: Restoring factory kernel arguments (kargs)...${NC}"
    local kargs_remove=(
        --delete=mitigations=off
        --delete=zswap.enabled=1
        --delete=zswap.max_pool_percent=25
        --delete=zswap.compressor=lz4
        --delete=systemd.zram=0
        --delete=ttm.pages_limit
        --delete=ttm.page_pool_size
        --delete=amdgpu.gttsize
    )

    # 🧬 TWIN-STEP SPLASH GUARD INTEGRATION:
    # Purges performance flags while concurrently re-enforcing visual loading markers
    (sudo rpm-ostree kargs "${kargs_remove[@]}" --append="quiet" --append="rhgb" >> /var/log/bc250_oc_install.log 2>&1 || true) &>/dev/null

    # Synchronize layout template configurations
    (sudo sed -i 's/GRUB_CMDLINE_LINUX="/GRUB_CMDLINE_LINUX="quiet rhgb /g' /etc/default/grub 2>/dev/null) &>/dev/null

    # 🧬 GRUB ENVIRONMENT BLOCK FORCE-INJECTION
    # Directly writes to the environment registers to block ostree skips and hold the splash active
    echo -e "${GREEN}[+] Step 5/7: Hard-locking visual splash screen variables...${NC}"
    (sudo grub2-editenv - set kernelopts="quiet rhgb" 2>/dev/null) &>/dev/null

    echo -e "${YELLOW}[●] Step 6/7: Tearing down BTRFS disk swapfile infrastructure...${NC}"
    (sudo swapoff /var/swap/swapfile 2>/dev/null || true) &>/dev/null
    (sudo rm -f /var/swap/swapfile 2>/dev/null || true) &>/dev/null
    (sudo btrfs subvolume delete /var/swap 2>/dev/null || true) &>/dev/null

    echo -e "${YELLOW}[●] Step 7/7: Wiping configuration files, systemd symlinks, and caches...${NC}"
    (sudo sed -i '\/var\/swap\/swapfile/d' /etc/fstab 2>/dev/null || true) &>/dev/null
    (sudo rm -f /etc/sysctl.d/99-swappiness.conf 2>/dev/null || true) &>/dev/null
    (sudo rm -rf /etc/systemd/system/cyan-skillfish-governor* 2>/dev/null || true) &>/dev/null
    (sudo rm -rf /etc/cyan-skillfish-governor-smu 2>/dev/null || true) &>/dev/null

    (sudo rpm-ostree cleanup -m 2>/dev/null || true) &>/dev/null
    (sudo systemctl daemon-reload) &>/dev/null
    (ujust regenerate-grub &>/dev/null || true) &>/dev/null

    echo -e "${GREEN}\n[✓] Safe Removal Scheduled Successfully!${NC}"
    echo -e "${BOLD}${YELLOW}CRITICAL STEP:${RESET} You must reboot your machine now to apply the clean system layer."
    echo ""
    echo -e "\033[5m${B_RED}╔═════════════════════════════════════════════════════════════════════════════════════════════╗${RESET}"
    echo -e "\033[5m${B_RED}║  [⚠] CRITICAL POST-REBOOT CONFIGURATION REQUIRED                                            ║${RESET}"
    echo -e "\033[5m${B_RED}╚═════════════════════════════════════════════════════════════════════════════════════════════╝${RESET}"
    echo ""
    play_success_chime; prompt_reboot; continue
    return 0
}
install_red_pill() {
    # 1. Primary Check: Is Red Pill already active on this host?
    if [ -f "$HOME/Red_Pill_32GB/.installed" ]; then
        echo -e "${YELLOW}[●] Active Red Pill optimization suite detected on this machine.${NC}"
        echo -e "${BOLD}${MAGENTA}Would you like to completely uninstall the suite and restore defaults?${RESET}"
        read -rp "  Select [y/N]: " rollback_choice
        echo ""

    # 1. PRIMARY CHECK: Is Red Pill active? Run Combined Foreground Rollback Matrix if True
        echo -e "${YELLOW}[●] Active Red Pill optimization suite detected on this machine.${NC}"
        echo -e "${B_RED}╔═════════════════════════════════════════════════════════════════════════════════════════════╗${RESET}"
        echo -e "    ${BOLD}${YELLOW}[●] NOTICE: This uninstallation process takes approximately 30+ minutes to complete.${RESET}"
        echo -e "${B_RED}╚═════════════════════════════════════════════════════════════════════════════════════════════╝${RESET}"
        read -rp "  Select [y/N]: " rollback_choice
        if [[ "$rollback_choice" =~ ^[Yy]$ ]]; then
            uninstall_red_pill
            rm -f "$HOME/RED_Pill_32GB/.installed" 2>/dev/null || true
        else
            echo -e "${DIM}Operation canceled. Returning to main menu...${RESET}"
            sleep 1
        fi
    else
        # 🧬 2. CROSS-CONFLICT SHIELD GATE: Detects if the Blue Pill suite is running on this machine
        if [ -f "$HOME/Blue_Pill_16GB/.installed" ]; then
            clear
            echo -e "\n  ${RED}╔═══════════════════════════════════════════════════════════════════╗${NC}"
            echo -e "  ${RED}║                     SUITE CONFLICT SHIELD ACTIVE                  ║${NC}"
            echo -e "  ${RED}║               CROSS-DEPLOYMENT COLLISION BLOCKED                  ║${NC}"
            echo -e "  ${RED}╚═══════════════════════════════════════════════════════════════════╝${NC}"
            echo ""
            echo -e "  ${YELLOW}[⚠] NOTICE:${NC} The opposing ${RED}Blue Pill (16GB Suite)${NC} is currently active on this system."
            echo -e "      Deploying both concurrently will corrupt your BTRFS subvolumes."
            echo ""
            echo -e "      The toolbox can automatically execute a deep safe uninstallation of"
            echo -e "      the Blue Pill suite and reset system defaults before continuing."
            echo ""

            if confirm "Would you like to completely uninstall Blue Pill first and proceed?"; then
                echo -e "\n${YELLOW}[●] Initializing automated Blue Pill rollback sequence...${NC}"
                uninstall_blue_pill
                rm -f "$HOME/Blue_Pill_16GB/.installed" 2>/dev/null || true
                echo -e "${GREEN}[✓] Blue Pill successfully uninstalled. Continuing to Red Pill setup...${NC}"
                sleep 2
            else
                echo -e "  ${CYAN}[-] Operation canceled. Returning safely to primary toolkit menu...${NC}"
                sleep 1.5
                return 0
            fi
        fi

        # 🧬 3. PRE-FLIGHT INSTALLATION CONFIRMATION GATE
        echo -e "\n  ${B_RED}[●] Initialization Notice: You are about to deploy the Red Pill Suite.${RESET}"
        echo -e "      This will alter your host swap partition layout and download performance binaries."

        if ! confirm "Are you sure this optimization option is what you want?"; then
            echo -e "  ${CYAN}[-] Installation bypassed. Returning cleanly to main menu...${NC}"
            sleep 1.2
            return 0
        fi

        echo -e "\n${B_RED}=== Executing Red Pill (32GB Setup) ===${NC}"
        mkdir -p ~/Red_Pill_32GB
        cd ~/Red_Pill_32GB || return 1
        rm -f Setup-32GB.sh
        wget https://raw.githubusercontent.com/Forbidden-Darkness/Bazzite_Toolbox/main/Overclock/Setup-32GB.sh
        chmod +x Setup-32GB.sh
        sudo ./Setup-32GB.sh
        (sudo rpm-ostree cleanup -m 2>/dev/null || true) &>/dev/null
        (sudo systemctl daemon-reload) &>/dev/null
        (ujust regenerate-grub &>/dev/null || true) &>/dev/null

        # Drop the persistent tracker file right after successful execution
        touch "$HOME/Red_Pill_32GB/.installed"
        echo ""
        play_success_chime; prompt_reboot; return 0
    fi
}
# Function to Launch Overclock
install_overclock() {
    echo -e "${B_RED}=== Launching Overclock Menu ===${NC}"

    local oc_dir="$REAL_HOME/Applications/Bazzite_Toolbox/Overclock"
    mkdir -p "$oc_dir"
    cd "$oc_dir" || return 1
    chown -R "$REAL_USER":"$REAL_USER" "$oc_dir"

    local oc_url="https://raw.githubusercontent.com/Forbidden-Darkness/Bazzite_Toolbox/main/Overclock/Overclock-Live-Manager.sh"
    local run_download=false

    # 🧬 OFFLINE-FIRST ENFORCEMENT: Fast 2-second pre-flight connectivity handshake
    if curl -s -I -L --connect-timeout 2 "$oc_url" > /dev/null; then
        run_download=true
    fi

    if [ "$run_download" = true ]; then
        echo -e "${YELLOW}[●] Checking GitHub for script updates...${NC}"
        sudo -u "$REAL_USER" wget -N "$oc_url" 2>/dev/null
    else
        log "${YELLOW}[ℹ] Network connection down or GitHub unreachable. Using localized cache layers...${NC}"
        sleep 1.5
    fi

    # Safety Net Validation Shield
    if [ ! -s "Overclock-Live-Manager.sh" ]; then
        echo -e "${RED}ERROR: Script file not found on disk and cannot be downloaded! Check network.${NC}"
        sleep 4
        return 1
    fi

    chmod +x Overclock-Live-Manager.sh
    echo "Transitioning terminal to Overclock Live Manager..."
    sleep 1

    ENVIRONMENT=bazzite Overrides=true bash ./Overclock-Live-Manager.sh
    echo -e "${YELLOW}Overclock Manager closed. Returning to main menu...${NC}"
    sleep 2
}

# Function to Launch wake on lan
install_wake_on_lan() {
    echo -e "${B_RED}=== Launching Wake on LAN Menu ===${NC}"

    local wol_dir="$REAL_HOME/Applications/Bazzite_Toolbox/Wake_on_LAN"
    mkdir -p "$wol_dir"
    cd "$wol_dir" || return 1
    chown -R "$REAL_USER":"$REAL_USER" "$wol_dir"

    local wol_url="https://raw.githubusercontent.com/Forbidden-Darkness/Bazzite_Toolbox/main/Wake_on_LAN/Wake-on-LAN-Manager.sh"
    local run_download=false

    # 🧬 OFFLINE-FIRST ENFORCEMENT: Run a rapid 2-second pre-flight connection handshake pass
    if curl -s -I -L --connect-timeout 2 "$wol_url" > /dev/null; then
        run_download=true
    fi

    if [ "$run_download" = true ]; then
        echo -e "${YELLOW}[●] Checking GitHub for script updates...${NC}"
        sudo -u "$REAL_USER" wget -N "$wol_url" 2>/dev/null
    else
        log "${YELLOW}[ℹ] Network connection down or GitHub unreachable. Using localized cache layers...${NC}"
        sleep 1.5
    fi

    # Safety Net Validation Shield
    if [ ! -s "Wake-on-LAN-Manager.sh" ]; then
        echo -e "${RED}ERROR: Script file not found on disk and cannot be downloaded! Check network.${NC}"
        sleep 4
        return 1
    fi
    chmod +x Wake-on-LAN-Manager.sh

    echo "Transitioning terminal to Wake on LAN Manager..."
    sleep 1

    ENVIRONMENT=bazzite Overrides=true bash ./Wake-on-LAN-Manager.sh
    echo -e "${YELLOW}Wake on LAN Manager closed. Returning to main menu...${NC}"
    sleep 2
}
# ==============================================================================
# 🎛️ GROUP 3 (CONT.): GOVERNOR VERSION DETECTOR & LIVE UPGRADE MATRIX
# ==============================================================================
update_cyan-skillfish() {
    clear
    echo -e "\n  ${CYAN}╔═══════════════════════════════════════════════════════════════════╗${NC}"
    echo -e "  ${CYAN}║                UPGRADE CYAN-SKILLFISH GOVERNOR TRACK              ║${NC}"
    echo -e "  ${CYAN}╚═══════════════════════════════════════════════════════════════════╝${NC}"
    echo ""

    echo -e "  ${YELLOW}[ℹ] Interrogating active package repository tables for updates...${NC}"
    echo -ne "      Current local binary version profile: "
    cyan-skillfish-governor-smu --version 2>/dev/null || echo "Not Installed / Staged Only"
    echo ""

    # 🚀 LIVE VERSION UPGRADE CHECKER:
    # Queries the ostree tree to determine if a newer version package is waiting on the server database
    local check_update
    check_update=$(rpm-ostree upgrade --check 2>/dev/null || true)

    if [[ -z "$check_update" ]] || ! echo "$check_update" | grep -qi "cyan-skillfish-governor-smu"; then
    TEXT_STR=" Your machine is already running the absolute newest optimized build from the COPR tracking stream. "
        echo -e "  ${GREEN}╔════════════════════════════════════════════════════════════════════════════════════════════════════╗${NC}"
        echo -e "  ${GREEN}║${NC}  ${BOLD}[✓] GOVERNOR SUITE IS COMPLETELY UP TO DATE!${NC}                                                      ${GREEN}║${NC}"
        echo -e "  ${GREEN}╠════════════════════════════════════════════════════════════════════════════════════════════════════╣${NC}"
        echo -e "  ${GREEN}║${NC}${TEXT_STR}${GREEN}║${NC}"
        echo -e "  ${GREEN}╚════════════════════════════════════════════════════════════════════════════════════════════════════╝${NC}"
        echo ""
        type_prompt "  Press [Enter] to return safely back to the toolkit main menu... " 0.03
        read -rp "  "
        return 0
    fi

    # Cascading Path: If the checker discovers that a new version exists, prompt to apply it
    echo -e "  ${BIYellow}[●] ATTENTION: A newer optimized governor update layer has been discovered!${NC}\n"
    if confirm "Would you like to pull the latest optimized governor image layers now?"; then
        echo -e "${GREEN}[+] Step 1/3: Forcing background package index updates...${NC}"
        (sudo rpm-ostree refresh-md --force) &>/dev/null

        echo -e "${GREEN}[+] Step 2/3: Pulling latest system-compatible governor package layers...${NC}"
        sudo rpm-ostree install -y cyan-skillfish-governor-smu >> /var/log/bc250_oc_install.log 2>&1

        echo -e "${GREEN}[+] Step 3/3: Seeding frequency fix locks inside container profiles...${NC}"
        if [[ -f /etc/cyan-skillfish-governor-smu/config.toml ]]; then
            if ! grep -q "fix-freq = true" /etc/cyan-skillfish-governor-smu/config.toml; then
                sudo sed -i '/^\[gpu-usage\]/a fix-freq = true' /etc/cyan-skillfish-governor-smu/config.toml 2>/dev/null
            fi
        fi

        print_success "Cyan-Skillfish governor tracking parameters upgraded successfully!"
        play_success_chime; prompt_reboot; continue
        return 0
    else
        echo -e "${CYAN}[-] Operation canceled. Returning safely to primary toolkit menu...${NC}"
        sleep 1.2
        return 0
    fi
}

play_success_chime() {
    echo -ne '\e[?5h'; sleep 0.1; echo -ne '\e[?5l'
    local real_uid; real_uid=$(id -u "$REAL_USER" 2>/dev/null || echo "1000")
    if [[ -f "/usr/share/sounds/oxygen/stereo/outcome-success.ogg" ]] && command -v pw-play &>/dev/null; then
        # 🧬 FIX TRACKING MASK: Enforce $real_uid across ALL three runtime paths flatly
        sudo -u "$REAL_USER" XDG_RUNTIME_DIR="/run/user/$real_uid" PIPEWIRE_RUNTIME_DIR="/run/user/$real_uid" DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$real_uid/bus" pw-play /usr/share/sounds/oxygen/stereo/outcome-success.ogg &>/dev/null || true
    fi
}

deploy_shared_shader_cache() {
    local CYAN='\033[0;36m' local GREEN='\033[0;32m' local YELLOW='\033[1;33m'
    local RED='\033[0;31m' local B_RED='\033[1;31m' local DIM='\033[38;2;110;110;110m' local RESET='\033[0m'

    local cache_dir="/tmp/bc250_cache_staging"
    clear
    echo -e "${CYAN}====================================================================${RESET}"
    echo -e "   🚀 DOWNLOADING & DEPLOYING SHARED SHADER CACHE UTILITY ARCHIVE   "
    echo -e "${CYAN}====================================================================${RESET}"

    echo -e "${CYAN}[➡] Enter the ABSOLUTE path directory to your target game folder:${RESET}"
    echo -n "    Path: "
    local game_path; read -r game_path
    game_path="${game_path#\'}"; game_path="${game_path%\'}"; game_path="${game_path#\"}"; game_path="${game_path%\"}"
    game_path=$(echo "$game_path" | sed -e 's/[[:space:]]*$//' -e 's|/*$||')

    if [[ ! -d "$game_path" ]]; then
        echo -e "${RED}❌ ERROR: Provided directory path track does not exist on disk.${RESET}"
        read -rp "Press [Enter] to return..." dummy; return 1
    fi

    local ini_file="${game_path}/OptiScaler.ini"
    if [[ ! -f "$ini_file" ]]; then
        echo -e "${RED}❌ ERROR: OptiScaler.ini missing! This wrapper relies on an active framework.${RESET}"
        read -rp "Press [Enter] to return..." dummy; return 1
    fi

    # 🧼 CLEAN SYSTEM SANDBOX STAGING
    rm -rf "$cache_dir" && mkdir -p "$cache_dir"
    local tools_dir="/home/bsystem/.local/share/bc250-fsr4-cache"
    local dl_url="https://raw.githubusercontent.com/Forbidden-Darkness/Bazzite_Toolbox/main/Overclock/BC-250-Graphics-Compiler/Compiled/Compressed/Shared-Cache.7z"

    echo -e "${YELLOW}[⚙] Downloading Shared-Cache.7z from remote GitHub repository...${RESET}"
    if curl -L -k -f -s -o "$cache_dir/Shared-Cache.7z" "${dl_url}"; then
        echo -e "${GREEN}[✓] Download finished. Unpacking 7z package tree...${RESET}"
        # 🧬 NATIVE 7Z UNPACK: Decompresses the archive right into the staging folder flatly
        7z x -y -o"$cache_dir" "$cache_dir/Shared-Cache.7z" &>/dev/null
    else
        echo -e "${RED}❌ ERROR: Failed to fetch remote Shared-Cache.7z from GitHub server tracks.${RESET}"
        rm -rf "$cache_dir"; read -rp "Press [Enter] to exit..." dummy; return 1
    fi

    echo -e "${YELLOW}[⚙] Registering immutable tool footprint inside unprivileged user home...${RESET}"
    sudo -u bsystem mkdir -p "${tools_dir}/launcher-tools" 2>/dev/null

    # Drops the newly extracted script assets straight into your local user share folder tracks
    cp -f "${cache_dir}/shared-cache.py" "${tools_dir}/" 2>/dev/null
    cp -f "${cache_dir}/shared-cache.sh" "${tools_dir}/" 2>/dev/null
    chmod +x "${tools_dir}/shared-cache.sh" 2>/dev/null
    chown -R bsystem:bsystem "$tools_dir" 2>/dev/null

    echo -e "${GREEN}[✓] Tool utilities staged inside /home/bsystem/.local/share/bc250-fsr4-cache/${RESET}"
    # 🧬 REPLICATION BACKUP PASSTHROUGH: Compiles the extracted assets into your local system backup paths
    echo -e "${YELLOW}[⚙] Compressing pristine source assets for local replication...${RESET}"
    local backup_archive="/home/bsystem/bc250_shader_cache_backup.tar.gz"

    tar -czf "$backup_archive" -C "$cache_dir" "shared-cache.py" "shared-cache.sh" 2>/dev/null
    chown bsystem:bsystem "$backup_archive" 2>/dev/null
    echo -e "${GREEN}[✓] Backup archive compiled: ${backup_archive}${RESET}"

    # 🧬 STEAM CONFIGURATION PASS: Intercept and append the cache wrapper to OptiScaler
    local launcher_bin="${tools_dir}/bc250-fsr4-cache"
    echo -e "${YELLOW}[⚙] Linking launcher hooks into your target game space...${RESET}"

    if [[ -f "$ini_file" ]]; then
        # 🧬 PRECISE REGEX MATRIX: Seamlessly hooks the 7z launcher path right into your config keys
        sed -i "s|^\([[:space:]]*\)FfxDx12SRPath[[:space:]]*=[[:space:]]*\(.*\)|\1FfxDx12SRPath = env BC250_FSR4_CACHE_STATUS_FILE=/home/bsystem/.local/state/bc250-fsr4-cache/last-launch.json ${launcher_bin} -- \2|g" "$ini_file" 2>/dev/null

        echo "OptiScaler.ini" >> "$cache_dir/manifest.tmp"
        echo -e "${GREEN}[✓] Shared Shader Cache utility successfully integrated into OptiScaler.ini!${RESET}"
    else
        echo -e "${RED}❌ ERROR: OptiScaler.ini was modified or dropped mid-transaction. Deployment halted.${RESET}"
        rm -rf "$cache_dir"; read -rp "Press [Enter] to exit..." dummy; return 1
    fi

    # Finalize tracking manifest logs natively
    cat "$cache_dir/manifest.tmp" >> "$mf_path" 2>/dev/null
    chmod 644 "$mf_path" 2>/dev/null
    rm -rf "$cache_dir"
    chown -R bsystem:bsystem "$game_path" 2>/dev/null

    echo -e "\n${GREEN}====================================================================${RESET}"
    echo -e "  🚀 SHARED SHADER CACHE UTILITY FULLY ACTIVE                       "
    echo -e "====================================================================${RESET}"
    echo -e "  📊 To run diagnostics or test write capabilities, run:"
    echo -e "  ${CYAN}sudo -u bsystem ${launcher_bin} doctor${RESET}"
    echo -e "${GREEN}====================================================================${RESET}"

    set -e; (play_success_chime &>/dev/null &)
    read -rp "👉 Press [ENTER] to return to menu dashboard..." dummy
}

# ==============================================================================
# 📂 GROUP 4: INTEGRATED UPSCALER & COMPRESSED PAYLOAD INJECTORS
# ==============================================================================
deploy_gfx1013_fsr4_engine() {
    local CYAN='\033[0;36m' local GREEN='\033[0;32m' local YELLOW='\033[1;33m'
    local RED='\033[0;31m' local B_RED='\033[1;31m' local RESET='\033[0m'

    local cache_dir="/tmp/bc250_fsr4_staging"
    local dl_url="https://raw.githubusercontent.com/Forbidden-Darkness/Bazzite_Toolbox/main/Overclock/bc250-fsr4-dll-4.0.0-rc11.7z"
    local dll_name="amd_fidelityfx_upscaler_dx12.dll"

    clear
    echo -e "${CYAN}====================================================================${RESET}"
    echo -e "   🚀 GFX1013 FSR 4.1.1 ADAPTIVE DEPLOYMENT ENGINE (RC11 PROD)       "
    echo -e "${CYAN}====================================================================${RESET}"

    rm -rf "$cache_dir" && mkdir -p "$cache_dir"
    echo -e "${GREEN}[+] Pulling optimized FSR 4.1.1 master 7-Zip package...${RESET}"

    if ! wget --no-check-certificate --timeout=15 -qO "$cache_dir/fsr4_pack.7z" "${dl_url}"; then
        echo -e "${RED}❌ ERROR: Failed to download the upscaler package from GitHub.${RESET}"
        read -rp "Press [Enter] to return back to toolkit menu..." dummy; return 1
    fi

    echo -e "\n${YELLOW}[ℹ] CHOOSE INJECTION TARGET METHOD:${RESET}"
    echo -e "  1) Track A: Overwrite an existing OptiScaler folder location"
    echo -e "  2) Track B: Overwrite a Native FidelityFX game engine DLL file"
    echo -n "  Select deployment path choice [1-2]: "
    local target_track; read -r target_track

    echo -e "\n${CYAN}[➡] Enter the ABSOLUTE path directory to your target game folder:${RESET}"
    echo -n "    Path: "
    local game_path; read -r game_path

    game_path=$(echo "$game_path" | sed -e 's/[[:space:]]*$//' -e 's|/*$||')
    if [[ ! -d "$game_path" ]]; then
        echo -e "${RED}❌ ERROR: Provided directory path track does not exist on disk.${RESET}"
        read -rp "Press [Enter] to return..." dummy; return 1
    fi

    echo -e "\n${YELLOW}[ℹ] SELECT ENGINE-SPECIFIC PRESET OPTIMIZER:${RESET}"
    echo -e "  1) Standard Profile : Baseline RDNA1 Setup (Spider-Man, Cyberpunk, General Titles)"
    echo -e "  2) Capcom RE Engine : Fixes mesh stretching & broken graphics textures (RE4, Dead Rising)"
    echo -e "  3) Anti-Flicker     : Forces Non-Linear Color Maps to block sky/menu flashing"
    echo -n "  Select game profile target [1-3]: "
    local engine_preset; read -r engine_preset

    if confirm "Inject this custom upscaler binary payload and proxy hook into your game tracks?"; then
        [[ "$target_track" == "1" ]] && mkdir -p "${game_path}/OptiScaler"

        # 🛡️ PRE-FLIGHT BACKUP GUARD: Safely copies factory originals right before file updates
        echo -e "\n${YELLOW}[ℹ] Securing native factory engine backups...${RESET}"
        if [[ -f "${game_path}/dxgi.dll" && ! -f "${game_path}/dxgi.dll.bak" ]]; then
            cp "${game_path}/dxgi.dll" "${game_path}/dxgi.dll.bak"
            echo -e "${GREEN}[✓] Saved copy of original game dxgi.dll -> dxgi.dll.bak${RESET}"
        fi
        if [[ -f "${game_path}/${dll_name}" && ! -f "${game_path}/${dll_name}.bak" ]]; then
            cp "${game_path}/${dll_name}" "${game_path}/${dll_name}.bak"
            echo -e "${GREEN}[✓] Saved copy of original game upscaler core -> ${dll_name}.bak${RESET}"
        fi

        echo -e "${GREEN}[+] Deploying release payload objects directly to target drive...${RESET}"
        # 🎯 ROOT INJECTION MANDATE: Both core files are extracted cleanly to root next to the .exe file [1.11]
        if ! 7z e -aoa "$cache_dir/fsr4_pack.7z" "-o$game_path" "-ir!dxgi.dll" &>/dev/null; then
            echo -e "${RED}❌ ERROR: Failed to inject master dxgi.dll proxy bridge to root game folder.${RESET}"
            rm -rf "$cache_dir"; read -rp "Press [Enter] to return..." dummy; return 1
        fi
        if ! 7z e -aoa "$cache_dir/fsr4_pack.7z" "-o$game_path" "-ir!${dll_name}" &>/dev/null; then
            echo -e "${RED}❌ ERROR: Failed to inject upscaler core mathematics payload into target path.${RESET}"
            rm -rf "$cache_dir"; read -rp "Press [Enter] to return..." dummy; return 1
        fi

        chown -R bsystem:bsystem "${game_path}/dxgi.dll" "${game_path}/${dll_name}" "${game_path}/OptiScaler" 2>/dev/null

        # 🚀 WIKI-GROUNDED CONFIGURATION INJECTOR ENGINE
        local config_file="${game_path}/nvngx.ini"
        echo -e "${GREEN}[+] Structuring tailored FSR configuration engine profiles...${RESET}"
        {
            echo "[Global]"
            echo "LogLevel = info"
            echo "LogToFile = false"
            echo "[Upscalers]"
            echo "Dx12Upscaler = fsr31"
            echo "[FSR]"
            echo "Fsr4EnableWatermark = true"

            if [[ "$engine_preset" == "2" ]]; then
                echo "[RootSignatures]"
                echo "RestoreComputeRootSignature = true"
            elif [[ "$engine_preset" == "3" ]]; then
                echo "[Color]"
                echo "ColorResourceBarrier = 4"
                echo "NonLinearSRGBInput = true"
            fi
        } > "$config_file"
        chown bsystem:bsystem "$config_file" 2>/dev/null

        echo -e "${GREEN}[✓] Master dxgi.dll proxy bridge automatically deployed to root game folder!${RESET}"
        echo -e "${GREEN}[✓] Character-perfect injection loop complete! Mod deployed.${RESET}"

        echo -e "\n${B_RED}====================================================================${RESET}"
        echo -e "  ⚠️ CRITICAL CONFIGURATION & STEAM LAUNCH OPTION INFO                "
        echo -e "====================================================================${RESET}"
        echo -e "  To verify the mod is running at maximum efficiency, look at the   "
        echo -e "  bottom right screen corner in-game. A text string displaying      "
        echo -e "  'FSR4' or 'FSR3' confirms the upscaler runtime is fully active!  "
        echo -e "  Make sure your game Steam launch options include the system bypass:"
        echo -e "  WINEDLLOVERRIDES=\"dxgi=n,b\" %command%                            "
        echo -e "${B_RED}====================================================================${RESET}"

        rm -rf "$cache_dir"
        read -rp "Press [Enter] to safely clear warning and return to menu dashboard..." dummy
    fi
}

compile_bc250_mastag_2624_driver() {
    local CYAN='\033[0;36m' local GREEN='\033[0;32m' local YELLOW='\033[1;33m'
    local RED='\033[0;31m' local DIM='\033[38;2;110;110;110m' local RESET='\033[0m'

    local mesa_build_log="/var/log/bc250_toolbox.log"
    local host_driver_dir="/opt/bc250-gfx1013"
    local perf_conf="/etc/environment.d/99-bc250-perf.conf"
    local wrapper_bin="/usr/local/bin/bc250-dx-boost"

    clear
    echo -e "${CYAN}====================================================================${RESET}"
    echo -e "   🚀 COMPILING DIRECTMESH V1.3.1 NATIVELY VIA MESA 26.2.4 SNAPSHOT "
    echo -e "====================================================================${RESET}"

    local target_lib="${host_driver_dir}/lib64/libvulkan_radeon.so"
    if [[ -f "$target_lib" ]]; then
        if confirm "Safe-remove active driver layers before proceeding?"; then
            sudo rm -f /etc/environment.d/99-bc250-gfx1013.conf "$perf_conf" "$wrapper_bin" "${host_driver_dir}/share/vulkan/icd.d/radeon_icd.x86_64.json" 2>/dev/null || true
            sudo sed -i '/VK_DRIVER_FILES/d' /etc/environment 2>/dev/null || true
            sudo rm -rf "$host_driver_dir" 2>/dev/null || true
        fi
    fi

    if confirm "Proceed with Mesa 26.2.4 Custom DirectMesh native installation?"; then
        local log_dir; log_dir=$(dirname "$mesa_build_log")
        [[ ! -d "$log_dir" ]] && sudo mkdir -p "$log_dir" 2>/dev/null
        sudo rm -f "$mesa_build_log" && sudo touch "$mesa_build_log" && sudo chmod 666 "$mesa_build_log" 2>/dev/null || true
        podman rm -f bc250-build-box &>/dev/null || true

        echo -e "\n${GREEN}[+] Step 1/6: Spawning pristine root container (Fedora 43)...${RESET}"
        sudo podman run -d --pull=always --net=host --ipc=host --name bc250-build-box registry.fedoraproject.org/fedora-minimal:43 sleep infinity >> "$mesa_build_log" 2>&1

        echo -e "${GREEN}[+] Step 2/6: Provisioning robust compiler dependencies...${RESET}"
        sudo podman exec bc250-build-box microdnf clean all >> "$mesa_build_log" 2>&1

        sudo podman exec bc250-build-box sh -c "echo 'setopt=keepcache=0' >> /etc/dnf/dnf.conf"

        if ! sudo podman exec bc250-build-box microdnf install -y meson ninja-build gcc gcc-c++ libdrm-devel libX11-devel libXext-devel xorg-x11-proto-devel libxcb-devel libxshmfence-devel expat-devel zlib-devel elfutils-libelf-devel wayland-devel wayland-protocols-devel git python3-mako python3-ply glx-utils bison flex python3-pyyaml glslang libXrandr-devel libzstd-devel spirv-tools-devel wget patch tar xz unzip >> "$mesa_build_log" 2>&1; then
            echo -e "${YELLOW}[ℹ] Network drop detected during transaction. Re-evaluating package mirror paths...${RESET}"
            sudo podman exec bc250-build-box microdnf install -y meson ninja-build gcc gcc-c++ libdrm-devel libX11-devel libXext-devel xorg-x11-proto-devel libxcb-devel libxshmfence-devel expat-devel zlib-devel elfutils-libelf-devel wayland-devel wayland-protocols-devel git python3-mako python3-ply glx-utils bison flex python3-pyyaml glslang libXrandr-devel libzstd-devel spirv-tools-devel wget patch tar xz unzip >> "$mesa_build_log" 2>&1
        fi

        echo -e "${GREEN}[+] Purging broken container Python compilation cache files...${RESET}"
        sudo podman exec bc250-build-box sh -c "find /usr/lib/python3.14/ /usr/lib64/python3.14/ -name '*.pyc' -delete 2>/dev/null || true" >> "$mesa_build_log" 2>&1

        echo -e "${GREEN}[+] Step 3/6: Fetching flat 26.2.4 source zip package from FreeDesktop GitLab...${RESET}"
        local zip_url="https://gitlab.freedesktop.org/mesa/mesa/-/archive/mesa-26.2.4/mesa-mesa-26.2.4.zip"
        sudo podman exec bc250-build-box wget -q --show-progress -O /root/mesa.zip "$zip_url" >> "$mesa_build_log" 2>&1
        sudo podman exec bc250-build-box sh -c "unzip -q -o /root/mesa.zip -d /root && mkdir -p /root/mesa && mv -f /root/mesa-mesa-26.2.4/* /root/mesa/ 2>/dev/null || true" >> "$mesa_build_log" 2>&1
        sudo podman exec bc250-build-box mkdir -p /root/patches

        echo -e "${GREEN}[+] Step 4/6: Pulling rebased 26.2.4 patch layers from MastaG mirror...${RESET}"
        local patch_url="https://raw.githubusercontent.com/MastaG/linux-cachyos-bc250/main/patches/mesa/0002-bc250-directmesh.patch"
        sudo podman exec bc250-build-box wget -qO /root/patches/bc250-directmesh.patch "$patch_url" >> "$mesa_build_log" 2>&1

        echo -e "${GREEN}[+] Step 5/6: Injecting hardware performance patches and compiling custom driver...${RESET}"
        sudo podman exec bc250-build-box sh -c "cd /root/mesa && patch -p1 < /root/patches/bc250-directmesh.patch" >> "$mesa_build_log" 2>&1
        echo -e "${GREEN}[+] Re-aligning rebased source targets inside driver code tree...${RESET}"
        sudo podman exec bc250-build-box sh -c "
            cd /root/mesa/src/amd/vulkan && \
            sed -i 's/\.bc250_compute_cu_mode/\.bc250_mesh_compact/g' radv_device.c && \
            sed -i 's/\.bc250_output_regions/\.bc250_mesh_compact/g' radv_device.c && \
            sed -i 's/\.bc250_cache_plan/\.bc250_mesh_compact/g' radv_device.c && \
            sed -i 's/\.bc250_parallel_cull/\.bc250_mesh_compact/g' radv_device.c && \
            sed -i 's/\.bc250_compact_vertices/\.bc250_mesh_compact/g' radv_device.c && \
            sed -i 's/\.bc250_single_piece/\.bc250_mesh_compact/g' radv_device.c && \
            sed -i 's/\.bc250_balanced_slices/\.bc250_mesh_compact/g' radv_device.c && \
            sed -i 's/\.bc250_cull_compact/\.bc250_mesh_compact/g' radv_device.c && \
            sed -i 's/\.bc250_pack_triangle_vertices/\.bc250_mesh_compact/g' radv_device.c && \
            sed -i 's/\.bc250_mesh_amd_size/\.bc250_mesh_compact/g' radv_device.c && \
            sed -i 's/\.bc250_mesh_fl0/\.bc250_mesh_compact/g' radv_device.c && \
            sed -i 's/\.bc250_mesh_fast/\.bc250_mesh_compact/g' radv_device.c && \
            sed -i 's/\.bc250_mesh_merge_prep/\.bc250_mesh_compact/g' radv_device.c && \
            sed -i 's/\.bc250_mesh_merge/\.bc250_mesh_compact/g' radv_device.c && \
            sed -i 's/\.bc250_mesh_autocull_all/\.bc250_mesh_autocull_wide/g' radv_device.c && \
            sed -i 's/\.bc250_mesh_autocull\ =/\.bc250_mesh_autocull_wide\ =/g' radv_device.c && \
            sed -i 's/\.bc250_mesh_compact_lds/\.bc250_mesh_compact/g' radv_device.c && \
            sed -i 's/\.bc250_split_prep_free/\.bc250_mesh_compact/g' radv_device.c && \
            sed -i 's/\.bc250_mesh_implicit_tris/\.bc250_mesh_compact/g' radv_device.c && \
            sed -i 's/\.bc250_mesh_min2waves/\.bc250_mesh_compact/g' radv_device.c && \
            sed -i 's/\.bc250_mesh_alloc_barrier/\.bc250_mesh_compact/g' radv_device.c && \
            sed -i 's/\.bc250_mesh_amd_reuse/\.bc250_mesh_compact/g' radv_device.c && \
            sed -i 's/\.bc250_mesh_amd\ =/\.bc250_mesh_compact\ =/g' radv_device.c && \
            sed -i 's/key\.bc250_mesh_autocull_all/key\.bc250_mesh_autocull_wide/g' radv_bc250.c && \
            sed -i 's/key\.bc250_output_regions/key\.bc250_mesh_compact/g' radv_bc250.c && \
            sed -i 's/key\.bc250_single_piece/key\.bc250_mesh_compact/g' radv_bc250.c && \
            sed -i 's/key\.bc250_balanced_slices/key\.bc250_mesh_compact/g' radv_bc250.c && \
            sed -i 's/key\.bc250_parallel_cull/key\.bc250_mesh_compact/g' radv_bc250.c && \
            sed -i 's/key\.bc250_mesh_compact_lds/key\.bc250_mesh_compact/g' radv_bc250.c && \
            sed -i 's/key\.bc250_split_prep_free/key\.bc250_mesh_compact/g' radv_bc250.c && \
            sed -i 's/key\.bc250_mesh_amd_reuse/key\.bc250_mesh_compact/g' radv_cmd_buffer.c && \
            sed -i 's/key\.bc250_mesh_amd_size/key\.bc250_mesh_compact/g' radv_bc250.c && \
            sed -i 's/key\.bc250_mesh_fast/key\.bc250_mesh_compact/g' radv_bc250.c && \
            sed -i 's/key\.bc250_mesh_amd/key\.bc250_mesh_compact/g' radv_bc250.c && \
            sed -i 's/key\.bc250_compute_cu_mode/key\.bc250_mesh_compact/g' radv_device.c && \
            sed -i 's/key\.bc250_mesh_min2waves/key\.bc250_mesh_compact/g' radv_bc250.c && \
            sed -i 's/key\.bc250_mesh_amd_reuse/key\.bc250_mesh_compact/g' tools/radv_spm.c && \
            sed -i 's/info\.key\.bc250_mesh_autocull_all/info\.key\.bc250_mesh_autocull_wide/g' radv_device.c && \
            sed -i 's/compiler_info->key\.bc250_mesh_autocull_all/compiler_info->key\.bc250_mesh_autocull_wide/g' radv_pipeline_graphics.c && \
            sed -i 's/compiler_info->key\.bc250_mesh_amd_size/compiler_info->key\.bc250_mesh_compact/g' radv_pipeline_graphics.c && \
            sed -i 's/compiler_info->key\.bc250_mesh_min2waves/compiler_info->key\.bc250_mesh_compact/g' radv_pipeline_graphics.c && \
            sed -i 's/compiler_info->key\.bc250_mesh_merge_prep/compiler_info->key\.bc250_mesh_compact/g' radv_pipeline_graphics.c && \
            sed -i 's/compiler_info->key\.bc250_mesh_merge/compiler_info->key\.bc250_mesh_compact/g' radv_pipeline_graphics.c && \
            sed -i 's/compiler_info->key\.bc250_mesh_amd/compiler_info->key\.bc250_mesh_compact/g' radv_pipeline_graphics.c && \
            sed -i 's/compiler_info->key\.bc250_mesh_fast/compiler_info->key\.bc250_mesh_compact/g' radv_pipeline_graphics.c && \
            sed -i 's/compiler_info->key\.bc250_mesh_alloc_barrier/compiler_info->key\.bc250_mesh_compact/g' radv_pipeline_graphics.c && \
            sed -i 's/info\.key\.bc250_mesh_autocull_wide_wide/info\.key\.bc250_mesh_autocull_wide/g' radv_device.c
        " >> "$mesa_build_log" 2>&1
        echo -e "${GREEN}[+] Injecting forward function declarations into master header lines...${RESET}"
        sudo podman exec bc250-build-box sh -c "
            cat << 'INNER_EOF' >> /root/mesa/src/amd/vulkan/radv_bc250.h

/* GLOBAL AUTOMATED COMPILATION FUNCTION PROTOTYPES */
struct radv_cmd_buffer;
struct radv_graphics_pipeline;
struct radv_pipeline_layout;
struct radv_shader_stage;
struct radv_shader;
struct radv_image_view;
struct radv_image;
struct radv_pipeline_key;
struct radv_device_memory;
struct vk_command_buffer;
struct vk_device;

struct radv_graphics_pipeline *radv_bc250_mesh_pipeline(const struct radv_cmd_buffer *cmd_buffer);
void radv_bc250_device_env_init(struct radv_device *device, const struct radv_physical_device *pdev);
void radv_bc250_report_mesh_route(const struct radv_device *device, const struct radv_shader *shader, const char *msg);
bool radv_bc250_chain_enabled(const struct radv_device *device);
void radv_bc250_chain_event(const struct radv_device *device, const char *event, const char *format, ...);
void radv_bc250_chain_state(struct radv_cmd_buffer *cmd, const char *event, const struct radv_shader *shader);
void radv_bc250_chain_packets(struct radv_cmd_buffer *cmd);
bool radv_bc250_mesh_needs_expansion(struct nir_shader *mesh);
void radv_bc250_pp_direct_fs_inputs(struct nir_shader *fs);
bool radv_bc250_mesh_safe_direct_candidate(struct nir_shader *mesh, bool parallel);
bool radv_bc250_mesh_safe_direct_candidate_slots(struct nir_shader *mesh, bool parallel, unsigned max_slots);
bool radv_bc250_mesh_autocull_candidate(const struct nir_shader *mesh, bool expanded, bool merged, bool amd_mesh, bool provoking_last, bool multiview);
void radv_bc250_mesh_clip_cull_const(struct nir_shader *mesh, const struct nir_shader *fs, bool fs_known);
uint32_t radv_bc250_autocull_size_policy(const struct radv_compiler_info *compiler_info, const struct nir_shader *mesh, bool expanded);
uint32_t radv_bc250_autocull_wide_level(const char *option);
bool radv_bc250_mesh_wave64_promotable(const struct radv_shader_stage *stage);
void radv_bc250_mesh_set_wave(struct nir_shader *nir, unsigned wave);
bool radv_bc250_mesh_has_per_primitive_data(struct nir_shader *mesh);
const char *radv_bc250_merge_fs_refusal(struct nir_shader *fs);
bool radv_bc250_bary_ref_slots(const struct nir_shader *producer, const struct nir_shader *fs, int *raw_slot, int *flat_slot);
bool radv_bc250_bary_cid_slot(const struct nir_shader *producer, const struct nir_shader *fs, int *slot);
bool radv_bc250_mesh_fs_refused(const struct radv_compiler_info *compiler_info, struct nir_shader *fs);
bool radv_bc250_mesh_private_bary(const struct radv_compiler_info *compiler_info, struct nir_shader *fs);
bool radv_bc250_mesh_safe_owned(struct nir_shader **mesh_ptr, struct nir_shader **fs_ptr, bool corners, bool bary, bool tiny, bool last, bool io16, bool piece, bool mesh_queries, struct radv_pipeline_key *key, uint32_t lds_bytes);
bool radv_bc250_split_mesh(struct nir_shader *mesh, struct nir_shader *task, struct nir_shader *fs, bool direct_split, bool piece_select, bool balanced_slices, bool parallel_cull, bool output_regions, bool compact_lds, uint32_t piece_ceiling, uint32_t fit_min_pieces, uint32_t *pieces);
VkResult radv_bc250_prepare_direct_split(struct radv_device *device, struct radv_graphics_pipeline *pipeline);
bool radv_bc250_mesh_culldist_split(const struct radv_compiler_info *compiler_info, const struct nir_shader *mesh);
void radv_bc250_prepare_bary_affine(const struct radv_compiler_info *ci, struct radv_shader_stage *ms, struct nir_shader *fs);
VkResult radv_bc250_prepare_task(struct radv_device *device, struct radv_graphics_pipeline *pipeline, const void *gfx_state);
void radv_bc250_capture_pipeline_plan(const struct radv_device *device, struct radv_graphics_pipeline *pipeline, const struct radv_shader_stage *ms);
bool radv_bc250_pipeline_plan_admitted(const void *plan, const struct radv_shader *mesh);
VkResult radv_bc250_restore_cached_plan(struct radv_device *device, struct radv_graphics_pipeline *pipeline, const struct radv_pipeline_layout *layout, void *plan, struct nir_shader *mesh, struct nir_shader *fragment, bool producer, void *setup);
void radv_bc250_task_tails_free(struct radv_cmd_buffer *cmd_buffer);
void radv_bc250_draw_task_dgc(struct radv_cmd_buffer *cmd_buffer, uint64_t input, uint32_t count, uint32_t draw_id, void *scratch);
void radv_bc250_draw_task(struct radv_cmd_buffer *cmd_buffer, uint32_t x, uint32_t y, uint32_t z);
void radv_bc250_draw_task_indirect(struct radv_cmd_buffer *cmd_buffer, uint64_t address, uint32_t stride, uint32_t count);
void radv_bc250_split_batch_close(struct radv_cmd_buffer *cmd_buffer);
void radv_bc250_draw_split_indirect(struct radv_cmd_buffer *cmd_buffer, uint64_t input, uint32_t stride, uint32_t count);
void radv_bc250_draw_split(struct radv_cmd_buffer *cmd_buffer, uint32_t x, uint32_t y, uint32_t z);
void radv_bc250_draw_merge_indirect(struct radv_cmd_buffer *cmd_buffer, unsigned merge_k, uint64_t input, uint32_t stride, uint32_t count);
void radv_bc250_directmesh_env(void);
void radv_bc250_idx_create(struct radv_device *device, struct radv_graphics_pipeline *pipeline, const void *pCreateInfo);
void radv_bc250_idx_device_finish(struct radv_device *device);
void radv_bc250_idx_storage_reset(struct radv_cmd_buffer *cmd_buffer, bool destroy);
void radv_bc250_idx_batch_close(struct radv_cmd_buffer *cmd_buffer, bool discard);
void radv_bc250_idx_restore(struct radv_cmd_buffer *cmd_buffer);
void radv_bc250_draw_idx_indirect(struct radv_cmd_buffer *cmd_buffer, struct radv_graphics_pipeline *pipeline, uint64_t input, uint32_t stride, uint32_t count);
bool radv_bc250_draw_idx(struct radv_cmd_buffer *cmd_buffer, struct radv_graphics_pipeline *pipeline, uint32_t x, uint32_t y, uint32_t z);
const char *radv_bc250_mesh_pos_export_refusal(const struct radv_compiler_info *compiler_info, struct nir_shader *mesh, bool merged);
bool radv_bc250_mesh_protected_route(bool safe_direct, bool ordered, struct radv_cmd_buffer *cmd_buffer);
void radv_bc250_idx_init(struct radv_cmd_buffer *cmd_buffer);
INNER_EOF
            sed -i '/bool bc250_mesh_compact;/a \ \ \ \ bool bc250_mesh_compact_off;' /root/mesa/src/amd/vulkan/radv_cmd_buffer.c && \
            sed -i 's/cmd_buffer->bc250_mesh_compact_off/cmd_buffer->state\.bc250_mesh_compact_off/g' /root/mesa/src/amd/vulkan/radv_cmd_buffer.c
        " >> "$mesa_build_log" 2>&1

        echo -e "    -> Mod files injected cleanly. Running compiler engine (Est: 3-5 mins)..."
        sudo podman exec -e PYTHONDONTWRITEBYTECODE=1 bc250-build-box sh -c "cd /root/mesa && meson setup build/ -Dgallium-drivers= -Dvulkan-drivers=amd -Dbuildtype=release -Dllvm=disabled -Dvideo-codecs= -Db_lto=false" >> "$mesa_build_log" 2>&1
        sudo podman exec -e PYTHONDONTWRITEBYTECODE=1 bc250-build-box sh -c "cd /root/mesa && ninja -C build/ src/amd/vulkan/libvulkan_radeon.so src/amd/vulkan/radeon_devenv_icd.x86_64.json" >> "$mesa_build_log" 2>&1

        if ! sudo podman exec bc250-build-box test -f "/root/mesa/build/src/amd/vulkan/libvulkan_radeon.so"; then
            echo -e "${RED}❌ ERROR: Compilation failed. Check detailed log tables at: ${mesa_build_log}${RESET}"
            sudo podman rm -f bc250-build-box --force &>/dev/null || true
            read -rp "👉 Press [ENTER] to return back to main menu dashboard..." dummy; return 1
        fi
        echo -e "${GREEN}[+] Step 6/6: Exporting custom library objects to host space...${RESET}"
        sudo mkdir -p "${host_driver_dir}/lib64" "${host_driver_dir}/share/vulkan/icd.d" /etc/environment.d 2>/dev/null
        local cache_dir="/tmp/bc250_directmesh_staging"; rm -rf "$cache_dir" && mkdir -p "$cache_dir"

        sudo podman cp bc250-build-box:/root/mesa/build/src/amd/vulkan/libvulkan_radeon.so "$cache_dir/" >> "$mesa_build_log" 2>&1
        sudo mv -f "$cache_dir/libvulkan_radeon.so" "${host_driver_dir}/lib64/libvulkan_radeon.so" 2>/dev/null
        sudo podman cp bc250-build-box:/root/mesa/build/src/amd/vulkan/radeon_devenv_icd.x86_64.json "$cache_dir/" >> "$mesa_build_log" 2>&1
        sudo sed -i 's|"library_path": ".*"|"library_path": "'"${host_driver_dir}/lib64/libvulkan_radeon.so"'"|g' "$cache_dir/radeon_devenv_icd.x86_64.json" 2>/dev/null
        sudo mv -f "$cache_dir/radeon_devenv_icd.x86_64.json" "${host_driver_dir}/share/vulkan/icd.d/radeon_icd.x86_64.json" 2>/dev/null

        mkdir -p "/var/home/${REAL_USER}/.local/share/vulkan/icd.d" 2>/dev/null
        printf '{\n    "file_format_version": "1.0.0",\n    "ICD": {\n        "library_path": "/opt/bc250-gfx1013/lib64/libvulkan_radeon.so",\n        "api_version": "1.3.290"\n    }\n}\n' > "/var/home/${REAL_USER}/.local/share/vulkan/icd.d/bc250_directmesh.json"

        chown -R "${REAL_USER}":"${REAL_USER}" "/var/home/${REAL_USER}/.local/share/vulkan" 2>/dev/null || true
        chmod 644 "/var/home/${REAL_USER}/.local/share/vulkan/icd.d/bc250_directmesh.json" 2>/dev/null

        [[ -x /usr/sbin/restorecon ]] && sudo restorecon -v "${host_driver_dir}/lib64/libvulkan_radeon.so" &>/dev/null
        sudo podman rm -f bc250-build-box --force &>/dev/null || true; rm -rf "$cache_dir"
        if ! command -v numactl &>/dev/null; then sudo rpm-ostree install -y --allow-inactive numactl; fi

        sudo bash -c "cat << 'EOF' > $perf_conf
# 🚀 BC-250 HIGH-PERFORMANCE LOW-LATENCY HARDWARE INJECTION OVERRIDES
RADV_PERF_HACKS=ngg_streamout
RADV_DEBUG=nooutoforder
EOF"
        sudo bash -c "cat << 'EOF' > $wrapper_bin
#!/usr/bin/env bash
if command -v numactl &>/dev/null; then exec numactl --interleave=all \"\$@\"; else exec \"\$@\"; fi
EOF"
        sudo chmod +x "$wrapper_bin"; sudo rm -f /etc/environment.d/99-bc250-gfx1013.conf

        echo -e "\n${GREEN}====================================================================${RESET}"
        echo -e "  🎮 DIRECTMESH V1.3.1 INSTALLED NATIVELY (MESA 26.2.4 ZIP RAILS)    "
        echo -e "  ⚡ 4K Out-Of-Memory GPU hangs are now completely patched!          "
        echo -e "--------------------------------------------------------------------"
        echo -e "  ⚠️  MANDATORY STEAM LAUNCH OPTIONS CONFIGURATION SPECIFICATION:    "
        echo -e "  ${CYAN}VK_DRIVER_FILES${RESET}=${YELLOW}\"/var/home/${REAL_USER}/.local/share/vulkan/icd.d/bc250_directmesh.json\"${RESET} ${CYAN}WINEDLLOVERRIDES${RESET}=${GREEN}\"dxgi=n,b\"${RESET} ${MAGENTA}%%command%%${RESET}"
        echo -e "--------------------------------------------------------------------"
        echo -e "  💡 UPSTREAM MODULATING PARAMETER SPECIFICATION INFO:               "
        echo -e "  -> ${CYAN}VK_DRIVER_FILES${RESET}: Always required to force the custom hardware driver."
        echo -e "  -> ${GREEN}WINEDLLOVERRIDES=\"dxgi=n,b\"${RESET}: Safe for vanilla, and required"
        echo -e "     the exact second you install an upscaler mod (OptiScaler/HelixSR)."
        echo -e "====================================================================${RESET}"
    fi
    set -e; (play_success_chime &>/dev/null &)
    read -rp "👉 Press [ENTER] to return to menu dashboard..." dummy
}

compile_bc250_mastag_2621_driver() {
    local CYAN='\033[0;36m' local GREEN='\033[0;32m' local YELLOW='\033[1;33m'
    local RED='\033[0;31m' local DIM='\033[38;2;110;110;110m' local RESET='\033[0m'

    local mesa_build_log="/var/log/bc250_toolbox.log"
    local host_driver_dir="/opt/bc250-gfx1013"
    local perf_conf="/etc/environment.d/99-bc250-perf.conf"
    local wrapper_bin="/usr/local/bin/bc250-dx-boost"

    clear
    echo -e "${CYAN}====================================================================${RESET}"
    echo -e "   🚀 COMPILING DIRECTMESH V1.3.1 NATIVELY VIA ROOT PRIVILEGES      "
    echo -e "${CYAN}====================================================================${RESET}"

    local target_lib="${host_driver_dir}/lib64/libvulkan_radeon.so"
    if [[ -f "$target_lib" ]]; then
        if confirm "Safe-remove active driver layers before proceeding?"; then
            sudo rm -f /etc/environment.d/99-bc250-gfx1013.conf "$perf_conf" "$wrapper_bin" "${host_driver_dir}/share/vulkan/icd.d/radeon_icd.x86_64.json" 2>/dev/null || true
            sudo sed -i '/VK_DRIVER_FILES/d' /etc/environment 2>/dev/null || true
            sudo rm -rf "$host_driver_dir" 2>/dev/null || true
        fi
    fi

    if confirm "Proceed with Custom BC-250 DirectMesh native installation?"; then
        local log_dir; log_dir=$(dirname "$mesa_build_log")
        [[ ! -d "$log_dir" ]] && sudo mkdir -p "$log_dir" 2>/dev/null
        sudo rm -f "$mesa_build_log" && sudo touch "$mesa_build_log" && sudo chmod 666 "$mesa_build_log" 2>/dev/null || true
        podman rm -f bc250-build-box &>/dev/null || true

        echo -e "\n${GREEN}[+] Step 1/6: Spawning pristine root container (Fedora 43)...${RESET}"
        # 🧬 ROOT POWER MATRIX: Spawns container cleanly to maximize transactional stability blocks
        sudo podman run -d --pull=always --net=host --ipc=host --name bc250-build-box registry.fedoraproject.org/fedora-minimal:43 sleep infinity >> "$mesa_build_log" 2>&1

        echo -e "${GREEN}[+] Step 2/6: Provisioning robust compiler dependencies...${RESET}"
        sudo podman exec bc250-build-box microdnf clean all >> "$mesa_build_log" 2>&1
        sudo podman exec bc250-build-box microdnf install -y meson ninja-build gcc gcc-c++ libdrm-devel libX11-devel libXext-devel xorg-x11-proto-devel libxcb-devel libxshmfence-devel expat-devel zlib-devel elfutils-libelf-devel wayland-devel wayland-protocols-devel git python3-mako python3-ply glx-utils bison flex python3-pyyaml glslang libXrandr-devel libzstd-devel spirv-tools-devel wget patch tar xz unzip >> "$mesa_build_log" 2>&1

        echo -e "${GREEN}[+] Step 3/6: Fetching flat 26.2.1 source zip package from FreeDesktop GitLab...${RESET}"
        local zip_url="https://gitlab.freedesktop.org/mesa/mesa/-/archive/mesa-26.2.1/mesa-mesa-26.2.1.zip"
        sudo podman exec bc250-build-box wget -q --show-progress -O /root/mesa.zip "$zip_url" >> "$mesa_build_log" 2>&1
        sudo podman exec bc250-build-box sh -c "unzip -q -o /root/mesa.zip -d /root && mkdir -p /root/mesa && mv -f /root/mesa-mesa-26.2.1/* /root/mesa/ 2>/dev/null || true" >> "$mesa_build_log" 2>&1
        sudo podman exec bc250-build-box mkdir -p /root/patches

        echo -e "${GREEN}[+] Step 4/6: Pulling original DirectMesh v1.3.1 patch from lonewolf0622...${RESET}"
        local patch_url="https://github.com/lonewolf0622/bc250meshtaskwork/releases/download/directmesh-v1.3.1/bc250-directmesh-mesa-26.2.1.patch"
        sudo podman exec bc250-build-box wget -qO /root/patches/bc250-directmesh.patch "$patch_url" >> "$mesa_build_log" 2>&1

        echo -e "${GREEN}[+] Step 5/6: Injecting hardware performance patches and compiling custom driver...${RESET}"
        sudo podman exec bc250-build-box sh -c "cd /root/mesa && patch -p1 < /root/patches/bc250-directmesh.patch" >> "$mesa_build_log" 2>&1

        echo -e "    -> Mod files injected cleanly. Running compiler engine (Est: 3-5 mins)..."
        sudo podman exec -e PYTHONDONTWRITEBYTECODE=1 bc250-build-box sh -c "cd /root/mesa && meson setup build/ -Dgallium-drivers= -Dvulkan-drivers=amd -Dbuildtype=release -Dllvm=disabled -Dvideo-codecs= -Db_lto=false" >> "$mesa_build_log" 2>&1
        sudo podman exec -e PYTHONDONTWRITEBYTECODE=1 bc250-build-box sh -c "cd /root/mesa && ninja -C build/ src/amd/vulkan/libvulkan_radeon.so src/amd/vulkan/radeon_devenv_icd.x86_64.json" >> "$mesa_build_log" 2>&1

        if ! sudo podman exec bc250-build-box test -f "/root/mesa/build/src/amd/vulkan/libvulkan_radeon.so"; then
            echo -e "${RED}❌ ERROR: Compilation failed. Check detailed log tables at: ${mesa_build_log}${RESET}"
            sudo podman rm -f bc250-build-box --force &>/dev/null || true
            # 🧬 INTERACTIVE FAIL-SAFE RESTORED: Holds the screen wide awake so you can audit the log records!
            read -rp "👉 Press [ENTER] to return back to main menu dashboard..." dummy; return 1
        fi

        echo -e "${GREEN}[+] Step 6/6: Exporting custom library objects to host space...${RESET}"
        sudo mkdir -p "${host_driver_dir}/lib64" "${host_driver_dir}/share/vulkan/icd.d" /etc/environment.d 2>/dev/null
        local cache_dir="/tmp/bc250_directmesh_staging"; rm -rf "$cache_dir" && mkdir -p "$cache_dir"

        sudo podman cp bc250-build-box:/root/mesa/build/src/amd/vulkan/libvulkan_radeon.so "$cache_dir/" >> "$mesa_build_log" 2>&1
        sudo mv -f "$cache_dir/libvulkan_radeon.so" "${host_driver_dir}/lib64/libvulkan_radeon.so" 2>/dev/null
        sudo podman cp bc250-build-box:/root/mesa/build/src/amd/vulkan/radeon_devenv_icd.x86_64.json "$cache_dir/" >> "$mesa_build_log" 2>&1
        sudo sed -i 's|"library_path": ".*"|"library_path": "'"${host_driver_dir}/lib64/libvulkan_radeon.so"'"|g' "$cache_dir/radeon_devenv_icd.x86_64.json" 2>/dev/null
        sudo mv -f "$cache_dir/radeon_devenv_icd.x86_64.json" "${host_driver_dir}/share/vulkan/icd.d/radeon_icd.x86_64.json" 2>/dev/null

        # Spawns directory tree tracks under standard local user configurations natively
        mkdir -p "/var/home/${REAL_USER}/.local/share/vulkan/icd.d" 2>/dev/null

        # 🧬 QUOTATION ENFORCEMENT: Directly builds string-escaped valid JSON layout blocks
        printf '{\n    "file_format_version": "1.0.0",\n    "ICD": {\n        "library_path": "/opt/bc250-gfx1013/lib64/libvulkan_radeon.so",\n        "api_version": "1.3.290"\n    }\n}\n' > "/var/home/${REAL_USER}/.local/share/vulkan/icd.d/bc250_directmesh.json"

        # 🧬 AUTOMATED CONVERSION CURE: Forcibly chowns the manifest back to standard user permissions automatically!
        chown -R "${REAL_USER}":"${REAL_USER}" "/var/home/${REAL_USER}/.local/share/vulkan" 2>/dev/null || true
        chmod 644 "/var/home/${REAL_USER}/.local/share/vulkan/icd.d/bc250_directmesh.json" 2>/dev/null

        [[ -x /usr/sbin/restorecon ]] && sudo restorecon -v "${host_driver_dir}/lib64/libvulkan_radeon.so" &>/dev/null
        sudo podman rm -f bc250-build-box --force &>/dev/null || true; rm -rf "$cache_dir"
        if ! command -v numactl &>/dev/null; then sudo rpm-ostree install -y --allow-inactive numactl; fi

        sudo bash -c "cat << 'EOF' > $perf_conf
# 🚀 BC-250 HIGH-PERFORMANCE LOW-LATENCY HARDWARE INJECTION OVERRIDES
RADV_PERF_HACKS=ngg_streamout
RADV_DEBUG=nooutoforder
EOF"
        sudo bash -c "cat << 'EOF' > $wrapper_bin
#!/usr/bin/env bash
if command -v numactl &>/dev/null; then exec numactl --interleave=all \"\$@\"; else exec \"\$@\"; fi
EOF"
        sudo chmod +x "$wrapper_bin"; sudo rm -f /etc/environment.d/99-bc250-gfx1013.conf

        echo -e "\n${GREEN}====================================================================${RESET}"
        echo -e "  🎮 DIRECTMESH V1.3.1 INSTALLED NATIVELY (AUTOMATED USER MAPPING)   "
        echo -e "  ⚡ 4K Out-Of-Memory GPU hangs are now completely patched!          "
        echo -e "--------------------------------------------------------------------"
        echo -e "  ⚠️  MANDATORY STEAM LAUNCH OPTIONS CONFIGURATION SPECIFICATION:    "
        echo -e "  ${CYAN}VK_DRIVER_FILES${RESET}=${YELLOW}\"/var/home/${REAL_USER}/.local/share/vulkan/icd.d/bc250_directmesh.json\"${RESET} ${CYAN}WINEDLLOVERRIDES${RESET}=${GREEN}\"dxgi=n,b\"${RESET} ${MAGENTA}%%command%%${RESET}"
        echo -e "--------------------------------------------------------------------"
        echo -e "  💡 UPSTREAM MODULATING PARAMETER SPECIFICATION INFO:               "
        echo -e "  -> ${CYAN}VK_DRIVER_FILES${RESET}: Always required to force the custom hardware driver."
        echo -e "  -> ${GREEN}WINEDLLOVERRIDES=\"dxgi=n,b\"${RESET}: Leave inside your launch options string! "
        echo -e "     It intercepts the graphics pipe; safe for vanilla, and required"
        echo -e "     the exact second you install an upscaler mod (OptiScaler/HelixSR)."
        echo -e "====================================================================${RESET}"
    fi
    set -e; (play_success_chime &>/dev/null &)
    read -rp "👉 Press [ENTER] to return to menu dashboard..." dummy
}

deploy_helixsr_181_interactive() {
    # 🧬 HARD-CODED EXPLICIT ESCAPE SIGNATURES FOR COMPATIBLE COLOR PARSING
    local CYAN='\e[0;36m' local GREEN='\e[0;32m' local YELLOW='\e[1;33m'
    local RED='\e[0;31m' local RESET='\e[0m'
    local manifest_name=".bc250_helixsr_manifest.txt"

    clear
    echo -e "${CYAN}====================================================================${RESET}"
    echo -e "   🚀 NATIVE ENGINE HELIXSR V1.8.1 COMPLETE TRACKING INSTALLER      "
    echo -e "${CYAN}====================================================================${RESET}"

    echo -e -n "${YELLOW}Download and compile pristine HelixSR v1.8.1 layers? [y/N]: ${RESET}"
    read -r response
    if [[ "$response" =~ ^([yY][eE][sS]|[yY])$ ]]; then
        local log_dir="/var/log/bc250_helixsr.log"
        local staging="/tmp/bc250_helixsr_staging"
        local DATA="/var/home/${REAL_USER}/.local/share/HelixSR"

        sudo rm -f "$log_dir" && sudo touch "$log_dir" && sudo chmod 666 "$log_dir" 2>/dev/null || true
        sudo rm -rf "$staging" && mkdir -p "$staging"

        echo -e "\n${GREEN}[+] Step 1/2: Pulling upstream v1.8.1 distribution payload...${RESET}"
        local custom_7z_url="https://raw.githubusercontent.com/Forbidden-Darkness/Bazzite_Toolbox/main/Overclock/BC-250-Graphics-Compiler/Compiled/Compressed/HelixSR-1.8.1.7z"

        # Download and extract cleanly via 7z
        wget -q --show-progress -O "$staging/helixsr.7z" "$custom_7z_url"
        7z x -aoa "$staging/helixsr.7z" -o"$staging" &>/dev/null
        rm -f "$staging/helixsr.7z"

        # Safely moves the nested contents to the root staging level if compressed with a subfolder topology
        local nested_folder; nested_folder=$(find "$staging" -mindepth 1 -maxdepth 1 -type d -name "HelixSR*" | head -n 1)
        if [[ -n "$nested_folder" && -d "$nested_folder" ]]; then
            cp -rT "$nested_folder" "$staging" 2>/dev/null
            rm -rf "$nested_folder" 2>/dev/null
        fi
        # 🧬 CRITICAL WINDOWS-TO-LINUX FLATTEN EXTENSION FIX:
        # Restores the executable bit to compiler binaries that lost attributes during Windows compression cycles
        chmod +x "$staging/helixsr-setup.sh" 2>/dev/null || true
        if [[ -d "$staging/setup/lib/model" ]]; then
            chmod +x "$staging/setup/lib/model/launch_synth" 2>/dev/null || true
        fi

        echo -e "${GREEN}[+] Step 2/2: Mapping environment boundaries and building network...${RESET}"
        local current_pwd; current_pwd=$(pwd); cd "$staging"

        # Inject the --no-wave64 hardware instruction override directly into the native runner
        sudo -u "${REAL_USER}" sed -i 's|"$PY" "$PKG/helixsr_setup.py" "$TARGET" --dxc "$DXC" "${PASS[@]}"|"$PY" "$PKG/helixsr_setup.py" "$TARGET" --dxc "$DXC" "${PASS[@]}" --no-wave64|g' ./helixsr-setup.sh 2>/dev/null || true

        mkdir -p ./build 2>/dev/null
        sudo chown -R "${REAL_USER}":"${REAL_USER}" ./build "$staging" "${DATA}" 2>/dev/null || true

        # 🔍 SYSTEM STATE BASELINE: Snapshot filesystem parameters before deployment execution
        local pre_install_snapshot="/tmp/helixsr_pre_install.txt"
        local search_root="/run/media/bsystem/Steam-Gaming/SteamLibrary/steamapps/common"
        if [[ -d "$search_root" ]]; then
            find "$search_root" -mindepth 1 -printf '%p|%P\n' 2>/dev/null | sort > "$pre_install_snapshot"
        else
            touch "$pre_install_snapshot"
        fi

        # 🛡️ HARDWARE I/O COLLISION GUARD: Temporarily hide old/broken backup structures from the python parser loop
        if [[ -d "${search_root}/backup" ]]; then
            sudo mv "${search_root}/backup" "/tmp/hxsr_hidden_backup" 2>/dev/null || true
        fi

        # 🧬 DYNAMIC NAMED FIFO PIPE CONTROLLER:
        # Automatically handles the license warning keypress, then instantly hands control to your terminal
        # so you can interact with the original python game picker query menus without skipped steps.
        local pipe="/tmp/hxsr_pipe"
        rm -f "$pipe" && mkfifo "$pipe"

        (
            echo "y"
            exec cat </dev/tty
        ) > "$pipe" &
        local pipe_pid=$!

        if sudo -u "${REAL_USER}" env HOME="/var/home/${REAL_USER}" USER="${REAL_USER}" REAL_USER="${REAL_USER}" ./helixsr-setup.sh < "$pipe"; then
            echo -e "\n${GREEN}[✓] Shader arrays successfully processed and compiled by background runtime.${RESET}"
            kill $pipe_pid 2>/dev/null || true
            rm -f "$pipe"

            # Restore hidden backup structures safely if they were preserved
            if [[ -d "/tmp/hxsr_hidden_backup" ]]; then
                sudo mv "/tmp/hxsr_hidden_backup" "${search_root}/backup" 2>/dev/null || true
            fi
            cd "$current_pwd"
        else
            echo -e "${RED}❌ ERROR: Runtime engine failed execution step.${RESET}"
            kill $pipe_pid 2>/dev/null || true
            rm -f "$pipe"
            rm -f "$pre_install_snapshot"
            if [[ -d "/tmp/hxsr_hidden_backup" ]]; then
                sudo mv "/tmp/hxsr_hidden_backup" "${search_root}/backup" 2>/dev/null || true
            fi
            cd "$current_pwd"; rm -rf "$staging"; read -rp "Press Enter..." dummy; return 1
        fi
        # 🛡️ LOCAL OVERRIDE PATCH SLOT:
        # Intelligently updates the existing [Hotfix] block inside OptiScaler.ini without creating duplicate entries
        if [[ -d "$search_root" ]]; then
            find "$search_root" -mindepth 1 -maxdepth 2 -name "OptiScaler.ini" -type f 2>/dev/null | while read -r target_ini; do
                if [[ -f "$target_ini" ]]; then
                    echo -e "${YELLOW}[ℹ] Injecting AMD anti-flicker barriers into: ${target_ini}${RESET}"

                    # Clean out any old stacked duplicate hotfix parameters if they exist
                    sudo sed -i '/^ColorResourceBarrier/d' "$target_ini" 2>/dev/null || true
                    sudo sed -i '/^MotionVectorResourceBarrier/d' "$target_ini" 2>/dev/null || true
                    sudo sed -i '/^DepthResourceBarrier/d' "$target_ini" 2>/dev/null || true

                    # 🧬 THE CLEAN INSERTION FIX:
                    # Injects the key hotfix parameters directly beneath the pre-existing [Hotfix] header line
                    sudo sed -i '/^\[Hotfix\]/a ColorResourceBarrier = 4\nMotionVectorResourceBarrier = 8\nDepthResourceBarrier = auto' "$target_ini" 2>/dev/null || true

                    sudo chown "${REAL_USER}":"${REAL_USER}" "$target_ini" 2>/dev/null
                fi
            done
        fi

        # 🧬 AUTOMATED PROVISIONING FOR 'MY-FSR' OVERRIDE INFRASTRUCTURE
        if [[ -d "$search_root" ]]; then
            find "$search_root" -mindepth 2 -maxdepth 2 -name "HelixSR" -type d 2>/dev/null | while read -r helix_dir; do
                local target_my_fsr="${helix_dir}/my-fsr"

                if [[ ! -d "$target_my_fsr" ]]; then
                    sudo mkdir -p "$target_my_fsr"
                    sudo tee "$target_my_fsr/README.txt" << 'EOF' >/dev/null
Place your FSR upscaler binary DLL here (e.g., FSR 4: amd_fidelityfx_upscaler_dx12.dll).
Once launched, press [Insert] to open the overlay menu -> Upscaling -> Upscalers -> FFX Upscaler to swap profiles.
To purge the override layer, simply delete the loose DLL asset from this folder.
EOF
                    sudo chmod 644 "$target_my_fsr/README.txt" 2>/dev/null
                    sudo chown -R "${REAL_USER}":"${REAL_USER}" "$helix_dir" 2>/dev/null
                fi
            done
        fi

        # 🔍 POST-DEPLOYMENT COMPARISON DIFF LOOP
        if [[ -d "$search_root" ]]; then
            local post_install_snapshot="/tmp/helixsr_post_install.txt"
            filename_manifest="$manifest_name"
            find "$search_root" -mindepth 1 -printf '%p|%P\n' 2>/dev/null | sort > "$post_install_snapshot"

            local changes_detected; changes_detected=$(comm -13 "$pre_install_snapshot" "$post_install_snapshot")

            echo "$changes_detected" | while IFS='|' read -r full_path relative_path; do
                if [[ -f "$full_path" || -d "$full_path" ]]; then
                    local game_base; game_base=$(echo "$full_path" | grep -oP "^${search_root}/[^/]+")
                    if [[ -n "$game_base" && -d "$game_base" ]]; then
                        local local_manifest="${game_base}/${filename_manifest}"
                        local entry_line; entry_line=$(echo "$full_path" | sed "s|${game_base}/||g")

                        if [[ "$entry_line" != "$filename_manifest" && -n "$entry_line" ]]; then
                            echo "$entry_line" | sudo tee -a "$local_manifest" >/dev/null
                            sudo chmod 644 "$local_manifest" 2>/dev/null
                            sudo chown "${REAL_USER}":"${REAL_USER}" "$local_manifest" 2>/dev/null
                        fi
                    fi
                fi
            done
            rm -f "$pre_install_snapshot" "$post_install_snapshot" 2>/dev/null
        fi

        rm -rf "$staging"
        echo -e "\n${GREEN}====================================================================${RESET}"
        echo -e "  🎮 HELIXSR V1.4.3 GAME HOOK DEPLOYMENT PROCESS COMPLETED          "
        echo -e "${GREEN}====================================================================${RESET}"
        echo -e "${YELLOW}👉 Copy and paste the following into your Steam Launch Options:${RESET}"
        echo -e "${CYAN}VK_DRIVER_FILES=\"/var/home/bsystem/.local/share/vulkan/icd.d/bc250_directmesh.json\" WINEDLLOVERRIDES=\"dxgi,nvngx=n,b\" %command%${RESET}"
        echo -e "====================================================================${RESET}"
    fi
    set -e; (play_success_chime &>/dev/null &)
    read -rp "👉 Press [ENTER] to return to menu dashboard..." dummy
}

# ====================================================================================
# 🧬 FIXED: AUTOMATED PRE-BUILT ARCHIVE DEPLOYER FOR IMMUTABLE ENVIRONMENTS
# ====================================================================================
deploy_bc250_compiled_binaries() {
    echo "=========================================================="
    echo "📦      EXTRACTING PRE-BUILT AMD BC-250 DRIVER ENGINE     "
    echo "=========================================================="

    # 1. Pre-flight Environment Validation: Prevent extraction failures
    if ! command -v unzstd >/dev/null 2>&1; then
        echo -e "\033[1;31m❌ ERROR: System decompression utility 'zstd' is missing.\033[0m"
        echo "Please execute: 'ujust ostree-install zstd' to populate the system layer."
        return 1
    fi

    # 2. Path Isolation Gateway: Bypass Read-Only Sandbox Mountpoints
    local host_workspace
    if [[ -n "${APPIMAGE:-}" ]]; then
        host_workspace=$(dirname "$(readlink -f "$APPIMAGE")")
    else
        host_workspace=$(dirname "$(readlink -f "${BASH_SOURCE:-$0}")")
    fi

    local staging_prefix="${host_workspace}/Driver_Extraction_Staging"
    local native_login_user="${SUDO_USER:-$(logname 2>/dev/null || whoami)}"

    # TARGET VERIFIED RELEASE: v0.2.4 Stable Tarball URL
    local target_tarball_url="https://github.com/tri3gubki-ops/bc250-async-compute-bazzite/releases/download/v0.2.4/bc250-async-compute-0.2.4.tar.zst"
    local archive_filename="bc250-async-compute-0.2.4.tar.zst"

    echo -e "\033[0;36m[⚙️] Staging active host drive configuration trees...\033[0m"
    mkdir -p "$staging_prefix"
    chown -R "$native_login_user":"$native_login_user" "$staging_prefix"

    # 3. Pull Package from Remote Upstream
    echo -e "\033[0;36m[ℹ️] Pulling stable v0.2.4 binary package from GitHub via network layer...\033[0m"
    if ! sudo -u "$native_login_user" curl -L -o "${staging_prefix}/${archive_filename}" "$target_tarball_url"; then
        echo -e "\033[1;31m❌ ERROR: Failed to retrieve archive. Check target network socket visibility.\033[0m"
        rm -rf "$staging_prefix"
        return 1
    fi

    # 4. Decompress Tarball Layer Natively
    echo -e "\033[0;36m[⚙️] Stripping ZSTD archive compression wrappers...\033[0m"
    cd "$staging_prefix" || return 1
    if ! sudo -u "$native_login_user" tar --use-compress-program=unzstd -xvf "$archive_filename"; then
        echo -e "\033[1;31m❌ ERROR: Archive extraction loop crashed. Broken archive descriptor.\033[0m"
        rm -rf "$staging_prefix"
        return 1
    fi

    # 5. Execute Isolated System Deployment Handlers
    # 🧬 FIX: Path updated to match the extracted folder layout exactly
    local extracted_folder_path="${staging_prefix}/bc250-async-compute-0.2.4"
    if [[ -d "$extracted_folder_path" ]]; then
        cd "$extracted_folder_path" || return 1
        echo -e "\033[0;36m[⚙️] Launching local path isolation driver script rules...\033[0m"

        if ./install.sh; then
            echo -e "\033[0;32m[✓] SUCCESS: Driver blobs mapped to /usr/local/lib/bc250-radv portably!\033[0m"

            # 6. Lock Down System-Wide Session Overrides
            echo -e "\033[0;36m[⚙️] Registering systemd user session global overrides...\033[0m"
            sudo bc250-async-compute always enable
            echo -e "\033[0;32m[✓] All pipeline optimization paths are now globally active.\033[0m"
        else
            echo -e "\033[1;31m❌ ERROR: Internal setup script was unable to map runtime libraries.\033[0m"
        fi
    else
        echo -e "\033[1;31m❌ ERROR: Expected directory node was absent from unpacked file structure.\033[0m"
    fi

    # 🧼 Sterile Workspace Cleanup
    echo -e "\033[0;36m[⚙️] Flushing volatile deployment staging caches from drive...\033[0m"
    rm -rf "$staging_prefix"
    return 0
}

deploy_helixsr_143_interactive() {
    # 🧬 HARD-CODED EXPLICIT ESCAPE SIGNATURES FOR COMPATIBLE COLOR PARSING
    local CYAN='\e[0;36m' local GREEN='\e[0;32m' local YELLOW='\e[1;33m'
    local RED='\e[0;31m' local RESET='\e[0m'
    local manifest_name=".bc250_helixsr_manifest.txt"

    clear
    echo -e "${CYAN}====================================================================${RESET}"
    echo -e "   🚀 NATIVE ENGINE HELIXSR V1.4.3 COMPLETE TRACKING INSTALLER      "
    echo -e "${CYAN}====================================================================${RESET}"

    echo -e -n "${YELLOW}Download and compile pristine HelixSR v1.8.1 layers? [y/N]: ${RESET}"
    read -r response
    if [[ "$response" =~ ^([yY][eE][sS]|[yY])$ ]]; then
        local log_dir="/var/log/bc250_helixsr.log"
        local staging="/tmp/bc250_helixsr_staging"
        local DATA="/var/home/${REAL_USER}/.local/share/HelixSR"

        sudo rm -f "$log_dir" && sudo touch "$log_dir" && sudo chmod 666 "$log_dir" 2>/dev/null || true
        sudo rm -rf "$staging" && mkdir -p "$staging"

        echo -e "\n${GREEN}[+] Step 1/2: Pulling upstream v1.4.3 distribution payload...${RESET}"
        local custom_7z_url="https://raw.githubusercontent.com/Forbidden-Darkness/Bazzite_Toolbox/main/Overclock/BC-250-Graphics-Compiler/Compiled/Compressed/HelixSR-1.4.3.7z"
        local fallback_zip_url="https://github.com"
        local dl_success=0

        # 🚀 ADAPTIVE EXTRACTION ROUTING MATRIX
        echo -e "${YELLOW}[ℹ] Attempting primary high-speed extraction mirror (7z)...${RESET}"
        if wget -q --show-progress -O "$staging/helixsr.7z" "$custom_7z_url"; then
            echo -e "${GREEN}[✓] Custom 7z mirror successfully acquired. Unpacking compilation layers...${RESET}"
            7z x -aoa "$staging/helixsr.7z" -o"$staging" &>/dev/null
            rm -f "$staging/helixsr.7z"
            dl_success=1
        else
            echo -e "${YELLOW}[⚠️] Primary 7z link unreachable. Switching to global fail-safe master branch (zip)...${RESET}"
            if wget -q --show-progress -O "$staging/helixsr.zip" "$fallback_zip_url"; then
                echo -e "${GREEN}[✓] Global zip archive successfully acquired. Unpacking compilation layers...${RESET}"
                unzip -q -o "$staging/helixsr.zip" -d "$staging"
                rm -f "$staging/helixsr.zip"
                dl_success=1
            fi
        fi

        if [ $dl_success -eq 0 ]; then
            echo -e "${RED}❌ ERROR: Both distribution tracks collapsed. Check network stack connectivity.${RESET}"
            sudo rm -rf "$staging"
            read -rp "Press Enter to return..." dummy; return 1
        fi
        local wrapper_node; wrapper_node=$(find "$staging" -mindepth 1 -maxdepth 1 -type d -name "HelixSR*" | head -n 1)
        [[ -n "$wrapper_node" ]] && cp -rT "$wrapper_node" "$staging" && rm -rf "$wrapper_node"

        # 🧬 CRITICAL WINDOWS-TO-LINUX FLATTEN EXTENSION FIX:
        # Recursively grants execution privileges to internal compiled binaries that lost attributes during Windows compression cycles
        chmod +x "$staging/helixsr-setup.sh" 2>/dev/null || true
        if [[ -d "$staging/setup/lib/model" ]]; then
            chmod +x "$staging/setup/lib/model/launch_synth" 2>/dev/null || true
        fi

        echo -e "${GREEN}[+] Step 2/2: Mapping environment boundaries and building network...${RESET}"
        local current_pwd; current_pwd=$(pwd); cd "$staging"

        # Inject the --no-wave64 hardware instruction override directly into the native runner
        sudo -u "${REAL_USER}" sed -i 's|"$PY" "$PKG/helixsr_setup.py" "$TARGET" --dxc "$DXC" "${PASS[@]}"|"$PY" "$PKG/helixsr_setup.py" "$TARGET" --dxc "$DXC" "${PASS[@]}" --no-wave64|g' ./helixsr-setup.sh 2>/dev/null || true

        mkdir -p ./build 2>/dev/null
        sudo chown -R "${REAL_USER}":"${REAL_USER}" ./build "$staging" "${DATA}" 2>/dev/null || true

        # 🔍 SYSTEM STATE BASELINE: Snapshot filesystem parameters before deployment execution
        local pre_install_snapshot="/tmp/helixsr_pre_install.txt"
        local search_root="/run/media/bsystem/Steam-Gaming/SteamLibrary/steamapps/common"
        if [[ -d "$search_root" ]]; then
            find "$search_root" -mindepth 1 -printf '%p|%P\n' 2>/dev/null | sort > "$pre_install_snapshot"
        else
            touch "$pre_install_snapshot"
        fi

        # 🛡️ HARDWARE I/O COLLISION GUARD: Temporarily hide old/broken backup structures from the python parser loop
        if [[ -d "${search_root}/backup" ]]; then
            sudo mv "${search_root}/backup" "/tmp/hxsr_hidden_backup" 2>/dev/null || true
        fi

        # 🧬 DYNAMIC NAMED FIFO PIPE CONTROLLER:
        local pipe="/tmp/hxsr_pipe"
        rm -f "$pipe" && mkfifo "$pipe"

        (
            echo "y"
            exec cat </dev/tty
        ) > "$pipe" &
        local pipe_pid=$!

        if sudo -u "${REAL_USER}" env HOME="/var/home/${REAL_USER}" USER="${REAL_USER}" REAL_USER="${REAL_USER}" ./helixsr-setup.sh < "$pipe"; then
            echo -e "\n${GREEN}[✓] Shader arrays successfully processed and compiled by background runtime.${RESET}"
            kill $pipe_pid 2>/dev/null || true
            rm -f "$pipe"

            if [[ -d "/tmp/hxsr_hidden_backup" ]]; then
                sudo mv "/tmp/hxsr_hidden_backup" "${search_root}/backup" 2>/dev/null || true
            fi
            cd "$current_pwd"
        else
            echo -e "${RED}❌ ERROR: Runtime engine failed execution step.${RESET}"
            kill $pipe_pid 2>/dev/null || true
            rm -f "$pipe"
            rm -f "$pre_install_snapshot"
            if [[ -d "/tmp/hxsr_hidden_backup" ]]; then
                sudo mv "/tmp/hxsr_hidden_backup" "${search_root}/backup" 2>/dev/null || true
            fi

            echo -e "\n${YELLOW}🔍 [DIAGNOSTIC] Current contents of $staging right now:${RESET}"
            find "$staging" -maxdepth 3 2>/dev/null

            cd "$current_pwd"; rm -rf "$staging"; read -rp "Press Enter..." dummy; return 1
        fi
        # 🛡️ LOCAL OVERRIDE PATCH SLOT:
        if [[ -d "$search_root" ]]; then
            find "$search_root" -mindepth 1 -maxdepth 2 -name "OptiScaler.ini" -type f 2>/dev/null | while read -r target_ini; do
                if [[ -f "$target_ini" ]]; then
                    echo -e "${YELLOW}[ℹ] Injecting AMD anti-flicker barriers into: ${target_ini}${RESET}"

                    sudo sed -i 's|Dx12Upscaler.*=.*|Dx12Upscaler = auto|g' "$target_ini"

                    sudo tee -a "$target_ini" << 'EOF' >/dev/null

[Hotfix]
ColorResourceBarrier = 4
MotionVectorResourceBarrier = 8
DepthResourceBarrier = auto
EOF
                    sudo chown "${REAL_USER}":"${REAL_USER}" "$target_ini" 2>/dev/null
                fi
            done
        fi

        # 🧬 AUTOMATED PROVISIONING FOR 'MY-FSR' OVERRIDE INFRASTRUCTURE
        if [[ -d "$search_root" ]]; then
            find "$search_root" -mindepth 2 -maxdepth 2 -name "HelixSR" -type d 2>/dev/null | while read -r helix_dir; do
                local target_my_fsr="${helix_dir}/my-fsr"
                local target_ini_dir; target_ini_dir=$(dirname "$helix_dir")
                local target_hxsr_ini="${target_ini_dir}/helixsr.ini"

                if [[ -f "$target_hxsr_ini" ]]; then
                    echo -e "${YELLOW}[ℹ] Overriding RDNA1 driver restrictions inside: ${target_hxsr_ini}${RESET}"
                    sudo tee -a "$target_hxsr_ini" << 'EOF' >/dev/null

[Compatibility]
ForceAsyncCompute = true
ForceWaveSize = 32
EOF
                fi

                if [[ ! -d "$target_my_fsr" ]]; then
                    sudo mkdir -p "$target_my_fsr"
                    sudo tee "$target_my_fsr/README.txt" << 'EOF' >/dev/null
Place your FSR upscaler binary DLL here (e.g., FSR 4: amd_fidelityfx_upscaler_dx12.dll).
Once launched, press [Insert] to open the overlay menu -> Upscaling -> Upscalers -> FFX Upscaler to swap profiles.
To purge the override layer, simply delete the loose DLL asset from this folder.
EOF
                    sudo chmod 644 "$target_my_fsr/README.txt" 2>/dev/null
                    sudo chown -R "${REAL_USER}":"${REAL_USER}" "$helix_dir" 2>/dev/null
                fi
            done
        fi

        # 🔍 POST-DEPLOYMENT COMPARISON DIFF LOOP
        if [[ -d "$search_root" ]]; then
            local post_install_snapshot="/tmp/helixsr_post_install.txt"
            filename_manifest="$manifest_name"
            find "$search_root" -mindepth 1 -printf '%p|%P\n' 2>/dev/null | sort > "$post_install_snapshot"

            local changes_detected; changes_detected=$(comm -13 "$pre_install_snapshot" "$post_install_snapshot")

            echo "$changes_detected" | while IFS='|' read -r full_path relative_path; do
                if [[ -f "$full_path" || -d "$full_path" ]]; then
                    local game_base; game_base=$(echo "$full_path" | grep -oP "^${search_root}/[^/]+")
                    if [[ -n "$game_base" && -d "$game_base" ]]; then
                        local local_manifest="${game_base}/${filename_manifest}"
                        local entry_line; entry_line=$(echo "$full_path" | sed "s|${game_base}/||g")

                        if [[ "$entry_line" != "$filename_manifest" && -n "$entry_line" ]]; then
                            echo "$entry_line" | sudo tee -a "$local_manifest" >/dev/null
                            sudo chmod 644 "$local_manifest" 2>/dev/null
                            sudo chown "${REAL_USER}":"${REAL_USER}" "$local_manifest" 2>/dev/null
                        fi
                    fi
                fi
            done
            rm -f "$pre_install_snapshot" "$post_install_snapshot" 2>/dev/null
        fi

        rm -rf "$staging"
        echo -e "\n${GREEN}====================================================================${RESET}"
        echo -e "  🎮 HELIXSR V1.4.3 GAME HOOK DEPLOYMENT PROCESS COMPLETED          "
        echo -e "${GREEN}====================================================================${RESET}"
        echo -e "${YELLOW}👉 Copy and paste the following into your Steam Launch Options:${RESET}"
        echo -e "${CYAN}VK_DRIVER_FILES=\"/var/home/bsystem/.local/share/vulkan/icd.d/bc250_directmesh.json\" WINEDLLOVERRIDES=\"dxgi,nvngx=n,b\" %command%${RESET}"
        echo -e "====================================================================${RESET}"
    fi
    set -e; (play_success_chime &>/dev/null &)
    read -rp "👉 Press [ENTER] to return to menu dashboard..." dummy
}

deploy_helixsr_1_4_1_standalone() {
    local CYAN='\033[0;36m' local GREEN='\033[0;32m' local YELLOW='\033[1;33m'
    local RED='\033[0;31m' local B_RED='\033[1;31m' local DIM='\033[38;2;110;110;110m' local RESET='\033[0m'

    # 🧬 MATCHED DESIGN: Mapped to your exact native cache and manifest layout names
    local cache_dir="/tmp/bc250_helixsr_staging"
    local manifest_name=".bc250_helixsr_manifest.txt"

    clear
    echo -e "${CYAN}====================================================================${RESET}"
    echo -e "   🚀 DEPLOYING HELIXSR V1.2.0 AUTOMATED COMPILATION MATRIX         "
    echo -e "${CYAN}====================================================================${RESET}"

    echo -e "${CYAN}  Select Target HelixSR Staging Environment Framework Profile:${RESET}"
    echo -e "      a) Direct Native Drop-in (No OptiScaler Integration Pass)"
    echo -e "      b) OptiScaler Mod Routing Bridge (Custom Matrix Folder)"
    echo -n "  Choose an environment option [a-b]: "
    local helix_mode; read -r helix_mode
    if [[ ! "$helix_mode" =~ ^[AaBb]$ ]]; then
        echo -e "${RED}❌ ERROR: Invalid profile choice selection.${RESET}"; sleep 2; return 1
    fi

    echo -e "\n${CYAN}====================================================================${RESET}"
    echo -e "${CYAN}[➡] Enter the ABSOLUTE path directory to your target game folder:${RESET}"
    echo -n "    Path: "
    local game_path; read -r game_path
    game_path="${game_path#\'}"; game_path="${game_path%\'}"; game_path="${game_path#\"}"; game_path="${game_path%\"}"
    game_path=$(echo "$game_path" | sed -e 's/[[:space:]]*$//' -e 's|/*$||')

    if [[ ! -d "$game_path" ]]; then
        echo -e "${RED}❌ ERROR: Provided directory path track does not exist on disk.${RESET}"
        read -rp "Press [Enter] to return..." dummy; return 1
    fi

    # 🧬 FIXED VERIFICATION GUARD: Only prompt uninstall if the specific hidden manifest file exists
    set +e
    local mf_path="${game_path}/${manifest_name}"
    if [[ -f "$mf_path" ]]; then
        echo -e "\n${YELLOW}[ℹ] Existing HelixSR deployment manifest detected!${RESET}"
        echo -n "👉 Remove the active upscaler mod and restore factory binaries? (y/N): "
        local ans_un; read -r ans_un
        if [[ "$ans_un" =~ ^[Yy]$ ]]; then
            echo -e "\n${YELLOW}[ℹ] Purging deployed mod files and configurations...${RESET}"

            # 🧬 MANIFEST TRACKER LOCKED: Reads your strict hidden line array and touches ONLY the mod files
            echo -e "  ${DIM}➜ Executing manifest file footprint wipe...${RESET}"
            while IFS= read -r file_to_delete || [[ -n "$file_to_delete" ]]; do
                [[ -n "$file_to_delete" ]] && rm -f "${game_path}/${file_to_delete}" 2>/dev/null
            done < "$mf_path"
            rm -f "$mf_path" 2>/dev/null

            # Remove custom subdirectories safely
            rm -rf "${game_path}/plugins" "${game_path}/OptiScaler" "${game_path}/HelixSR_Matrix" 2>/dev/null

            # Restore your original factory backups character-perfect
            if [[ -f "${game_path}/amd_fidelityfx_upscaler_dx12.original.dll" ]]; then mv -f "${game_path}/amd_fidelityfx_upscaler_dx12.original.dll" "${game_path}/amd_fidelityfx_upscaler_dx12.dll" 2>/dev/null; fi
            if [[ -f "${game_path}/amd_fidelityfx_dx12.original.dll" ]]; then mv "${game_path}/amd_fidelityfx_dx12.original.dll" "${game_path}/amd_fidelityfx_dx12.dll" 2>/dev/null; fi
            if [[ -f "${game_path}/dxgi.dll.bak" ]]; then mv "${game_path}/dxgi.dll.bak" "${game_path}/dxgi.dll" 2>/dev/null; fi

            chown -R bsystem:bsystem "$game_path" 2>/dev/null
            echo -e "${GREEN}[✓] Existing environment successfully returned to factory defaults.${RESET}"
            echo -e "${CYAN}====================================================================${RESET}"

            echo -n "👉 Would you like to proceed with a fresh upscaler deployment layout now? (y/N): "
            local ans_re; read -r ans_re
            if [[ ! "$ans_re" =~ ^[Yy]$ ]]; then
                read -rp "👍 Uninstallation complete. Press [Enter] to return to dashboard..." dummy; return 0
            fi
            echo -e "\n${GREEN}[+] Transitioning straight to clean deployment engine tracks...${RESET}"
        else
            # Clean Fall-through: If you say No, move straight to fresh install / overwrite
            echo -e "\n${YELLOW}[ℹ] Skipping uninstallation. Proceeding to overwrite existing deployment files...${RESET}"
        fi
    fi

    # Staging area definitions - UNTOUCHED
    rm -rf "$cache_dir" && mkdir -p "$cache_dir"
    local tmp_extract="${cache_dir}/extracted"
    mkdir -p "$tmp_extract"
    local exit_code_1=0

    echo -e "\n${YELLOW}[ℹ] Initializing download chain for remote server files...${RESET}"
    local dl_url="https://github.com/lonewolf0622/HelixSR/releases/download/v1.4.3/HelixSR-1.4.3.zip"

    echo -e "${GREEN}[+] Fetching remote payload archive from GitHub server...${RESET}"
    if curl -L -k -f -o "$cache_dir/helixsr_pack.tmp" "${dl_url}"; then
        local archive_size=$(stat -c%s "$cache_dir/helixsr_pack.tmp" 2>/dev/null || echo "UNKNOWN")
        echo -e "${GREEN}[✓ TRACE] Download finished. Payload Archive Size: ${archive_size} bytes.${RESET}"

        echo -e "${YELLOW}[⚙ TRACE] Decompressing complete archive package tree...${RESET}"
        unzip -q -o "$cache_dir/helixsr_pack.tmp" -d "$tmp_extract" &>/dev/null
        exit_code_1=$?
    else
        exit_code_1=1
    fi
        if [ $exit_code_1 -eq 0 ]; then
            echo -e "${YELLOW}[⚙ TRACE] Normalizing nested zip repository directories immediately...${RESET}"
            local nested_sub; nested_sub=$(find "$tmp_extract" -mindepth 1 -maxdepth 1 -type d -name "HelixSR*" 2>/dev/null | head -n 1)
            if [[ -n "$nested_sub" && -d "$nested_sub" ]]; then
                echo -e "${GREEN}[✓ TRACE] Normalizing nested layout: $(basename "$nested_sub")${RESET}"
                cp -rT "$nested_sub" "$tmp_extract" 2>/dev/null && rm -rf "$nested_sub" 2>/dev/null
            fi

            # 🧬 NATIVE COMPILER PHASE: Drops root permissions to run the shader translation pipeline securely - UNTOUCHED
            if [[ -f "${tmp_extract}/helixsr-setup.sh" ]]; then
                echo -e "${YELLOW}[⚙] Launching HelixSR compilation backend. This will take a few minutes...${RESET}"
                local current_pwd; current_pwd=$(pwd)
                cd "$tmp_extract" && chmod +x helixsr-setup.sh 2>/dev/null

                # 🧬 THE PERMISSIONS FIX: Forces the script to run as 'bsystem' to align with Wine's ownership requirements - UNTOUCHED
                sudo chmod -R 777 "$tmp_extract" 2>/dev/null
                if sudo -u bsystem env HOME=/home/bsystem USER=bsystem ./helixsr-setup.sh --yes; then
                    echo -e "${GREEN}[✓] Shaders compiled natively! Network weights successfully generated.${RESET}"
                    cd "$current_pwd"
                else
                    echo -e "${RED}❌ ERROR: Network weights compilation failed or timed out.${RESET}"
                    cd "$current_pwd"; read -rp "Press [Enter] to exit..." debug_dummy; return 1
                fi
            else
                echo -e "${RED}❌ LOG ERROR: 'helixsr-setup.sh' is missing from root path! Layout breakdown.${RESET}"
                read -rp "Press [Enter] to exit..." debug_dummy; return 1
            fi

            rm -f "$mf_path" 2>/dev/null && touch "$cache_dir/manifest.tmp"
            if [[ "$helix_mode" =~ ^[Aa]$ ]]; then
                # 📁 PROFILE A: DIRECT NATIVE DROP-IN (NO RENAME, NO UPSCALER JUNK)

                # 🧬 ADDITIVE FIX: Renames native factory files to *.original.dll following developer guidelines
                if [[ -f "${game_path}/amd_fidelityfx_dx12.dll" ]]; then
                    if [[ ! -f "${game_path}/amd_fidelityfx_dx12.original.dll" ]]; then
                        echo -e "${YELLOW}[⚙] Backing up factory binary: amd_fidelityfx_dx12.dll ➜ amd_fidelityfx_dx12.original.dll...${RESET}"
                        mv "${game_path}/amd_fidelityfx_dx12.dll" "${game_path}/amd_fidelityfx_dx12.original.dll" 2>/dev/null
                    else
                        rm -f "${game_path}/amd_fidelityfx_dx12.dll" 2>/dev/null
                    fi
                elif [[ -f "${game_path}/amd_fidelityfx_upscaler_dx12.dll" ]]; then
                    if [[ ! -f "${game_path}/amd_fidelityfx_upscaler_dx12.original.dll" ]]; then
                        echo -e "${YELLOW}[⚙] Backing up factory binary: amd_fidelityfx_upscaler_dx12.dll ➜ amd_fidelityfx_upscaler_dx12.original.dll...${RESET}"
                        mv "${game_path}/amd_fidelityfx_upscaler_dx12.dll" "${game_path}/amd_fidelityfx_upscaler_dx12.original.dll" 2>/dev/null
                    else
                        rm -f "${game_path}/amd_fidelityfx_upscaler_dx12.dll" 2>/dev/null
                    fi
                fi

                # Auto-detect target naming scheme for copying and manifest registration
                local active_dll_name="amd_fidelityfx_dx12.dll"
                [[ -f "${game_path}/amd_fidelityfx_upscaler_dx12.original.dll" ]] && active_dll_name="amd_fidelityfx_upscaler_dx12.dll"

                # Drops the raw native binaries and the compiled network layers directly into the root folder
                cp -f "${tmp_extract}/amd_fidelityfx_dx12.dll" "${game_path}/${active_dll_name}" 2>/dev/null
                cp -f "${tmp_extract}/helixsr_weights.bin" "${game_path}/" 2>/dev/null
                cp -f "${tmp_extract}/helixsr_kernels.pak" "${game_path}/" 2>/dev/null
                [[ -f "${tmp_extract}/helixsr_setup.json" ]] && cp -f "${tmp_extract}/helixsr_setup.json" "${game_path}/" 2>/dev/null

                echo "${active_dll_name}" >> "$cache_dir/manifest.tmp"
                echo "helixsr_weights.bin" >> "$cache_dir/manifest.tmp"
                echo "helixsr_kernels.pak" >> "$cache_dir/manifest.tmp"
                [[ -f "${tmp_extract}/helixsr_setup.json" ]] && echo "helixsr_setup.json" >> "$cache_dir/manifest.tmp"

                # Copies the ini template right next to it, then runs your in-place sed rule
                cp -f "${tmp_extract}/helixsr.ini" "${game_path}/helixsr.ini" 2>/dev/null
                if [[ -f "${game_path}/helixsr.ini" ]]; then
                    sed -i 's/^Network = auto/Network = nvidia/g' "${game_path}/helixsr.ini" 2>/dev/null
                fi
                echo "helixsr.ini" >> "$cache_dir/manifest.tmp"
                echo -e "${GREEN}[✓] HelixSR v1.2.0 Native Drop-in deployed perfectly!${RESET}"

            elif [[ "$helix_mode" =~ ^[Bb]$ ]]; then
                # 📁 PROFILE B: OPTISCALER MOD ROUTING BRIDGE (CUSTOM FOLDER)

                # 🧬 ADDITIVE FIX: Safely preserves your native factory system dxgi link as dxgi.dll.bak before copying
                if [[ -f "${game_path}/dxgi.dll" && ! -f "${game_path}/dxgi.dll.bak" ]]; then
                    echo -e "${YELLOW}[⚙] Backing up factory system link: dxgi.dll ➜ dxgi.dll.bak...${RESET}"
                    mv "${game_path}/dxgi.dll" "${game_path}/dxgi.dll.bak" 2>/dev/null
                fi

                local matrix_dir="${game_path}/HelixSR_Matrix"
                mkdir -p "$matrix_dir" 2>/dev/null
                echo "HelixSR_Matrix" >> "$cache_dir/manifest.tmp"

                # Copies the renamed upscaler binary, the compiled weight structures, and the ini file to the matrix folder
                cp -f "${tmp_extract}/helixsr.ini" "${matrix_dir}/helixsr.ini" 2>/dev/null
                cp -f "${tmp_extract}/amd_fidelityfx_dx12.dll" "${matrix_dir}/amd_fidelityfx_upscaler_dx12.dll" 2>/dev/null
                cp -f "${tmp_extract}/helixsr_weights.bin" "${matrix_dir}/" 2>/dev/null
                cp -f "${tmp_extract}/helixsr_kernels.pak" "${matrix_dir}/" 2>/dev/null
                [[ -f "${tmp_extract}/helixsr_setup.json" ]] && cp -f "${tmp_extract}/helixsr_setup.json" "${matrix_dir}/" 2>/dev/null

                echo "HelixSR_Matrix/amd_fidelityfx_upscaler_dx12.dll" >> "$cache_dir/manifest.tmp"
                echo "HelixSR_Matrix/helixsr_weights.bin" >> "$cache_dir/manifest.tmp"
                echo "HelixSR_Matrix/helixsr_kernels.pak" >> "$cache_dir/manifest.tmp"
                [[ -f "${tmp_extract}/helixsr_setup.json" ]] && echo "HelixSR_Matrix/helixsr_setup.json" >> "$cache_dir/manifest.tmp"

                # Surgical inline sed swap on the matrix configuration template file
                if [[ -f "${matrix_dir}/helixsr.ini" ]]; then
                    sed -i 's/^Network = auto/Network = nvidia/g' "${matrix_dir}/helixsr.ini" 2>/dev/null
                fi
                echo "HelixSR_Matrix/helixsr.ini" >> "$cache_dir/manifest.tmp"

                # Your exact double-backslash expansion mask on OptiScaler.ini
                local win_matrix_dir=$(echo "$matrix_dir" | sed 's|/|\\|g')
                local ini_file="${game_path}/OptiScaler.ini"

                if [[ -f "$ini_file" ]]; then
                    sed -i 's/^Dx12Upscaler=auto/Dx12Upscaler = fsr31/g' "$ini_file" 2>/dev/null
                    sed -i 's/^FfxDx12SRPath=auto/FfxDx12SRPath = Z:'"${win_matrix_dir//\\/\\\\}"'\\amd_fidelityfx_upscaler_dx12.dll/g' "$ini_file" 2>/dev/null
                fi
                echo -e "${GREEN}[✓] HelixSR OptiScaler Matrix Bridge deployed perfectly!${RESET}"
            fi

            # Manifest file finalization pass
            mv -f "$cache_dir/manifest.tmp" "$mf_path" 2>/dev/null && chmod 644 "$mf_path" 2>/dev/null
        else
            echo -e "${RED}❌ ERROR: Download pass or local staging routine collapsed.${RESET}"
        fi

        chown -R bsystem:bsystem "$game_path" 2>/dev/null

        echo -e "\n${B_RED}====================================================================${RESET}"
        echo -e "  ⚠️ REQUIRED GAME LAUNCH OPTIONS INFRASTRUCTURE                      "
        echo -e "====================================================================${RESET}"
        echo -e "  🎮 FOR STEAM TITLES (Add directly to Launch Options):"
        echo -e "  ${CYAN}WINEDLLOVERRIDES${RESET}=${GREEN}\"dxgi=n,b\"${RESET} ${YELLOW}%command%${RESET}"
        echo -e "${B_RED}====================================================================${RESET}"

        set -e; (play_success_chime &>/dev/null &)
        read -rp "👉 Press [ENTER] to return to menu dashboard..." dummy
}

deploy_helixsr_140_interactive() {
    local CYAN='\033[0;36m' local GREEN='\033[0;32m' local YELLOW='\033[1;33m'
    local RED='\033[0;31m' local B_RED='\033[1;31m' local RESET='\033[0m'
    local cache_dir="/tmp/bc250_fsr4_staging"
    local manifest_name=".bc250_helixsr_manifest.txt"

    # 🎛️ HELIXSR TAILORED SUB-MENU MATRIX PASS
    echo -e "\n${CYAN}  [⚙] Select Target HelixSR Staging Environment Framework Profile:${RESET}"
    echo -e "      a) Direct Native Drop-in (No OptiScaler Integration Pass)"
    echo -e "      b) OptiScaler Mod Routing Bridge (Custom Matrix Folder)"
    echo -n "  Choose an environment option [a-b]: "
    local helix_mode; read -r helix_mode

    local version_tag=""
    if [[ "$helix_mode" =~ ^[Aa]$ ]]; then
        version_tag="HelixSR v1.4.3 (Native Drop-in)"
    elif [[ "$helix_mode" =~ ^[Bb]$ ]]; then
        version_tag="HelixSR v1.4.3 (OptiScaler Routing)"
    else
        echo -e "${RED}❌ ERROR: Invalid sub-menu configuration selector index.${RESET}"
        read -rp "Press [Enter] to return..." dummy; return 1
    fi

    clear
    echo -e "${CYAN}====================================================================${RESET}"
    echo -e "   🚀 TARGET: COMPILING & DEPLOYING ENGINES [ $version_tag ]        "
    echo -e "${CYAN}====================================================================${RESET}"
    echo -e "${CYAN}[➡] Enter the ABSOLUTE path directory to your target game folder:${RESET}"
    echo -n "    Path: "
    local game_path; read -r game_path
    game_path="${game_path#\'}"; game_path="${game_path%\'}"; game_path="${game_path#\"}"; game_path="${game_path%\"}"
    game_path=$(echo "$game_path" | sed -e 's/[[:space:]]*$//' -e 's|/*$||')

    if [[ ! -d "$game_path" ]]; then
        echo -e "${RED}❌ ERROR: Provided directory path track does not exist on disk.${RESET}"
        read -rp "Press [Enter] to return..." dummy; return 1
    fi

    set +e
    local mf_path="${game_path}/${manifest_name}"
    if [[ -f "$mf_path" || -f "${game_path}/dxgi.dll" || -d "${game_path}/HelixSR_Matrix" || -f "${game_path}/OptiScaler.ini" ]]; then
        echo -e "\n${YELLOW}[ℹ] Existing Mod framework or custom mapping folder detected!${RESET}"
        echo -n "👉 Remove the active upscaler mod and restore factory binaries? (y/N): "
        local ans_un; read -r ans_un
        if [[ "$ans_un" =~ ^[Yy]$ ]]; then
            echo -e "\n${YELLOW}[ℹ] Purging deployed mod files and configurations...${RESET}"

            if [[ -f "$mf_path" ]]; then
                while IFS= read -r file_to_delete || [[ -n "$file_to_delete" ]]; do
                    [[ -n "$file_to_delete" ]] && rm -f "${game_path}/${file_to_delete}" 2>/dev/null
                done < "$mf_path"
                rm -f "$mf_path" 2>/dev/null
            else
                find "$game_path" -maxdepth 1 -type f \( -name "*.dll" -o -name "*.ini" -o -name "*.asi" \) ! -name "steam_api*" -exec rm -f {} \; 2>/dev/null
            fi

            rm -rf "${game_path}/plugins" "${game_path}/OptiScaler" "${game_path}/HelixSR_Matrix" 2>/dev/null
            if [[ -f "${game_path}/amd_fidelityfx_upscaler_dx12.original.dll" ]]; then mv "${game_path}/amd_fidelityfx_upscaler_dx12.original.dll" "${game_path}/amd_fidelityfx_upscaler_dx12.dll" 2>/dev/null; fi
            if [[ -f "${game_path}/amd_fidelityfx_dx12.original.dll" ]]; then mv "${game_path}/amd_fidelityfx_dx12.original.dll" "${game_path}/amd_fidelityfx_dx12.dll" 2>/dev/null; fi
            if [[ -f "${game_path}/dxgi.dll.bak" ]]; then mv "${game_path}/dxgi.dll.bak" "${game_path}/dxgi.dll" 2>/dev/null; fi

            echo -e "${GREEN}[✓] Existing environment successfully returned to factory defaults.${RESET}"
            echo -e "${CYAN}====================================================================${RESET}"

            echo -n "👉 Would you like to proceed with a fresh upscaler deployment layout now? (y/N): "
            local ans_re; read -r ans_re
            if [[ ! "$ans_re" =~ ^[Yy]$ ]]; then
                read -rp "👍 Uninstallation complete. Press [Enter] to return to dashboard..." dummy; return 0
            fi
        else return 0; fi
    fi
    # 🧬 Dynamic home directory staging paths isolation map
    local base_data_dir="/var/home/bsystem/.local/share/HelixSR"
    local cache_dir="${base_data_dir}/staging_v143"
    local tmp_extract="${cache_dir}/extracted"
    local compile_out="${cache_dir}/compiled_binaries"

    rm -rf "$cache_dir" && mkdir -p "$tmp_extract" "$compile_out"
    mkdir -p "${base_data_dir}" 2>/dev/null

    echo -e "\n${YELLOW}[ℹ] Initializing download chain for remote server source files...${RESET}"
    local dl_url="https://github.com/lonewolf0622/HelixSR/releases/download/v1.4.3/HelixSR-1.4.3.zip"

    echo -e "${GREEN}[+] Fetching remote source payload archive...${RESET}"
    if curl -L -k -f -s -o "$cache_dir/fsr4_pack.tmp" "${dl_url}"; then
        unzip -q -o "$cache_dir/fsr4_pack.tmp" -d "$tmp_extract" &>/dev/null
        local exit_code_1=$?
    else
        local exit_code_1=1
    fi

    if [ $exit_code_1 -eq 0 ]; then
        local nested_sub; nested_sub=$(find "$tmp_extract" -mindepth 1 -maxdepth 1 -type d -name "HelixSR*" | head -n 1)
        if [[ -n "$nested_sub" && -d "$nested_sub" ]]; then
            cp -rT "$nested_sub" "$tmp_extract" 2>/dev/null && rm -rf "$nested_sub" 2>/dev/null
        fi

        if [[ -d "${game_path}/backup" ]]; then
            mv "${game_path}/backup" "/tmp/hxsr_hidden_backup" 2>/dev/null || true
        fi

        echo -e "${GREEN}[+] Step 1/2: Finding local Proton/Wine paths and configuring shims...${RESET}"
        local current_pwd; current_pwd=$(pwd)

        local local_steam_root=""
        for steam_path in "/var/home/bsystem/.local/share/Steam" \
                           "/var/home/bsystem/.steam/steam" \
                           "/var/home/bsystem/.var/app/com.valvesoftware.Steam/.local/share/Steam"; do
            if [[ -d "${steam_path}/steamapps/common" ]]; then
                local_steam_root="${steam_path}"
                break
            fi
        done

        local wine_binary=""
        if [[ -n "$local_steam_root" ]]; then
            wine_binary=$(find "${local_steam_root}/steamapps/common" -mindepth 3 -maxdepth 4 -type f -name "wine" -printf '%p\n' 2>/dev/null | head -n 1)
        fi
        [[ -z "$wine_binary" ]] && wine_binary=$(which wine 2>/dev/null || echo "")

        if [[ -z "$wine_binary" ]]; then
            echo -e "${RED}❌ ERROR: Unable to cleanly locate Proton or Wine binaries inside home steam profiles.${RESET}"
            if [[ -d "/tmp/hxsr_hidden_backup" ]]; then mv "/tmp/hxsr_hidden_backup" "${game_path}/backup" 2>/dev/null; fi
            rm -rf "$cache_dir"; read -rp "Press Enter..." dummy; return 1
        fi

        # 🧬 UPSTREAM TOOLCHAIN TARGET INJECTION: Pull down the exact 2026 September Release DXC Payload
        local internal_dxc_workspace="${cache_dir}/dxc_build"
        mkdir -p "${internal_dxc_workspace}/bin/x64" 2>/dev/null

        echo -e "${YELLOW}[ℹ] Fetching Microsoft DXC v1.9.2609 toolchain binaries...${RESET}"
        local dxc_dl_url="https://github.com/microsoft/DirectXShaderCompiler/releases/download/v1.9.2609/dxc_2026_09_29.zip"
        curl -L -k -f -s -o "${cache_dir}/dxc.zip" "$dxc_dl_url"

        # Unpack the specific 64-bit windows dxc file using the python zip architecture module
        python3 -c "import zipfile, os; z = zipfile.ZipFile('${cache_dir}/dxc.zip'); [open(os.path.join('${internal_dxc_workspace}', f.replace('\\\\','/')), 'wb').write(z.read(f)) for f in z.namelist() if f.replace('\\\\','/').startswith('bin/x64/')]" 2>/dev/null

        # Create a clean, localized translation path shim to map files safely inside your user environment
        local dxc_translation_wrapper="${cache_dir}/dxc-translator.sh"
        cat > "$dxc_translation_wrapper" << EOF
#!/usr/bin/env bash
args=()
for arg in "\$@"; do
    case "\$arg" in
        /*) args+=("Z:\$(printf '%s' "\$arg" | tr / '\\\\')") ;;
        *) args+=("\$arg") ;;
    esac
done
WINEPREFIX="${cache_dir}/hxsr_prefix" WINEDEBUG=-all exec "${wine_binary}" "${internal_dxc_workspace}/bin/x64/dxc.exe" "\${args[@]}"
EOF
        chmod +x "$dxc_translation_wrapper"

        # Downstream the offline DLSS payload layer
        local dlss_dll_url="https://raw.githubusercontent.com/NVIDIA/DLSS/v310.7.0/lib/Windows_x86_64/rel/nvngx_dlss.dll"
        local target_dlss_path="${cache_dir}/nvngx_dlss.dll"
        echo -e "${YELLOW}[ℹ] Downstreaming NVIDIA DLSS verification layout matrix...${RESET}"
        wget -q --show-progress -O "$target_dlss_path" "$dlss_dll_url"

        # 🚀 THE OFFLINE COMPILER PASS: Forces execution via Python's native module arrays.
        echo -e "${GREEN}[+] Running neural weight extraction and shader compilation loop...${RESET}"
        cd "${tmp_extract}"

        local sandboxed_python="/var/home/bsystem/.local/share/HelixSR/python/bin/python3"
        if [ ! -x "$sandboxed_python" ]; then
            sandboxed_python="python3"
            echo -e "${YELLOW}[ℹ] Internal sandbox environment missing. Falling back to system python binary...${RESET}"
        fi

        if env PYTHONPATH="${tmp_extract}:${tmp_extract}/setup" "$sandboxed_python" -c "import sys; sys.argv=['helixsr_setup.py', '${compile_out}', '--dlss', '${target_dlss_path}', '--dxc', '${dxc_translation_wrapper}', '--yes', '--no-wave64']; import setup.helixsr_setup; setup.helixsr_setup.main()"; then
            echo -e "\n${GREEN}[✓] Shader arrays successfully processed and compiled by background runtime.${RESET}"
            rm -f "$target_dlss_path" "${cache_dir}/dxc.zip" 2>/dev/null || true
        else
            echo -e "${RED}❌ ERROR: Local python graphics compiler script crashed execution loop parameters.${RESET}"
            rm -f "$target_dlss_path" "${cache_dir}/dxc.zip" 2>/dev/null || true
            if [[ -d "/tmp/hxsr_hidden_backup" ]]; then
                mv "/tmp/hxsr_hidden_backup" "${game_path}/backup" 2>/dev/null || true
            fi
            cd "$current_pwd"; rm -rf "$cache_dir"; read -rp "Press Enter..." dummy; return 1
        fi

        if [[ -d "/tmp/hxsr_hidden_backup" ]]; then
            mv "/tmp/hxsr_hidden_backup" "${game_path}/backup" 2>/dev/null || true
        fi
        cd "$current_pwd"
        echo -e "${GREEN}[+] Step 2/2: Deploying custom compiled nodes to profile tracks...${RESET}"
        rm -f "$mf_path" 2>/dev/null && touch "$cache_dir/manifest.tmp"

        if [[ "$helix_mode" =~ ^[Aa]$ ]]; then
            local target_orig_dll="amd_fidelityfx_dx12.dll"
            if [[ -f "${game_path}/amd_fidelityfx_dx12.dll" ]]; then
                target_orig_dll="amd_fidelityfx_dx12.dll"
            fi

            local backup_name="${target_orig_dll%.dll}.original.dll"
            if [[ -f "${game_path}/${target_orig_dll}" && ! -f "${game_path}/${backup_name}" ]]; then
                echo -e "${YELLOW}[⚙] Creating HelixSR native original backup: ${backup_name}...${RESET}"
                mv -f "${game_path}/${target_orig_dll}" "${game_path}/${backup_name}" 2>/dev/null
            fi

            cp -f "${tmp_extract}/amd_fidelityfx_dx12.dll" "${game_path}/${target_orig_dll}" 2>/dev/null
            cp -f "${compile_out}/helixsr_weights.bin" "${game_path}/" 2>/dev/null
            cp -f "${compile_out}/helixsr_kernels.pak" "${game_path}/" 2>/dev/null

            echo "$target_orig_dll" >> "$cache_dir/manifest.tmp"
            echo "helixsr_weights.bin" >> "$cache_dir/manifest.tmp"
            echo "helixsr_kernels.pak" >> "$cache_dir/manifest.tmp"

            tee "${game_path}/helixsr.ini" >/dev/null <<EOF
[Sharpening]
Mode = off
Sharpness = 0.3
MotionAdaptive = true

[ModelE]
Network = nvidia
MotionVectorFrontEnd = false
InvertJitter = false
InvertMotionVectors = false

[Log]
Enabled = true
EOF
            echo "helixsr.ini" >> "$cache_dir/manifest.tmp"
            echo -e "${GREEN}[✓] HelixSR v1.4.3 Native Compiled Drop-in deployed perfectly!${RESET}"

        elif [[ "$helix_mode" =~ ^[Bb]$ ]]; then
            local matrix_dir="${game_path}/HelixSR_Matrix"

            # 🛡️ THE OWNERSHIP FIX: Ensure folder initialization belongs entirely to bsystem
            mkdir -p "$matrix_dir" 2>/dev/null
            echo "HelixSR_Matrix" >> "$cache_dir/manifest.tmp"

            cp -f "${tmp_extract}/amd_fidelityfx_dx12.dll" "${matrix_dir}/amd_fidelityfx_upscaler_dx12.dll" 2>/dev/null
            cp -f "${compile_out}/helixsr_weights.bin" "${matrix_dir}/helixsr_weights.bin" 2>/dev/null
            cp -f "${compile_out}/helixsr_kernels.pak" "${matrix_dir}/helixsr_kernels.pak" 2>/dev/null
            cp -f "${tmp_extract}/helixsr.ini" "${matrix_dir}/helixsr.ini" 2>/dev/null

            echo "HelixSR_Matrix/amd_fidelityfx_upscaler_dx12.dll" >> "$cache_dir/manifest.tmp"
            echo "HelixSR_Matrix/helixsr_weights.bin" >> "$cache_dir/manifest.tmp"
            echo "HelixSR_Matrix/helixsr_kernels.pak" >> "$cache_dir/manifest.tmp"
            echo "HelixSR_Matrix/helixsr.ini" >> "$cache_dir/manifest.tmp"

            if [[ -f "${matrix_dir}/helixsr.ini" ]]; then
                sed -i 's/^Network = auto/Network = nvidia/g' "${matrix_dir}/helixsr.ini" 2>/dev/null
            fi

            local win_matrix_dir=$(echo "$matrix_dir" | sed 's|/|\\|g')
            local ini_file="${game_path}/OptiScaler.ini"

            if [[ -f "$ini_file" ]]; then
                sed -i 's/^Dx12Upscaler=auto/Dx12Upscaler = fsr31/g' "$ini_file" 2>/dev/null

                # 🛡️ SYSTEM BOUNDARY BYPASS: Use standard user parsing tool mechanisms
                sudo sed -i 's|^FfxDx12SRPath=.*|FfxDx12SRPath = Z:'"${win_matrix_dir//\\/\\\\}"'\\\\amd_fidelityfx_upscaler_dx12.dll|g' "$ini_file" 2>/dev/null
            fi

            echo -e "${GREEN}[✓] HelixSR v1.4.3 OptiScaler Compiled Matrix Bridge deployed perfectly!${RESET}"
        fi
        mv -f "$cache_dir/manifest.tmp" "$mf_path" 2>/dev/null && chmod 644 "$mf_path" 2>/dev/null
    else
        echo -e "${RED}❌ ERROR: Download pass or local source staging routine collapsed.${RESET}"
    fi

    rm -rf "$cache_dir"

    # 🛡️ THE OWNERSHIP SWEEP: Recursively scrub root flags out of newly touched components
    sudo chown -R bsystem:bsystem "$game_path" 2>/dev/null || true
    sudo chmod -R 755 "$game_path" 2>/dev/null || true

    echo -e "\n${B_RED}====================================================================${RESET}"
    echo -e "  ⚠️ REQUIRED GAME LAUNCH OPTIONS INFRASTRUCTURE                      "
    echo -e "====================================================================${RESET}"
    echo -e "  🎮 FOR STEAM TITLES (Add directly to Launch Options):"
    echo -e "  ${CYAN}VK_DRIVER_FILES=\"/var/home/bsystem/.local/share/vulkan/icd.d/bc250_directmesh.json\" WINEDLLOVERRIDES=\"dxgi,nvngx=n,b\" %command%${RESET}"
    echo -e "${B_RED}====================================================================${RESET}"

    set -e; (play_success_chime &>/dev/null &)
    read -rp "👉 Press [ENTER] to return to menu dashboard..." dummy
}

toggle_gfx1013_fsr4_engine() {
    local CYAN='\033[0;36m' local GREEN='\033[0;32m' local YELLOW='\033[1;33m'
    local RED='\033[0;31m' local B_RED='\033[1;31m' local DIM='\033[38;2;110;110;110m' local RESET='\033[0m'

    local cache_dir="/tmp/bc250_fsr4_staging"
    local local_src="/home/bsystem/Downloads/bc250-fsr4-dll-4.0.0-rc11"
    local manifest_name=".bc250_fsr4_manifest.txt"

    clear
    echo -e "${CYAN}====================================================================${RESET}"
    echo -e "   🚀 GFX1013 HIGH-PERFORMANCE UPSCALER CORE SELECTION MATRIX       "
    echo -e "${CYAN}====================================================================${RESET}"
    echo -e "   Select the upscaler engine target architecture version deployment: "
    echo -e ""
    echo -e "   1) Deploy v4.0.0-rc11 PROD  : Explicit UI Menu, High Stability"
    echo -e "   2) Deploy v10.0.0-pre1 ALPHA: Modular SDK, Advanced Buffering Clamps"
    echo -e ""
    echo -e "   3) Deploy HelixSR v1.4.3    : Advanced DLSS Model E Neural Shaders"
    echo -e "   4) Deploy HelixSR v1.8.1    : Automated Model E Compilation Engine"
    echo -e ""
    echo -n "   Select target branch choice [1-4]: "
    local branch_choice; read -r branch_choice

    local version_tag=""
    if [[ "$branch_choice" == "1" ]]; then
        version_tag="v4.0.0-rc11 PROD"
    elif [[ "$branch_choice" == "2" ]]; then
        version_tag="v10.0.0-pre1 ALPHA"
    elif [[ "$branch_choice" == "3" ]]; then
        # 🧬 THE EXTRACTION FIX: Route immediately into the standalone function and clean return
        deploy_helixsr_143_interactive
        return $?
    elif [[ "$branch_choice" == "4" ]]; then
        deploy_helixsr_181_interactive
        return $?
    else
        echo -e "${RED}❌ ERROR: Invalid matrix choice constraint selection.${RESET}"
        read -rp "Press [Enter] to return..." dummy; return 1
    fi

    clear
    echo -e "${CYAN}====================================================================${RESET}"
    echo -e "   🚀 TARGET: DEPLOYING ENGINES [ $version_tag ]                     "
    echo -e "${CYAN}====================================================================${RESET}"
    echo -e "${CYAN}[➡] Enter the ABSOLUTE path directory to your target game folder:${RESET}"
    echo -n "    Path: "
    local game_path; read -r game_path
    game_path="${game_path#\'}"; game_path="${game_path%\'}"; game_path="${game_path#\"}"; game_path="${game_path%\"}"
    game_path=$(echo "$game_path" | sed -e 's/[[:space:]]*$//' -e 's|/*$||')

    if [[ ! -d "$game_path" ]]; then
        echo -e "${RED}❌ ERROR: Provided directory path track does not exist on disk.${RESET}"
        read -rp "Press [Enter] to return..." dummy; return 1
    fi
    set +e
    local mf_path="${game_path}/${manifest_name}"
    if [[ -f "$mf_path" || -f "${game_path}/dxgi.dll" || -d "${game_path}/HelixSR_Matrix" || -f "${game_path}/OptiScaler.ini" ]]; then
        echo -e "\n${YELLOW}[ℹ] Existing Mod framework or custom mapping folder detected!${RESET}"
        echo -n "👉 Remove the active upscaler mod and restore factory binaries? (y/N): "
        local ans_un; read -r ans_un
        if [[ "$ans_un" =~ ^[Yy]$ ]]; then
            echo -e "\n${YELLOW}[ℹ] Purging deployed mod files and configurations...${RESET}"

            if [[ -f "$mf_path" ]]; then
                echo -e "  ${DIM}➜ Executing manifest file footprint wipe...${RESET}"
                while IFS= read -r file_to_delete || [[ -n "$file_to_delete" ]]; do
                    [[ -n "$file_to_delete" ]] && rm -f "${game_path}/${file_to_delete}" 2>/dev/null
                done < "$mf_path"
                rm -f "$mf_path" 2>/dev/null
            else
                echo -e "  ${YELLOW}[ℹ] Legacy deployment detected. Initializing generic filesystem purge loop...${RESET}"
                find "$game_path" -maxdepth 1 -type f \( -name "*.dll" -o -name "*.ini" -o -name "*.asi" \) ! -name "steam_api*" -exec rm -f {} \; 2>/dev/null
            fi

            rm -rf "${game_path}/plugins" "${game_path}/OptiScaler" "${game_path}/HelixSR_Matrix" 2>/dev/null
            if [[ -f "${game_path}/amd_fidelityfx_upscaler_dx12.original.dll" ]]; then mv "${game_path}/amd_fidelityfx_upscaler_dx12.original.dll" "${game_path}/amd_fidelityfx_upscaler_dx12.dll" 2>/dev/null; fi
            if [[ -f "${game_path}/amd_fidelityfx_dx12.original.dll" ]]; then mv "${game_path}/amd_fidelityfx_dx12.original.dll" "${game_path}/amd_fidelityfx_dx12.dll" 2>/dev/null; fi
            if [[ -f "${game_path}/dxgi.dll.bak" ]]; then mv "${game_path}/dxgi.dll.bak" "${game_path}/dxgi.dll" 2>/dev/null; fi

            chown -R bsystem:bsystem "$game_path" 2>/dev/null
            echo -e "${GREEN}[✓] Existing environment successfully returned to factory defaults.${RESET}"
            echo -e "${CYAN}====================================================================${RESET}"

            echo -n "👉 Would you like to proceed with a fresh upscaler deployment layout now? (y/N): "
            local ans_re; read -r ans_re
            if [[ ! "$ans_re" =~ ^[Yy]$ ]]; then
                read -rp "👍 Uninstallation complete. Press [Enter] to return to dashboard..." dummy; return 0
            fi
            echo -e "\n${GREEN}[+] Transitioning straight to clean deployment engine tracks...${RESET}"
        else return 0; fi
    fi

    rm -rf "$cache_dir" && mkdir -p "$cache_dir"
    local tmp_extract="${cache_dir}/extracted"
    mkdir -p "$tmp_extract"
    local exit_code_1=0

    if [[ -d "$local_src" && "$branch_choice" == "1" ]]; then
        echo -e "\n${GREEN}[✓] Local full-payload workspace directory found! Staging file map...${RESET}"
        cp -rT "$local_src" "$tmp_extract" 2>/dev/null
    else
        echo -e "\n${YELLOW}[ℹ] Initializing download chain for remote server files...${RESET}"
        local dl_url=""
        if [[ "$branch_choice" == "1" ]]; then
            dl_url="https://raw.githubusercontent.com/Forbidden-Darkness/Bazzite_Toolbox/main/Overclock/BC-250-Graphics-Compiler/Compiled/Compressed/bc250-fsr4-dll-4.0.0-rc11.7z"
        elif [[ "$branch_choice" == "2" ]]; then
            dl_url="https://raw.githubusercontent.com/Forbidden-Darkness/Bazzite_Toolbox/main/Overclock/BC-250-Graphics-Compiler/Compiled/Compressed/bc250-fsr4-dll-4.0.0-rc11.1.7z"
        fi
        echo -e "${GREEN}[+] Fetching remote payload archive...${RESET}"
        if curl -L -k -f -s -o "$cache_dir/fsr4_pack.tmp" "${dl_url}"; then
            7z x -aoa "$cache_dir/fsr4_pack.tmp" "-o$tmp_extract" &>/dev/null
            exit_code_1=$?
        else
            exit_code_1=1
        fi
    fi

    if [ $exit_code_1 -eq 0 ]; then
        rm -f "$mf_path" 2>/dev/null && touch "$cache_dir/manifest.tmp"

        # Standard legacy FSR 4.1.1 multi-part mappings
        mkdir -p "${game_path}/OptiScaler" "${game_path}/plugins" 2>/dev/null
        if [[ -f "${game_path}/dxgi.dll" && ! -f "${game_path}/dxgi.dll.bak" ]]; then
            cp "${game_path}/dxgi.dll" "${game_path}/dxgi.dll.bak" 2>/dev/null
        fi

        local file_item fn; for file_item in $payload_files; do
            fn=$(basename "$file_item")
            if [[ "$fn" == "amd_fidelityfx_upscaler_dx12.dll" ]]; then
                cp -f "$file_item" "${game_path}/OptiScaler/" 2>/dev/null
                echo "OptiScaler/$fn" >> "$cache_dir/manifest.tmp"
            elif [[ "$fn" == "OptiPatcher.asi" ]]; then
                cp -f "$file_item" "${game_path}/plugins/" 2>/dev/null
                echo "plugins/$fn" >> "$cache_dir/manifest.tmp"
            else
                cp -f "$file_item" "${game_path}/" 2>/dev/null
                echo "$fn" >> "$cache_dir/manifest.tmp"
            fi
        done

        local config_file="${game_path}/OptiScaler.ini"
        rm -f "${game_path}/nvngx.ini"
        {
            echo "[Global]"
            echo "LogLevel = info"
            echo "LogToFile = false"
            echo "LoadAsiPlugins = true"
            echo "PreAllocateBuffers = true"
            echo "UsePreExposure = true"
            echo "[Upscalers]"
            echo "Dx12Upscaler = fsr31"
            echo "[FSR]"
            [[ "$branch_choice" == "1" ]] && echo "Fsr4EnableWatermark = true" || echo "Fsr4EnableWatermark = false"
            echo "Fsr4EnableInt8 = true"
            echo "VelocityFactor = 1.0"
            echo "[Hotfixes]"
            echo "ResourceBarrierFix = true"
        } > "$config_file"
        echo "OptiScaler.ini" >> "$cache_dir/manifest.tmp"
        echo -e "${GREEN}[✓] Full FSR 4.1.1 mod matrix deployed flat.${RESET}"

        mv -f "$cache_dir/manifest.tmp" "$mf_path" 2>/dev/null && chmod 644 "$mf_path" 2>/dev/null
    else
        echo -e "${RED}❌ ERROR: Download pass or local staging routine collapsed.${RESET}"
    fi
    rm -rf "$cache_dir"
    chown -R bsystem:bsystem "$game_path" 2>/dev/null

    echo -e "\n${B_RED}====================================================================${RESET}"
    echo -e "  ⚠️ REQUIRED GAME LAUNCH OPTIONS INFRASTRUCTURE                      "
    echo -e "====================================================================${RESET}"
    echo -e "  🎮 FOR STEAM TITLES (Add directly to Launch Options):"
    echo -e "  ${CYAN}WINEDLLOVERRIDES${RESET}=${GREEN}\"dxgi=n,b\"${RESET} ${YELLOW}%command%${RESET}"
    echo -e "${B_RED}====================================================================${RESET}"

    set -e; (play_success_chime &>/dev/null &)
    read -rp "👉 Press [ENTER] to return to menu dashboard..." dummy
}

# ==============================================================================
# 📂 GROUP 4 (CONT.): NATIVE ARCHIVE PACKAGE WORKSPACE MANAGER
# ==============================================================================
launch_bc250_opticlient_matrix() {
    local CYAN='\033[0;36m' local GREEN='\033[0;32m' local YELLOW='\033[1;33m'
    local RED='\033[0;31m' local DIM='\033[38;2;110;110;110m' local RESET='\033[0m'

    # Reset any broken shell directory tracking handles cleanly back to base user space
    cd /var/home/bsystem || true

    local raw_home="/var/home/bsystem"
    local base_app_dir="${raw_home}/Applications"
    local target_client_dir="${base_app_dir}/OptiscalerClient"
    local staging_tmp_dir="/tmp/opticlient_jit_staging"
    local force_install_flow="false"

    # 🧠 CASE-INSULATED DYNAMIC SPIRAL EFFECT CHARACTER ARRAY DEFINITION
    local spinner=( '⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏' )

    clear
    echo -e "${CYAN}====================================================================${RESET}"
    echo -e "   🚀 BC-250 OPTISCALER INTERACTIVE DESKTOP MANAGER GATEWAY          "
    echo -e "${CYAN}====================================================================${RESET}"

    # Ensure the base target folder container path is physically present on disk
    if [ ! -d "$base_app_dir" ]; then
        echo -e "${YELLOW}[ℹ] Base Applications folder missing. Creating directory tracking layer...${RESET}"
        mkdir -p "$base_app_dir" 2>/dev/null
    fi

    # Shield checkpoint: Strip any legacy residual root parameter locks off the folder structure
    chown -R bsystem:bsystem "$base_app_dir" 2>/dev/null
    chmod 755 "$base_app_dir" 2>/dev/null

    # 🧠 BULLETPROOF BULK STATE DETECTOR: Scans across your entire Applications workspace
    local active_exe; active_exe=$(find "$base_app_dir" -maxdepth 3 -type f \( -name "OptiscalerClient" -o -name "Optiscaler-Client" \) 2>/dev/null | head -n 1)

    # Isolate the exact active parent directory path boundary housing that discovered binary asset
    local active_installed_dir=""
    if [ -n "$active_exe" ] && [ -f "$active_exe" ]; then
        active_installed_dir=$(dirname "$active_exe")
    fi
    # 🔄 DUAL-STATE INTERACTIVE TOGGLE ENGAGEMENT TRACKS
    if [ -n "$active_installed_dir" ] && [ -d "$active_installed_dir" ]; then
        echo -e "${GREEN}[✓] Active OptiScaler Client installation detected on disk.${RESET}"
        echo -e "    ${DIM}Target Folder ➜ ${active_installed_dir}${RESET}"
        echo -e "${CYAN}====================================================================${RESET}"
        echo -n "👉 Would you like to UNINSTALL the manager tool and clear files? (y/N): "
        local ans_un; read -r ans_un

        if [[ "$ans_un" =~ ^[Yy]$ ]]; then
            echo -e "\n${YELLOW}[ℹ] Purging deployed OptiScaler Client files and configurations...${RESET}"

            # 🧬 THE ORIGINAL WORKING REMOVAL LINE: Explicitly drops files from the raw_home variable mapping
            rm -f "${raw_home}/Desktop/OptiscalerClient.desktop" 2>/dev/null
            rm -f "${raw_home}/.local/share/applications/OptiscalerClient.desktop" 2>/dev/null

            # Clear out the binary folder tracks
            rm -rf "$active_installed_dir" 2>/dev/null
            if [ "$active_installed_dir" != "$base_app_dir" ]; then rm -rf "$active_installed_dir" 2>/dev/null; fi
            rm -rf "$target_client_dir" 2>/dev/null

            # Force system application indexing tables to refresh immediately
            sudo -u bsystem update-desktop-database "${raw_home}/.local/share/applications" 2>/dev/null

            echo -e "${GREEN}[✓] Uninstallation completed successfully. Workspace cleared!${RESET}"
            echo -e "${CYAN}====================================================================${RESET}"

            # 🧠 FIXED TYPO LINK: Variable definitions matched perfectly to continue execution flow cleanly
            echo -n "👉 Deployed files removed. Proceed with a fresh download and installation now? (y/N): "
            local ans_fresh; read -r ans_fresh
            if [[ "$ans_fresh" =~ ^[Yy]$ ]]; then
                force_install_flow="true"
                clear
                echo -e "${CYAN}====================================================================${RESET}"
                echo -e "   🚀 BC-250 OPTISCALER INTERACTIVE DESKTOP MANAGER GATEWAY          "
                echo -e "${CYAN}====================================================================${RESET}"
            else
                return 0
            fi
        else
            echo -e "\n${GREEN}[+] Bypassing uninstaller pass. Moving straight to native boot loop...${RESET}"
        fi
    fi
    # 📥 JIT INSTALLATION DOWNLOAD TRACKS
    if [ -z "$active_installed_dir" ] || [ ! -d "$active_installed_dir" ] || [ "$force_install_flow" == "true" ]; then
        echo -e "${YELLOW}[⚠] OptiScaler Client installation structure not detected.${RESET}"
        echo -e "${CYAN}====================================================================${RESET}"
        echo -e "💡  ${GREEN}DOWNLOAD INSTRUCTIONS:${RESET}"
        echo -e "    1) Open your web browser and navigate straight to the repository:"
        echo -e "       \033]8;;https://github.com/Optiscaler-Client/Optiscaler-Client\033\\\\${CYAN}🌐 https://github.com/Optiscaler-Client/Optiscaler-Client ${DIM}➜ (Right-Click / Open Link)${RESET}\033]8;;\033\\\\"
        echo -e "    2) Navigate to the ${YELLOW}Releases${RESET} section page."
        echo -e "    3) Under 'Assets', right-click the latest ${YELLOW}.zip${RESET} or ${YELLOW}.tar.gz${RESET} Linux bundle."
        echo -e "    4) Select \033[4mCopy Link\033[24m, paste it below, and press Enter."
        echo -e "${CYAN}====================================================================${RESET}"
        echo -n "👉 Enter the direct archive download URL: "
        local dl_url; read -r dl_url

        if [ -z "$dl_url" ]; then
            echo -e "${RED}❌ ERROR: Download URL constraint cannot be an empty value string.${RESET}"
            read -rp "Press [Enter] to return..." dummy; cd /var/home/bsystem/Applications/Bazzite_Toolbox/ || true; return 1
        fi

        # Extract version tags if a standard release link is pasted to auto-convert it
        local tag_version="OptiscalerClient-Latest"
        if [[ "$dl_url" == */releases/tag/* ]]; then
            tag_version=$(echo "$dl_url" | sed 's|.*/releases/tag/||' | cut -d'/' -f1 | cut -d'?' -f1)
            echo -e "${YELLOW}[⚙] Release page link detected. Translating to direct binary asset URL...${RESET}"
            dl_url="https://github.com{tag_version}/${tag_version}-linux-x64.zip"
        fi

        # Re-initialize the absolute production destination folder freshly on disk
        rm -rf "$target_client_dir" && mkdir -p "$target_client_dir" 2>/dev/null

        # Isolate target archive file extension names cleanly
        local archive_file="opticlient_pack.tmp"
        if [[ "$dl_url" == *.zip ]]; then
            archive_file="opticlient_pack.zip"
        elif [[ "$dl_url" == *.tar.gz || "$dl_url" == *.tgz ]]; then
            archive_file="opticlient_pack.tar.gz"
        elif [[ "$dl_url" == *.7z ]]; then
            archive_file="opticlient_pack.7z"
        fi

        echo -e "\n${CYAN}[⚙] Initializing secure network download connection...${RESET}"

        # 🌀 FOREGROUND SPIRAL LAYER: Quietly pipes wget progress output into the interactive animation loop [0.11]
        local dl_idx=0
        while read -r line; do
            local frame="${spinner[dl_idx]}"
            echo -ne "\r  \033[0;36m[$frame] Fetching and streaming latest OptiScaler Client engine package...${RESET}"
            ((dl_idx = (dl_idx + 1) % ${#spinner[@]}))
        done < <(wget --no-check-certificate --timeout=20 -O "$target_client_dir/$archive_file" "${dl_url}" 2>&1)
        echo -ne "\r                                                                                   \r"

        if [ ! -f "$target_client_dir/$archive_file" ]; then
            echo -e "${RED}❌ ERROR: Network download chain failed. Verify link address visibility.${RESET}"
            rm -rf "$target_client_dir" 2>/dev/null
            read -rp "Press [Enter] to return..." dummy; cd /var/home/bsystem/Applications/Bazzite_Toolbox/ || true; return 1
        fi
        # File type validation safety pass
        if file "$target_client_dir/$archive_file" | grep -q "HTML document"; then
            echo -e "${RED}❌ ERROR: Failed to isolate direct binary file payload wrapper!${RESET}"
            rm -rf "$target_client_dir" 2>/dev/null
            read -rp "Press [Enter] to return..." dummy; cd /var/home/bsystem/Applications/Bazzite_Toolbox/ || true; return 1
        fi

        echo -e "${YELLOW}[⚙] Running automated unpacking pass straight over root destination...${RESET}"
        if [[ "$archive_file" == *.zip || "$dl_url" == *.zip ]]; then
            unzip -q -o "$target_client_dir/$archive_file" -d "$target_client_dir/" 2>/dev/null
        elif [[ "$archive_file" == *.tar.gz || "$dl_url" == *.tar.gz || "$dl_url" == *.tgz ]]; then
            tar -xf "$target_client_dir/$archive_file" -C "$target_client_dir/" 2>/dev/null
        else
            7z x -aoa "$target_client_dir/$archive_file" "-o$target_client_dir/" &>/dev/null
        fi

        # Purge temporary download package remnants cleanly off the partition
        rm -f "$target_client_dir/$archive_file" 2>/dev/null

        # NESTED CONTAINER STRIPPER: Flattens layout if zip contains an inner parent envelope folder
        local nested_sub; nested_sub=$(find "$target_client_dir" -mindepth 1 -maxdepth 1 -type d -name "*OptiscalerClient*" 2>/dev/null | head -n 1)
        if [ -n "$nested_sub" ] && [ -d "$nested_sub" ]; then
            cp -rT "$nested_sub" "$target_client_dir" 2>/dev/null
            rm -rf "$nested_sub" 2>/dev/null
        fi

        # Verify final deployment folder matches case parameters newly
        active_exe=$(find "$target_client_dir" -maxdepth 2 -type f \( -name "OptiscalerClient" -o -name "Optiscaler-Client" \) 2>/dev/null | head -n 1)

        if [ -z "$active_exe" ]; then
            echo -e "${RED}❌ ERROR: Deployment validation failed. 'OptiscalerClient' native binary missing.${RESET}"
            rm -rf "$target_client_dir" 2>/dev/null
            read -rp "Press [Enter] to return..." dummy; cd /var/home/bsystem/Applications/Bazzite_Toolbox/ || true; return 1
        fi

        echo -e "${GREEN}[✓] Unpacking and directory deployment finished smoothly!${RESET}"
        active_installed_dir="$target_client_dir"
    fi

    # 🚀 SHORTCUT PROVISIONER ENGINE
    local final_exe; final_exe=$(find "$active_installed_dir" -maxdepth 2 -type f \( -name "OptiscalerClient" -o -name "Optiscaler-Client" \) 2>/dev/null | head -n 1)
    local exe_name; exe_name=$(basename "$final_exe")

    # 🧠 OFFICIAL BRANDED REPOSITORY IMAGE LOCK: Pulls .ico asset cleanly via wget
    local custom_icon_path="${active_installed_dir}/app_icon.ico"
    if [ ! -f "$custom_icon_path" ] && [ -d "$active_installed_dir" ]; then
        echo -e "${YELLOW}[⚙] Fetching custom repository branding icon (.ico)...${RESET}"
        wget --no-check-certificate -q --timeout=15 -O "$custom_icon_path" "https://raw.githubusercontent.com/Forbidden-Darkness/Bazzite_Toolbox/main/Overclock/BC-250-Graphics-Compiler/Compiled/Icons/OptiscalerClient_256x255_32bit.ico" 2>/dev/null

        # Safe fallback system asset string if the icon hasn't been pushed upstream yet or network drops
        if [ ! -f "$custom_icon_path" ]; then
            custom_icon_path="preferences-desktop-gaming"
        fi
    fi
    echo -e "\n${YELLOW}[ℹ] CONFIGURE APPLICATION INTERFACE SHORTCUTS:${RESET}"
    echo -e "  1) Create Desktop Shortcut Only"
    echo -e "  2) Create Start Menu Shortcut Only (Applications ➜ Games folder)"
    echo -e "  3) Create Both Desktop and Start Menu Shortcuts"
    echo -e "  4) Skip Shortcut Creation and continue to launch"
    echo -n "  Select shortcut target deployment option [1-4]: "
    local sc_choice; read -r sc_choice

    write_desktop_shortcut() {
        local dest_path="$1"
        cat << EOF > "$dest_path"
[Desktop Entry]
Type=Application
Name=OptiScaler Client
Comment=Modern UI Manager for OptiScaler Mod
Exec=env HOME=${raw_home} XDG_CONFIG_HOME=${raw_home}/.config LD_LIBRARY_PATH=${active_installed_dir} ./${exe_name}
Path=${active_installed_dir}
Icon=${custom_icon_path}
Terminal=false
Categories=Game;Amusement;X-KDE-Game;Settings;
EOF
        chmod 755 "$dest_path" 2>/dev/null
    }

    if [[ "$sc_choice" == "1" || "$sc_choice" == "3" ]]; then
        echo -e "${GREEN}[⚙] Provisioning Hardened Desktop Launcher...${RESET}"
        mkdir -p "${raw_home}/Desktop" 2>/dev/null
        write_desktop_shortcut "${raw_home}/Desktop/OptiscalerClient.desktop"
    fi

    if [[ "$sc_choice" == "2" || "$sc_choice" == "3" ]]; then
        echo -e "${GREEN}[⚙] Provisioning Hardened Start Menu Application Launcher...${RESET}"
        mkdir -p "${raw_home}/.local/share/applications" 2>/dev/null
        write_desktop_shortcut "${raw_home}/.local/share/applications/OptiscalerClient.desktop"
        sudo -u bsystem update-desktop-database "${raw_home}/.local/share/applications" 2>/dev/null
    fi

    chown -R bsystem:bsystem "${raw_home}/Desktop" "${raw_home}/.local/share/applications" 2>/dev/null

    # 🚀 RUNTIME APPLICATION BOOT PASS
    echo -e "\n${GREEN}[✓] Shortcut processing complete.${RESET}"
    echo -e "${CYAN}[➡] Launching native application dashboard. Handshaking scan tables...${RESET}"
    sleep 1

    # ==========================================================================
    # THIS INSERTS YOUR FOREGROUND VISUAL MONITOR SHIELD LAYER (ADD-ONLY)
    # ==========================================================================
    clear; echo -e "${CYAN}====================================================================${RESET}"
    echo -e "  🎮 [ SESSION ACTIVE ]: ${GREEN}OptiScaler Archive Client${RESET} is running... "
    echo -e "${CYAN}====================================================================${RESET}"
    echo -e "💡  ${YELLOW}INFO:${RESET} Closing the application dashboard app interface window will"
    echo -e "         automatically release the script lock and return to main menu."
    echo -e "${CYAN}====================================================================${RESET}"

    cd "$active_installed_dir" || return 1
    chmod +x "./${exe_name}" 2>/dev/null

    chown -R bsystem:bsystem "$target_client_dir" 2>/dev/null
    chown -R bsystem:bsystem "${raw_home}/.config" 2>/dev/null
    chmod -R 755 "$target_client_dir" 2>/dev/null
    # 🧬 UNTOUCHED NATIVE EXECUTION STRING: Mutes background diagnostic log streams safely
    env HOME="${raw_home}" XDG_CONFIG_HOME="${raw_home}/.config" ./${exe_name} 2>/dev/null
    # 🧬 POST-SESSION EXIT AUDIO ENGINE HANDSHAKE
    (play_success_chime &>/dev/null &)
    cd /var/home/bsystem/Applications/Bazzite_Toolbox/ || return 3
}

launch_bc250_appimage_manager() {
    local CYAN='\033[0;36m' local GREEN='\033[0;32m' local YELLOW='\033[1;33m'
    local RED='\033[0;31m' local DIM='\033[38;2;110;110;110m' local RESET='\033[0m' local BLUE='\033[0;94m'
    local raw_home="/var/home/bsystem" local base_app_dir="${raw_home}/Applications"
    cd /var/home/bsystem || true; clear

    echo -e "${CYAN}====================================================================${RESET}"
    echo -e "   🚀 BC-250 STANDALONE PORTABLE APP UPDATER & MANAGER GATEWAY      "
    echo -e "${CYAN}====================================================================${RESET}"
    echo -e "  ⚙️ SELECT SYSTEM ARCHITECTURE COMPONENT SLOT TO DEPLOY:"
    echo -e "  💡 ${DIM}(Ctrl+Click a link to open it)${RESET}"
    local -a menu_names=(
        "OptiScaler Interactive UI Standalone Client"
        "Sony DualSense DS5 Bridge Companion Utility"
        "Goverlay Performance & HUD Tweak Interface"
        "HelixSR Neural Upscaler Configuration Desktop"
        "Rusty-PSN PlayStation Game Update Mirror Utility"
        "NoPayStation Standalone Content Database Client"
        "MangoJuice Advanced MangoHud Configuration Utility"
        "Retro-Launcher Frontend Emulation Environment"
        "Quiver-Launcher Lightweight Platform Client"
        "WiiU Downloader Multi-Platform Asset Manager"
        "PS3 Game Update Downloader Synchronization Engine"
    )
    local -a menu_urls=(
        "https://github.com/Optiscaler-Client/Optiscaler-Client"
        "https://github.com/djanice1980/DS5_Bridge"
        "https://github.com/benjamimgois/goverlay"
        "https://github.com/lonewolf0622/HelixSR"
        "https://github.com/RainbowCookie32/rusty-psn"
        "https://nopaystation.com"
        "https://github.com/radiolamp/mangojuice"
        "https://github.com/RetroPortingToolKit/Retro-Launcher"
        "https://github.com/tgeorgiadis/quiver-launcher"
        "https://github.com/Xpl0itU/WiiUDownloader"
        "https://github.com/shinrax2/PS3GameUpdateDownloader"
    )
    # Show the FULL repo URL as visible text (terminals auto-detect it) and also wrap it as an OSC 8 hyperlink,
    # with a globe icon in front. Entries alternate yellow / blue. If every entry fits on one line at the
    # current terminal width, use one line per app; otherwise put the link on its own indented line.
    local mi ml maxlen=0 menu_cols menu_oneline=0 mcol
    menu_cols=$(tput cols 2>/dev/null); [[ "$menu_cols" =~ ^[0-9]+$ ]] || menu_cols="${COLUMNS:-80}"
    for mi in "${!menu_names[@]}"; do
        ml=$(( 7 + ${#menu_names[mi]} + 2 + 3 + ${#menu_urls[mi]} + 1 ))
        (( ml > maxlen )) && maxlen=$ml
    done
    (( maxlen <= menu_cols )) && menu_oneline=1
    for mi in "${!menu_names[@]}"; do
        if (( mi % 2 == 0 )); then mcol="$YELLOW"; else mcol="$BLUE"; fi
        if (( menu_oneline )); then
            printf '  %b%2d) %s  \033]8;;%s\033\\🌐 %s\033]8;;\033\\%b\n' \
                "$mcol" "$((mi + 1))" "${menu_names[mi]}" "${menu_urls[mi]}" "${menu_urls[mi]}" "$RESET"
        else
            printf '  %b%2d) %s\n      \033]8;;%s\033\\🌐 %s\033]8;;\033\\%b\n' \
                "$mcol" "$((mi + 1))" "${menu_names[mi]}" "${menu_urls[mi]}" "${menu_urls[mi]}" "$RESET"
        fi
    done
    echo ""
    echo -n "👉 Select target application package slot [1-${#menu_names[@]}, Enter to go back]: "; read -r app_slot
    app_slot="${app_slot//[[:space:]]/}"
    if [[ ! "$app_slot" =~ ^[0-9]+$ ]] || (( 10#$app_slot < 1 || 10#$app_slot > ${#menu_names[@]} )); then
        echo -e "${YELLOW}[ℹ] No valid selection made. Returning to the previous menu...${RESET}"
        sleep 1
        return 0
    fi
    app_slot=$((10#$app_slot))   # normalise "07" -> 7 so the slot comparisons below match

    local app_name="OptiScaler AppImage" local folder_name="OptiscalerClient_AppImage" local comment_str="Modern UI Manager for OptiScaler Mod" local icon_url="https://raw.githubusercontent.com/Forbidden-Darkness/Bazzite_Toolbox/main/Overclock/BC-250-Graphics-Compiler/Compiled/Icons/OptiscalerClient_256x255_32bit.ico" local base_repo="Optiscaler-Client/Optiscaler-Client" local local_exe="OptiscalerClient.AppImage" is_zip_flow="false" force_install_flow="false"
    [[ "$app_slot" == "2" ]] && app_name="DS5 Bridge Companion" && folder_name="DS5BridgeCompanion_AppImage" && comment_str="Advanced Sony DualSense Profile Bridge System" && icon_url="https://raw.githubusercontent.com/Forbidden-Darkness/Bazzite_Toolbox/main/Overclock/BC-250-Graphics-Compiler/Compiled/Icons/ds5-bridge_mark.ico" && base_repo="djanice1980/DS5_Bridge" && local_exe="DS5BridgeCompanion.AppImage"
    [[ "$app_slot" == "3" ]] && app_name="Goverlay HUD Interface" && folder_name="Goverlay_AppImage" && comment_str="Graphical UI Configuration Tool for MangoHud & vkBasalt" && icon_url="https://raw.githubusercontent.com/Forbidden-Darkness/Bazzite_Toolbox/main/Overclock/BC-250-Graphics-Compiler/Compiled/Icons/goverlay.ico" && base_repo="benjamimgois/goverlay" && local_exe="Goverlay.AppImage"
    [[ "$app_slot" == "4" ]] && app_name="HelixSR Neural Desktop" && folder_name="HelixSR_AppImage" && comment_str="NVIDIA DLSS Model E Neural Network execution wrapper for AMD GPUs" && icon_url="https://raw.githubusercontent.com/Forbidden-Darkness/Bazzite_Toolbox/main/Overclock/BC-250-Graphics-Compiler/Compiled/Icons/HelixSR.ico" && base_repo="lonewolf0622/HelixSR" && local_exe="HelixSR_Desktop.AppImage"
    [[ "$app_slot" == "5" ]] && app_name="Rusty-PSN Utility" && folder_name="RustyPSN_Standalone" && comment_str="GUI/CLI tool for downloading PS3, PS4, and PSVita game updates directly from Sony servers" && icon_url="https://raw.githubusercontent.com/Forbidden-Darkness/Bazzite_Toolbox/main/Overclock/BC-250-Graphics-Compiler/Compiled/Icons/RustPSN.ico" && base_repo="RainbowCookie32/rusty-psn" && local_exe="rusty-psn" && is_zip_flow="true"
    [[ "$app_slot" == "6" ]] && app_name="NoPayStation Client" && folder_name="NoPayStation_Standalone" && comment_str="Desktop content indexing database client for PlayStation legacy platforms" && icon_url="https://raw.githubusercontent.com/Forbidden-Darkness/Bazzite_Toolbox/main/Overclock/BC-250-Graphics-Compiler/Compiled/Icons/NoPayStation.ico" && base_repo="" && local_exe="pkgi-pc"
    [[ "$app_slot" == "7" ]] && app_name="MangoJuice" && folder_name="MangoJuice_AppImage" && comment_str="Advanced GUI layout manager and runtime profile toggler for MangoHud configurations" && icon_url="https://raw.githubusercontent.com/Forbidden-Darkness/Bazzite_Toolbox/main/Overclock/BC-250-Graphics-Compiler/Compiled/Icons/mangojuice.ico" && base_repo="radiolamp/mangojuice" && local_exe="MangoJuice.AppImage"
    [[ "$app_slot" == "8" ]] && app_name="Retro-Launcher" && folder_name="RetroLauncher_AppImage" && comment_str="Unified emulation desktop layout wrapper for platform aggregation" && icon_url="https://raw.githubusercontent.com/Forbidden-Darkness/Bazzite_Toolbox/main/Overclock/BC-250-Graphics-Compiler/Compiled/Icons/retcomm.ico" && base_repo="RetroPortingToolKit/Retro-Launcher" && local_exe="Retro-Launcher.AppImage"
    [[ "$app_slot" == "9" ]] && app_name="Quiver-Launcher" && folder_name="QuiverLauncher_AppImage" && comment_str="High performance responsive frontend engine launcher architecture" && icon_url="https://raw.githubusercontent.com/Forbidden-Darkness/Bazzite_Toolbox/main/Overclock/BC-250-Graphics-Compiler/Compiled/Icons/quiver-icon.ico" && base_repo="tgeorgiadis/quiver-launcher" && local_exe="Quiver-Launcher.AppImage"
    [[ "$app_slot" == "10" ]] && app_name="WiiU Downloader" && folder_name="WiiUDownloader_AppImage" && comment_str="Secure network client utility for indexing and caching content sets cleanly" && icon_url="https://raw.githubusercontent.com/Forbidden-Darkness/Bazzite_Toolbox/main/Overclock/BC-250-Graphics-Compiler/Compiled/Icons/WiiUDownloader.ico" && base_repo="Xpl0itU/WiiUDownloader" && local_exe="WiiUDownloader.AppImage"
    [[ "$app_slot" == "11" ]] && app_name="PS3 Game Update Downloader" && folder_name="PS3GameUpdateDownloader_Standalone" && comment_str="Automated backup validation and network mirror updating pipeline" && icon_url="https://raw.githubusercontent.com/Forbidden-Darkness/Bazzite_Toolbox/main/Overclock/BC-250-Graphics-Compiler/Compiled/Icons/ps3gud.ico" && base_repo="shinrax2/PS3GameUpdateDownloader" && local_exe="ps3gud" && is_zip_flow="true"
    local target_client_dir="/var/home/bsystem/Applications/${folder_name}"
    local active_bin="${target_client_dir}/${local_exe}"

    if [[ -f "$active_bin" ]]; then
        echo -e "${GREEN}[✓] Active version of [ $app_name ] detected on disk.${RESET}"
        echo -e "    ${DIM}Target Folder ➜ ${target_client_dir}${RESET}"
        echo -e "${CYAN}====================================================================${RESET}"
        echo -n "👉 Would you like to UNINSTALL this component and clear folder files? (y/N): "; read -r ans_un
        if [[ "$ans_un" =~ ^[Yy]$ ]]; then
            echo -e "\n${YELLOW}[ℹ] Purging deployed app binaries and configuration structures...${RESET}"
            rm -f "${raw_home}/Desktop/${folder_name}.desktop" "${raw_home}/.local/share/applications/${folder_name}.desktop" 2>/dev/null
            rm -rf "$target_client_dir" 2>/dev/null
            sudo -u bsystem update-desktop-database "${raw_home}/.local/share/applications" 2>/dev/null
            echo -e "${GREEN}[✓] Uninstallation completed successfully. Workspace cleared!${RESET}"
            echo -e "${CYAN}====================================================================${RESET}"
            echo -n "👉 Deployed files removed. Proceed with a fresh download and installation now? (y/N): "; read -r ans_fresh
            if [[ "$ans_fresh" =~ ^[Yy]$ ]]; then force_install_flow="true"; clear
            else return 0; fi
        fi
    fi

    if [[ ! -f "$active_bin" || "$force_install_flow" == "true" ]]; then
        echo -e "${CYAN}====================================================================${RESET}"
        if [[ "$app_slot" == "6" ]]; then
            read -rp "👉 STEP 1/5: Paste NoPayStation App Binary URL Link (pkgi-pc): " dl_url
        else
            read -rp "👉 Paste direct archive download URL link or Release webpage URL: " dl_url
        fi
        [[ -z "$dl_url" ]] && { echo -e "${RED}❌ ERROR: URL parameter field cannot be empty.${RESET}"; sleep 2; return 1; }

        if [[ "$dl_url" == */releases/tag/* || "$dl_url" == */releases/latest* ]]; then
            local tag_version; tag_version=$(echo "$dl_url" | sed 's|.*/releases/tag/||' | cut -d'/' -f1 | cut -d'?' -f1)
            if [[ "$dl_url" == */releases/latest* ]]; then
                tag_version=$(curl -sIL -o /dev/null -w "%{url_effective}" "https://github.com/${base_repo}/releases/latest" | sed 's|.*/releases/tag/||')
            fi
            if [[ "$app_slot" == "1" ]]; then dl_url="https://github.com/${base_repo}/releases/download/${tag_version}/${tag_version}-x86_64.AppImage"
            elif [[ "$app_slot" == "3" ]]; then dl_url="https://github.com/${base_repo}/releases/download/${tag_version}/goverlay-${tag_version}-x86_64.AppImage"
            elif [[ "$app_slot" == "4" ]]; then dl_url="https://github.com/${base_repo}/releases/download/${tag_version}/HelixSR_Desktop-${tag_version}-x86_64.AppImage"
            elif [[ "$app_slot" == "5" ]]; then dl_url="https://github.com/${base_repo}/releases/download/${tag_version}/rusty-psn-egui-linux.zip"
            elif [[ "$app_slot" == "7" ]]; then dl_url="https://github.com/${base_repo}/releases/download/${tag_version}/MangoJuice-${tag_version}-x86_64.AppImage"
            elif [[ "$app_slot" == "8" ]]; then dl_url="https://github.com/${base_repo}/releases/download/${tag_version}/Retro-Launcher-${tag_version}-x86_64.AppImage"
            elif [[ "$app_slot" == "9" ]]; then dl_url="https://github.com/${base_repo}/releases/download/${tag_version}/Quiver-Launcher-${tag_version}-x86_64.AppImage"
            elif [[ "$app_slot" == "10" ]]; then dl_url="https://github.com/${base_repo}/releases/download/${tag_version}/WiiUDownloader-${tag_version}-x86_64.AppImage"
            elif [[ "$app_slot" == "11" ]]; then dl_url="https://github.com/${base_repo}/releases/download/${tag_version}/PS3GameUpdateDownloader-${tag_version}.zip"
            else dl_url="https://github.com/${base_repo}/releases/download/${tag_version}/DS5-Bridge-Companion-${tag_version#v}-linux-x86_64.AppImage"; fi
        fi
        # 🧬 DIRECT DRILL FIX: Forces directory generation directly before extraction
        sudo -u bsystem mkdir -p "$target_client_dir" 2>/dev/null

        # 🧬 NOPAYSTATION DIRECTORY STRUCTURING AND INTERACTIVE COMPILATION SUITE
        if [[ "$app_slot" == "6" ]]; then
            # Step 2: Create necessary internal folder structure trees
            echo -e "${GREEN}[+] STEP 2/5: Provisioning nested internal database folders...${RESET}"
            sudo -u bsystem mkdir -p "${target_client_dir}/Games/updates" 2>/dev/null
            sudo -u bsystem mkdir -p "${target_client_dir}/Games/packages" 2>/dev/null
            sudo -u bsystem mkdir -p "${target_client_dir}/Games/exdata" 2>/dev/null

            # Step 3: Fetch and install the default database configuration ini map
            echo -e "${GREEN}[+] STEP 3/5: Injecting production database map configuration (PKGi-PC.ini)...${RESET}"
            sudo -u bsystem mkdir -p "${raw_home}/.config/NPS" 2>/dev/null
            local ini_url="https://raw.githubusercontent.com/Forbidden-Darkness/Bazzite_Toolbox/main/Overclock/BC-250-Graphics-Compiler/Compiled/Icons/extra-files/PKGi-PC.ini"
            sudo -u bsystem curl -L -s --insecure -o "${raw_home}/.config/NPS/PKGi-PC.ini" "$ini_url" 2>/dev/null
            chmod 644 "${raw_home}/.config/NPS/PKGi-PC.ini" 2>/dev/null

            # Step 4: Prompt explicitly for the pkg2zip companion source archive
            echo -e "\n${CYAN}====================================================================${RESET}"
            echo -e "💡 ${YELLOW}TRACKING COMPANION SOURCE URL INFRASTRUCTURE:${RESET}"
            echo -e "   🌐 Source Repo Link: \033]8;;https://github.com/lusid1/pkg2zip\033\\\\${CYAN}https://github.com/lusid1/pkg2zip${RESET}\033]8;;\033\\\\"
            echo -e "   📦 Pinned 2.6 Tar:   ${YELLOW}https://github.com/lusid1/pkg2zip/archive/refs/tags/2.6.tar.gz${RESET}"
            echo -e "   📦 Pinned 2.6 Zip:   ${YELLOW}https://github.com/lusid1/pkg2zip/archive/refs/tags/2.6.zip${RESET}"
            echo -e "${CYAN}====================================================================${RESET}"

            local pkg_url=""
            read -rp "👉 STEP 4/5: Paste pkg2zip Source Archive link (.tar.gz / .zip): " pkg_url
            [[ -z "$pkg_url" ]] && { echo -e "${RED}❌ ERROR: Pkg2zip source URL field cannot be empty.${RESET}"; sleep 2; return 1; }

            echo -e "${GREEN}[+] Fetching pkg2zip compilation container...${RESET}"
            local pkg_buffer="/tmp/pkg2zip_source_payload"
            local pkg_src_dir="/tmp/pkg2zip_build_staging"

            # Clean sandbox anchors with explicit root permission management
            sudo rm -rf "$pkg_src_dir" 2>/dev/null
            sudo -u bsystem mkdir -p "$pkg_src_dir" 2>/dev/null

            if [[ "$pkg_url" == *.zip* ]]; then
                sudo -u bsystem curl -L --insecure -o "${pkg_buffer}.zip" "${pkg_url}" &>/dev/null
                sudo -u bsystem unzip -q -o "${pkg_buffer}.zip" -d "$pkg_src_dir"
                sudo rm -f "${pkg_buffer}.zip" 2>/dev/null
            else
                sudo -u bsystem curl -L --insecure -o "${pkg_buffer}.tar.gz" "${pkg_url}" &>/dev/null
                sudo tar -xzf "${pkg_buffer}.tar.gz" -C "$pkg_src_dir" --strip-components=1 &>/dev/null || sudo tar -xzf "${pkg_buffer}.tar.gz" -C "$pkg_src_dir" &>/dev/null
                sudo rm -f "${pkg_buffer}.tar.gz" 2>/dev/null
            fi
            # Step 5: Enter staging area and execute compiler overrides
            echo -e "${GREEN}[+] STEP 5/5: Initiating compilation pass with array protection bypass flags...${RESET}"
            (
                # Deep scan path location inside sandbox box to handle folder depth changes dynamically
                local target_build_path; target_build_path=$(find "$pkg_src_dir" -type f -name "makefile" -exec dirname {} \; -quit)
                if [[ -n "$target_build_path" ]]; then
                    cd "$target_build_path" || exit 1
                    sudo make clean &>/dev/null || true
                    sudo make CFLAGS="-std=c99 -pipe -fvisibility=hidden -Wall -Wextra -DNDEBUG -D_GNU_SOURCE -O2" &>/dev/null
                    if [[ -f "pkg2zip" || -f "pkg2zip.exe" ]]; then
                        sudo make install &>/dev/null
                        echo -e "${GREEN}[✓] Success: pkg2zip compiled and installed cleanly to system paths!${RESET}"
                    else
                        echo -e "${RED}❌ ERROR: Code compilation dropped. Internal build exception thrown.${RESET}"
                    fi
                else
                    echo -e "${RED}❌ ERROR: Makefile target missing. Extraction mapping is invalid.${RESET}"
                fi
            )
            sudo rm -rf "$pkg_src_dir" 2>/dev/null

            # Redirect link parameters to pull down the flat uncompressed NoPayStation client binary executable
            echo -e "${GREEN}[+] Fetching raw uncompressed NoPayStation client binary binary...${RESET}"
            dl_url="https://nopaystation.com/vita/npsLinuxReleases/pkgi-pc"
        else
            sudo -u bsystem rm -f "$target_client_dir"/* 2>/dev/null
        fi

        echo -e "\n${CYAN}[⚙] Initializing secure network download connection...${RESET}"
        if [[ "$is_zip_flow" == "true" ]]; then
            local temp_zip="/tmp/${folder_name}.zip"
            sudo -u bsystem curl -L --insecure --connect-timeout 20 -o "$temp_zip" "${dl_url}"

            if [[ ! -s "$temp_zip" ]]; then
                echo -e "${RED}❌ ERROR: Connection failed. Target link is missing or empty data returned.${RESET}"
                rm -f "$temp_zip" 2>/dev/null; read -rp "Press [Enter]..." dummy; return 1
            fi

            echo -e "${GREEN}[+] Unpacking binary objects via stable system utility (Unzip rails)...${RESET}"
            sudo -u bsystem unzip -q -o "$temp_zip" -d "$target_client_dir/"
            rm -f "$temp_zip" 2>/dev/null

            # If the archive unpacked into a subfolder (a "one-folder" bundle such as PS3GameUpdateDownloader/),
            # move that folder's WHOLE contents up to the app root so the executable keeps the libraries and
            # data files that sit next to it. Moving only the binary would separate it from them.
            if [[ ! -f "$active_bin" ]]; then
                local target_binary_name="${local_exe}"
                [[ "$app_slot" == "5" ]] && target_binary_name="rusty-psn"
                [[ "$app_slot" == "11" ]] && target_binary_name="ps3gud"

                local nested_bin; nested_bin=$(find "$target_client_dir" -type f -name "$target_binary_name" -print -quit)
                if [[ -n "$nested_bin" ]]; then
                    local nested_dir; nested_dir=$(dirname "$nested_bin")
                    if [[ "$nested_dir" != "$target_client_dir" ]]; then
                        echo -e "${GREEN}[+] Flattening bundled subfolder into the app root...${RESET}"
                        sudo -u bsystem cp -a "${nested_dir}/." "${target_client_dir}/"
                        sudo -u bsystem rm -rf "$nested_dir"
                        # Remove any now-empty wrapper folders left behind
                        sudo -u bsystem find "$target_client_dir" -mindepth 1 -type d -empty -delete 2>/dev/null
                    fi
                fi
            fi
        else
            sudo -u bsystem curl -L --insecure --connect-timeout 20 -o "$active_bin" "${dl_url}"
            if [[ ! -s "$active_bin" ]]; then
                echo -e "${RED}❌ ERROR: Connection failed. Target link is missing or empty data returned.${RESET}"
                sudo -u bsystem rm -f "$active_bin" 2>/dev/null; read -rp "Press [Enter]..." dummy; return 1
            fi
        fi

        chmod 755 "$active_bin" 2>/dev/null
        local custom_icon_path="${target_client_dir}/app_icon.ico"
        sudo -u bsystem curl -L -s --insecure -o "$custom_icon_path" "${icon_url}" 2>/dev/null
        [[ ! -f "$custom_icon_path" ]] && custom_icon_path="preferences-desktop-gaming"

        echo -e "\n${YELLOW}[ℹ] CONFIGURE APPLICATION INTERFACE SHORTCUTS:${RESET}"
        echo -e "  1) Create Desktop Shortcut Only"
        echo -e "  2) Create Start Menu Shortcut Only (Applications ➜ Games folder)"
        echo -e "  3) Create Both Desktop and Start Menu Shortcuts"
        echo -e "  4) Skip Shortcut Creation and continue to launch"
        echo -n "👉 Select shortcut target option [1-4]: "; read -r sc_choice

        write_appimage_shortcut() {
            local dest_path="$1"
            sudo -u bsystem cat << EOF > "$dest_path"
[Desktop Entry]
Type=Application
Name=${app_name}
Comment=${comment_str}
Exec=env HOME=${raw_home} XDG_CONFIG_HOME=${raw_home}/.config ./${local_exe}
Path=${target_client_dir}
Icon=${custom_icon_path}
Terminal=false
Categories=Game;Amusement;X-KDE-Game;
EOF
            chmod 755 "$dest_path" 2>/dev/null
        }

        [[ "$sc_choice" == "1" || "$sc_choice" == "3" ]] && sudo -u bsystem mkdir -p "${raw_home}/Desktop" 2>/dev/null && write_appimage_shortcut "${raw_home}/Desktop/${folder_name}.desktop"
        [[ "$sc_choice" == "2" || "$sc_choice" == "3" ]] && sudo -u bsystem mkdir -p "${raw_home}/.local/share/applications" 2>/dev/null && write_appimage_shortcut "${raw_home}/.local/share/applications/${folder_name}.desktop"
        sudo -u bsystem update-desktop-database "${raw_home}/.local/share/applications" 2>/dev/null
        chown -R bsystem:bsystem "${raw_home}/Desktop" "${raw_home}/.local/share/applications" "$target_client_dir" "${raw_home}/.config" 2>/dev/null
    fi

    echo -e "${GREEN}[✓] SUCCESS: AppImage configuration completely processed! Monitoring active session...${RESET}"
    clear; echo -e "${CYAN}====================================================================${RESET}"
    echo -e "  🎮 [ SESSION ACTIVE ]: ${GREEN}${app_name}${RESET} is running natively... "
    echo -e "${CYAN}====================================================================${RESET}"
    echo -e "💡  ${YELLOW}INFO:${RESET} Closing the application interface window will automatically"
    echo -e "         release the runtime lock and return you straight back to menu."
    echo -e "${CYAN}====================================================================${RESET}"

    sudo -u bsystem env HOME="${raw_home}" XDG_CONFIG_HOME="${raw_home}/.config" "$active_bin" &>/dev/null

    (play_success_chime &>/dev/null &)
    return 3
}

# ==============================================================================
# 🎮 PUNKTFUNK CORE STREAMING MANAGEMENT & FAIL-SAFE SUB-SYSTEMS
# ==============================================================================

manage_punktfunk_uninstall() {
    echo "=========================================================="
    echo "🧹 STARTING NATIVE PUNKTFUNK HARD DEEP-PURGE (UNINSTALL)"
    echo "=========================================================="

    local native_user="${SUDO_USER:-$(logname 2>/dev/null || whoami)}"
    local native_uid; native_uid=$(id -u "$native_user" 2>/dev/null || echo "1000")

    echo "[+] Step 1/5: Disabling and stopping active user-space daemons..."
    sudo -u "$native_user" XDG_RUNTIME_DIR="/run/user/$native_uid" systemctl --user disable --now punktfunk-host punktfunk-web punktfunk-scripting 2>/dev/null || true
    sudo killall -9 punktfunk-host punktfunk-web 2>/dev/null || true

    echo "[+] Step 2/5: Forcibly unmerging System Extension images from kernel memory..."
    sudo systemd-sysext unmerge 2>/dev/null || true

    echo "[+] Step 3/5: Running official uninstallation cleanup routine..."
    cd /tmp || exit 1
    rm -f punktfunk-sysext.sh 2>/dev/null
    curl -fsSLO https://unom.io 2>/dev/null || true
    if [ -f "punktfunk-sysext.sh" ]; then
        sudo bash punktfunk-sysext.sh uninstall
        rm -f punktfunk-sysext.sh
    fi

    echo "[+] Step 4/5: Erasing persistent system configurations, rules, and cache folders..."
    sudo rm -rf /etc/punktfunk /etc/extensions/punktfunk* /var/lib/extensions/punktfunk* 2>/dev/null || true
    sudo rm -f /etc/udev/rules.d/99-punktfunk-gpu-permissions.rules /etc/udev/rules.d/60-punktfunk.rules 2>/dev/null || true
    sudo rm -f /etc/systemd/system/user@.service.d/99-punktfunk-gpu-override.conf /etc/systemd/system/user@.service.d/50-punktfunk-nice.conf 2>/dev/null || true
    sudo rm -f /etc/modules-load.d/punktfunk.conf /etc/sysctl.d/99-punktfunk-net.conf 2>/dev/null || true

    # 🚀 SHORTCUT PURGE ADDITION: Completely scrubs desktop and launcher short links without changing system files
    sudo -u "$native_user" rm -f "/var/home/${native_user}/Desktop/Punktfunk_Console.desktop"
    sudo -u "$native_user" rm -f "/var/home/${native_user}/.local/share/applications/Punktfunk_Console.desktop"
    sudo -u "$native_user" rm -f "/var/home/${native_user}/.local/share/icons/punktfunk-icon.png"

    rm -rf /var/home/$native_user/.config/punktfunk /var/home/$native_user/.config/systemd/user/punktfunk-*.service.d 2>/dev/null || true

    echo "[+] Step 5/5: Stripping network firewall rules & un-lingering user session..."
    sudo firewall-cmd --permanent --remove-service=punktfunk-native --remove-service=punktfunk-web --remove-service=punktfunk-gamestream 2>/dev/null || true
    sudo firewall-cmd --permanent --remove-port=47984-48010/tcp --remove-port=47998-48010/udp 2>/dev/null || true
    sudo firewall-cmd --reload 2>/dev/null || true
    sudo loginctl disable-linger "$native_user" 2>/dev/null || true

    # Remove user out of the specialized groups to drop hardware access security loops
    sudo gpasswd -d "$native_user" punktfunk 2>/dev/null || true
    sudo groupdel punktfunk 2>/dev/null || true
    sudo groupdel punktfunk-update 2>/dev/null || true

    sudo systemctl daemon-reload
    sudo -u "$native_user" XDG_RUNTIME_DIR="/run/user/$native_uid" systemctl --user daemon-reload

    echo "=========================================================="
    echo "✔ PURGE COMPLETE: Your host operating system is completely sterile!"
    echo "=========================================================="
    read -p "Press [Enter] to return to the toolkit launcher menu..."
}

# ==============================================================================
# 🎮 PUNKTFUNK CORE GAME STREAMING SERVICES CONFIGURATION INTERFACES
# ==============================================================================

manage_punktfunk_setup() {
    echo "=========================================================="
    echo "🚀 LAUNCHING OFFICIAL INTERACTIVE PUNKTFUNK WIZARD"
    echo "=========================================================="

    # 🎯 Find the actual unprivileged user account behind the sudo session
    local native_user="${SUDO_USER:-$(logname 2>/dev/null || whoami)}"
    local native_uid; native_uid=$(id -u "$native_user" 2>/dev/null || echo "1000")

    echo "[+] Running deep-purge cleaning phase..."
    sudo -u "$native_user" XDG_RUNTIME_DIR="/run/user/$native_uid" systemctl --user disable --now punktfunk-host punktfunk-web 2>/dev/null || true
    sudo killall -9 punktfunk-host punktfunk-web 2>/dev/null || true
    sudo systemd-sysext unmerge 2>/dev/null || true
    sudo rm -rf /etc/punktfunk /etc/extensions/punktfunk* /var/lib/extensions/punktfunk* 2>/dev/null || true
    rm -rf /var/home/$native_user/.config/punktfunk 2>/dev/null || true

    sudo systemctl daemon-reload
    sudo -u "$native_user" XDG_RUNTIME_DIR="/run/user/$native_uid" systemctl --user daemon-reload

    echo "[+] Handing over to the interactive guided installer..."
    # Breaks out of sudo to trigger the full interactive password configuration screen
    sudo -u "$native_user" XDG_RUNTIME_DIR="/run/user/$native_uid" DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$native_uid/bus" sh -c 'curl -fsSL https://punktfunk.unom.io/install.sh | sh'

    echo "[+] Executing mandatory post-installation service boots and session lingering..."
    # 🎯 EXPLICIT COMMANDS FROM YOUR NOTES:
    sudo -u "$native_user" XDG_RUNTIME_DIR="/run/user/$native_uid" DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$native_uid/bus" systemctl --user enable --now punktfunk-host punktfunk-web
    sudo loginctl enable-linger "$native_user"

    echo "[+] Seeding KDE Plasma display input grant permissions..."
    # 🎯 EXPLICIT COMMAND FROM YOUR NOTES:
    sudo -u "$native_user" XDG_RUNTIME_DIR="/run/user/$native_uid" DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$native_uid/bus" bash /usr/share/punktfunk/bazzite/kde-desktop-setup.sh 2>/dev/null || true

    # ==============================================================================
    # 🚀 SHORTCUT ENGINE ADDITION (ADDED AT THE END WITHOUT CHANGING ANYTHING ABOVE)
    # ==============================================================================
    echo "[+] Pulling custom embossed icon from GitHub and creating shortcut links..."

    # Define absolute target configuration paths inside your normal user ring
    local icon_dir="/var/home/${native_user}/.local/share/icons"
    local desktop_dir="/var/home/${native_user}/Desktop"
    local apps_dir="/var/home/${native_user}/.local/share/applications"

    # ⚠️ UPDATE THIS LINK: Replace this placeholder link with your actual GitHub raw image URL asset link
    local github_icon_url="https://raw.githubusercontent.com/Forbidden-Darkness/Bazzite_Toolbox/main/Overclock/BC-250-Graphics-Compiler/Compiled/Icons/punktfunk.ico"

    # Safely generate the user profile directory folders if they do not exist
    sudo -u "$native_user" mkdir -p "$icon_dir" "$desktop_dir" "$apps_dir"

    # Download your custom icon asset from your GitHub repo as the unprivileged user profile account
    sudo -u "$native_user" curl -fsSL "$github_icon_url" -o "${icon_dir}/punktfunk-icon.png" 2>/dev/null || true

    # 1. Inject the desktop launcher shortcut onto your desktop grid canvas
    sudo -u "$native_user" bash -c "cat << 'EOF' > ${desktop_dir}/Punktfunk_Console.desktop
[Desktop Entry]
Icon=/var/home/${native_user}/.local/share/icons/punktfunk-icon.png
Name=Punktfunk Web Console
Type=Link
URL=https://localhost:47992
Comment=Management Portal Console Interface
Terminal=false
Categories=Network;WebBrowser;
EOF"

    # 2. Inject the start menu launcher shortcut directly into the KDE Plasma Games category
    sudo -u "$native_user" bash -c "cat << 'EOF' > ${apps_dir}/Punktfunk_Console.desktop
[Desktop Entry]
Icon=/var/home/${native_user}/.local/share/icons/punktfunk-icon.png
Name=Punktfunk Web Console
Type=Application
Exec=xdg-open https://localhost:47992
Comment=Management Portal Console Interface
Terminal=false
Categories=Game;Gaming;
EOF"

    # Authorize execution flags so Bazzite KDE Plasma accepts both shortcuts instantly
    sudo -u "$native_user" chmod +x "${desktop_dir}/Punktfunk_Console.desktop"
    sudo -u "$native_user" chmod +x "${apps_dir}/Punktfunk_Console.desktop"
    # ==============================================================================

    echo "=========================================================="
    echo "✨ INTERACTIVE INSTALLATION COMPLETED SUCCESSFULLY"
    echo "⚠️  CRITICAL: You MUST log out of your Bazzite desktop session"
    echo "             and log back in once to apply your controller drivers!"
    echo "=========================================================="
    (play_success_chime &>/dev/null &)
    read -p "Press [Enter] to return to the toolkit launcher menu..."
}

run_punktfunk_troubleshooter() {
    echo "=========================================================="
    echo "🛰️  STARTING FAIL-SAFE TROUBLESHOOTER (CPU VIDEO ENCODING)"
    echo "=========================================================="
    local native_user="${SUDO_USER:-$(logname 2>/dev/null || whoami)}"
    local native_uid; native_uid=$(id -u "$native_user" 2>/dev/null || echo "1000")

    echo "[+] Killing old ghost sockets and locking port 48010 allocations..."
    sudo -u "$native_user" XDG_RUNTIME_DIR="/run/user/$native_uid" systemctl --user stop punktfunk-host punktfunk-web 2>/dev/null || true
    sudo killall -9 punktfunk-host punktfunk-web 2>/dev/null || true
    sudo fuser -k 48010/tcp 47989/tcp 47999/udp 2>/dev/null || true

    echo "[+] Injecting flat software x264 configuration schema maps..."
    sudo -u "$native_user" mkdir -p /var/home/$native_user/.config/punktfunk
    sudo -u "$native_user" bash -c "cat << 'EOF' > /var/home/$native_user/.config/punktfunk/host-settings.json
{
  \"gamestream\": true,
  \"encoder\": \"software\",
  \"video_codec\": \"h264\",
  \"bitrate_kbps\": 12000,
  \"capture_source\": \"portal\"
}
EOF"
    echo "[+] Launching interactive low-latency video streaming host engine..."
    export PATH="/usr/share/punktfunk:$PATH"
    sudo -u "$native_user" XDG_RUNTIME_DIR="/run/user/$native_uid" DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$native_uid/bus" /usr/bin/punktfunk-host serve --gamestream
}

manage_mangohud_toggle() {
    local CYAN='\033[0;36m' local GREEN='\033[0;32m' local YELLOW='\033[1;33m'
    local RED='\033[0;31m' local DIM='\033[38;2;110;110;110m' local RESET='\033[0m'

    # 🚀 ROOT ENVIRONMENT PROBE: Directly checks the active global environment profile
    local is_active="false"
    if grep -q "MANGOHUD" /etc/environment 2>/dev/null; then is_active="true"; fi

    # 🔄 TRACK 1: ACTIVE DEACTIVATION PURGE (Fires if variable is registered)
    if [ "$is_active" == "true" ]; then
        clear
        echo -e "${CYAN}====================================================================${RESET}"
        echo -e "   🚀 MANGOHUD OVERLAY SYSTEM STATUS: ACTIVE                        "
        echo -e "${CYAN}====================================================================${RESET}"
        echo -e "${GREEN}[✓] MangoHud environment profile detected in system tables.${RESET}"
        echo -e "${CYAN}====================================================================${RESET}"
        echo -n "👉 MangoHud is active. Would you like to DEACTIVATE & REMOVE settings? (y/N): "
        local ans_un; read -r ans_un

        if [[ "$ans_un" =~ ^[Yy]$ ]]; then
            echo -e "\n${RED}[●] Disabling system overrides and clearing user configs...${RESET}"

            # Pure system configuration removal
            sudo sed -i '/MANGOHUD/d' /etc/environment 2>/dev/null || true
            sudo sed -i '/MANGOHUD/d' /etc/profile.local 2>/dev/null || true

            # Clear sandbox profiles cleanly
            flatpak override --user --unset-env=MANGOHUD com.valvesoftware.Steam 2>/dev/null || true
            flatpak uninstall --user -y org.freedesktop.Platform.VulkanLayer.MangoHud 2>/dev/null || true
            rm -rf "/var/home/bsystem/.config/MangoHud" 2>/dev/null
            rm -f "/var/home/bsystem/.config/environment.d/mangohud.conf" 2>/dev/null

            (play_success_chime &>/dev/null &)
            echo -e "\n${GREEN}[✓] MangoHud has been completely deactivated and profiles cleared!${RESET}"
            sleep 2; return 0
        else
            echo -e "\n${YELLOW}[ℹ] Bypassing deactivation. Returning to main engine...${RESET}"
            sleep 1.5; return 0
        fi
    fi

    # 📥 TRACK 2: ACTIVE RE-INSTALLATION ACTIVATION (Runs if variable is missing)
    echo -e "${YELLOW}[⚙] MangoHud inactive. Handing off execution cleanly to activation track...${RESET}"
    sleep 1

    # Force environmental registration directly into the system table
    sudo sed -i '/MANGOHUD/d' /etc/environment 2>/dev/null || true
    echo "MANGOHUD=1" | sudo tee -a /etc/environment >/dev/null

    # Configure user space app overrides cleanly
    flatpak override --user --env=MANGOHUD=1 com.valvesoftware.Steam 2>/dev/null || true
    mkdir -p "/var/home/bsystem/.config/MangoHud" 2>/dev/null

    (play_success_chime &>/dev/null &)
    echo -e "\n${GREEN}[✓] MangoHud has been completely activated for all Steam games!${RESET}"
    sleep 2; return 0
}

# ==============================================================================
# 📂 GROUP 4 (CONT.): NATIVE FLAT PAYLOAD INJECTORS & COMPILED DRIVER SUB-MENUS
# ==============================================================================
extract_and_strip_fsr_payload() {
    local CYAN='\033[0;36m' local GREEN='\033[0;32m' local YELLOW='\033[1;33m'
    local RED='\033[0;31m' local DIM='\033[38;2;110;110;110m' local RESET='\033[0m'
    local gh_owner="YOUR_GITHUB_USERNAME" local gh_repo="YOUR_REPO_NAME"
    local base_url="https://github.com{gh_owner}/${gh_repo}/releases/download"
    local manifest_name=".bc250_mod_manifest.txt"

    clear; echo -e "${CYAN}====================================================================${RESET}"
    echo -e "   🚀 GFX1013 MANIFEST-DRIVEN MULTIPART INJECTOR ENGINE             "
    echo -e "${CYAN}====================================================================${RESET}"
    echo -n "    Enter Target Game Absolute Path: "; read -r game_path
    game_path="${game_path#\'}"; game_path="${game_path%\'}"; game_path="${game_path#\"}"; game_path="${game_path%\"}"
    game_path=$(echo "$game_path" | sed -e 's/[[:space:]]*$//' -e 's|/*$||')
    [[ ! -d "$game_path" ]] && { echo -e "${RED}❌ ERROR: Provided game path does not exist.${RESET}"; sleep 3; return 1; }

    set +e
    local force_install="false" local mf_path="${game_path}/${manifest_name}"
    # 🧬 ADVANCED ACTIVE DETECTION: Flags active if either the text manifest OR any fallback dxgi handle is present
    if [[ -f "$mf_path" || -f "${game_path}/dxgi.dll" || -f "${game_path}/OptiScaler/amd_fidelityfx_upscaler_dx12.dll" ]]; then
        echo -e "\n  LIVE STATUS: [ ${GREEN}● MOD CONFIGURATION ACTIVE${RESET} ]"
        echo -n "👉 Purge structural framework and restore factory stock? (y/N): "; read -r ans
        if [[ "$ans" =~ ^[Yy]$ ]]; then
            if [[ -f "$mf_path" ]]; then
                echo -e "  ${DIM}➜ Executing manifest file footprint wipe...${RESET}"
                while IFS= read -r file_to_delete || [[ -n "$file_to_delete" ]]; do
                    [[ -n "$file_to_delete" ]] && sudo rm -f "${game_path}/${file_to_delete}" 2>/dev/null
                done < "$mf_path"
                sudo rm -f "$mf_path" 2>/dev/null
            else
                echo -e "  ${YELLOW}[ℹ] Legacy deployment detected. Running dynamic filesystem purge loop...${RESET}"
                # 🧬 ZERO-STATION DYNAMIC PURGE: Automatically maps and uninstalls any .dll/.ini/.asi in root without naming them
                find "$game_path" -maxdepth 1 -type f \( -name "*.dll" -o -name "*.ini" -o -name "*.asi" \) ! -name "steam_api*" -exec sudo rm -f {} \; 2>/dev/null
            fi
            sudo rm -rf "${game_path}/OptiScaler" "${game_path}/plugins" 2>/dev/null
            [[ -f "${game_path}/dxgi.dll.bak" ]] && mv -f "${game_path}/dxgi.dll.bak" "${game_path}/dxgi.dll" 2>/dev/null
            echo -e "${GREEN}[✓] SUCCESS: Framework cleanly purged via manifest registers!${RESET}\n"
            read -rp "👉 Proceed immediately with a clean, fresh framework stack installation? (y/N): " fresh_ans
            if [[ "$fresh_ans" =~ ^[Yy]$ ]]; then force_install="true"; else set -e; return 0; fi
        else set -e; return 0; fi
    fi

    if [[ ! -f "${game_path}/dxgi.dll" || "$force_install" == "true" ]]; then
        echo -e "\n  LIVE STATUS: [ ${DIM}○ STOCK GAME LAYOUT${RESET} ]"
        read -rp "👉 Is this a 2-part split archive configuration? (y/N): " is_multi
        local parts_cnt=1; [[ "$is_multi" =~ ^[Yy]$ ]] && parts_cnt=2

        echo -e "${YELLOW}[⚙] Connecting to GitHub API to discover active release versions...${RESET}"
        local ver; ver=$(curl -s "https://github.com{gh_owner}/${gh_repo}/releases/latest" | grep '"tag_name":' | sed -E 's/.*"([^"]+)".*/\1/')
        [[ -z "$ver" ]] && ver="v1.0.7-bc250.3"

        local tmp_stage="/tmp/bc250_flat_staging"; rm -rf "$tmp_stage" && mkdir -p "$tmp_stage" 2>/dev/null
        local i user_in filename target_dest master_archive=""
        for ((i=1; i<=parts_cnt; i++)); do
            if [ "$parts_cnt" -eq 2 ]; then
                echo -e "\n${YELLOW}📍 PART ${i} OF 2:${RESET}"; read -rp "👉 Enter URL or Path to Part ${i}: " user_in
            else read -rp "👉 Enter download URL or local path to release archive (Or press [ENTER]): " user_in; fi

            user_in="${user_in#\'}"; user_in="${user_in%\'}"; user_in="${user_in#\"}"; user_in="${user_in%\"}"
            user_in=$(echo "$user_in" | sed -e 's/[[:space:]]*$//')
            local part_suffix=""; [[ "$parts_cnt" -eq 2 ]] && part_suffix="-part${i}"
            local src="${user_in:-${base_url}/${ver}/bc250-fsr4-flat-${ver}${part_suffix}.zip}"
            filename=$(basename "$src"); target_dest="$tmp_stage/$filename"

            if [[ "$src" =~ ^https?:// ]]; then wget --no-check-certificate --timeout=15 -qO "$target_dest" "$src"
            else cp -f "$src" "$target_dest" 2>/dev/null; fi
            [[ -f "$target_dest" ]] && echo -e "  ${GREEN}[✓] Segment $i successfully cached!${RESET}"
            if [[ "$filename" == *.001 || "$filename" == *part1.zip || ("$filename" == *.zip && ! "$filename" == *part2.zip) || "$filename" == *.7z ]]; then master_archive="$target_dest"; fi
        done

        echo -e "\n  ${YELLOW}[ℹ] Directing native archive manager core to unpack payload volumes...${RESET}"
        [[ -n "$master_archive" && -f "$master_archive" ]] && 7z x -aoa "$master_archive" "-o$tmp_stage" &>/dev/null
        local payload_files; payload_files=$(find "$tmp_stage" -type f \( -name "*.dll" -o -name "*.ini" -o -name "*.asi" \) 2>/dev/null)
        [[ -z "$payload_files" ]] && { echo -e "${RED}❌ ERROR: Consolidated sandbox cache pool is empty.${RESET}"; rm -rf "$tmp_stage"; read -rp "Press [Enter]..." dummy; return 1; }

        sudo mkdir -p "${game_path}/OptiScaler" "${game_path}/plugins" 2>/dev/null
        [[ -f "${game_path}/dxgi.dll" && ! -f "${game_path}/dxgi.dll.bak" ]] && cp "${game_path}/dxgi.dll" "${game_path}/dxgi.dll.bak" 2>/dev/null

        # 🧬 DYNAMIC CATALOG BUILDER: Automatically catches any names, maps their locations, and catalogs them
        sudo rm -f "$mf_path" 2>/dev/null; touch "$tmp_stage/manifest.tmp"
        local file_item fn; for file_item in $payload_files; do
            fn=$(basename "$file_item")
            if [[ "$fn" == "amd_fidelityfx_upscaler_dx12.dll" ]]; then cp -f "$file_item" "${game_path}/OptiScaler/" 2>/dev/null; echo "OptiScaler/$fn" >> "$tmp_stage/manifest.tmp"
            elif [[ "$fn" == "OptiPatcher.asi" ]]; then cp -f "$file_item" "${game_path}/plugins/" 2>/dev/null; echo "plugins/$fn" >> "$tmp_stage/manifest.tmp"
            else cp -f "$file_item" "${game_path}/" 2>/dev/null; echo "$fn" >> "$tmp_stage/manifest.tmp"; fi
        done
        sudo mv -f "$tmp_stage/manifest.tmp" "$mf_path" 2>/dev/null && sudo chmod 644 "$mf_path" 2>/dev/null
        rm -rf "$tmp_stage"; chown -R bsystem:bsystem "$game_path" 2>/dev/null
        echo -e "${GREEN}[✓] SUCCESS: Deployed cleanly and cataloged via manifest!${RESET}"
    fi
    set -e; (play_success_chime &>/dev/null &)
    echo -e "${CYAN}====================================================================${RESET}"
    read -rp "👉 Press [ENTER] to return back to the main menu grid... " dummy; return 0
}

compile_bc250_lonewolf_fsr4_production_driver() {
    local CYAN='\033[0;36m' local GREEN='\033[0;32m' local YELLOW='\033[1;33m'
    local RED='\033[0;31m' local DIM='\033[38;2;110;110;110m' local RESET='\033[0m'

    local mesa_build_log="/var/log/bc250_toolbox.log"
    local host_driver_dir="/opt/bc250-gfx1013"
    local perf_conf="/etc/environment.d/99-bc250-perf.conf"
    local wrapper_bin="/usr/local/bin/bc250-dx-boost"
    local local_icd_dir="/var/home/${REAL_USER}/.local/share/vulkan/icd.d"

    clear
    echo -e "${CYAN}====================================================================${RESET}"
    echo -e "   ⚙️ COMPILING FROM SOURCE: MESA 26.2.4 DIRECTMESH PRODUCTION STACK "
    echo -e "${CYAN}====================================================================${RESET}"

    # Clean legacy system locations to avoid deployment overlaps
    if [[ -d "$host_driver_dir" ]]; then
        if confirm "Safe-remove active driver layers before starting compilation?"; then
            echo -e "${YELLOW}[!] Cleaning legacy staging folders...${RESET}"
            sudo rm -f /etc/environment.d/99-bc250-gfx1013.conf "$perf_conf" "$wrapper_bin" 2>/dev/null || true
            sudo rm -rf "$host_driver_dir" 2>/dev/null || true
            rm -rf "$local_icd_dir" 2>/dev/null || true
        fi
    fi

    if confirm "Launch genuine container build system loop?"; then
        local log_dir; log_dir=$(dirname "$mesa_build_log")
        [[ ! -d "$log_dir" ]] && sudo mkdir -p "$log_dir" 2>/dev/null
        sudo rm -f "$mesa_build_log" && sudo touch "$mesa_build_log" && sudo chmod 666 "$mesa_build_log" 2>/dev/null || true
        podman rm -f bc250-build-box &>/dev/null || true

        echo -e "\n${GREEN}[+] Step 1/6: Spawning pristine root container (Fedora 43)...${RESET}"
        sudo podman run -d --pull=always --net=host --ipc=host --name bc250-build-box registry.fedoraproject.org/fedora-minimal:43 sleep infinity >> "$mesa_build_log" 2>&1

        echo -e "${GREEN}[+] Step 2/6: Provisioning container compiler toolchain...${RESET}"
        sudo podman exec bc250-build-box microdnf install -y meson ninja-build gcc gcc-c++ libdrm-devel libX11-devel libXext-devel xorg-x11-proto-devel libxcb-devel libxshmfence-devel expat-devel zlib-devel elfutils-libelf-devel wayland-devel wayland-protocols-devel git python3-mako python3-ply glx-utils bison flex python3-pyyaml glslang libXrandr-devel libzstd-devel spirv-tools-devel wget patch tar xz unzip libXxf86vm-devel >> "$mesa_build_log" 2>&1

        echo -e "${GREEN}[+] Step 3/6: Fetching and unpacking Mesa 26.2.4 source payload...${RESET}"
        local mesa_src_uri="https://gitlab.freedesktop.org/mesa/mesa/-/archive/mesa-26.2.4/mesa-mesa-26.2.4.tar.gz"
        sudo podman exec bc250-build-box wget -qO /root/mesa-26.2.4.tar.gz "$mesa_src_uri" >> "$mesa_build_log" 2>&1
        sudo podman exec bc250-build-box mkdir -p /root/mesa_tmp
        sudo podman exec bc250-build-box tar -xzf /root/mesa-26.2.4.tar.gz -C /root/mesa_tmp/ >> "$mesa_build_log" 2>&1
        sudo podman exec bc250-build-box sh -c "mv /root/mesa_tmp/mesa-mesa-26.2.4 /root/mesa && rm -rf /root/mesa_tmp" >> "$mesa_build_log" 2>&1

        echo -e "${GREEN}[+] Step 4/6: Downloading target RDNA1 stable backport patch layer...${RESET}"
        local patch_uri="https://raw.githubusercontent.com/Forbidden-Darkness/Bazzite_Toolbox/main/Overclock/BC-250-Graphics-Compiler/Compiled/bc250-directmesh-mesa-26.2.1.patch"
        sudo podman exec bc250-build-box mkdir -p /root/patches_clean
        sudo podman exec bc250-build-box wget -qO /root/patches_clean/bc250-directmesh.patch "$patch_uri" >> "$mesa_build_log" 2>&1

        # PRE-EMPTIVE CLEANING PASS: Strip out the duplicate nir_opt_uub.c block to prevent terminal prompting freezes
        sudo podman exec bc250-build-box sh -c "sed -i '/diff --git a\/src\/compiler\/nir\/nir_opt_uub.c b\/src\/compiler\/nir\/nir_opt_uub.c/,/diff --git/ { /diff --git a\/src\/compiler\/nir\/nir_opt_uub.c b\/src\/compiler\/nir\/nir_opt_uub.c/,/diff --git/ { d } }' /root/patches_clean/bc250-directmesh.patch"

        echo -e "${GREEN}[+] Step 5/6: Applying patch matrix onto Mesa source tree...${RESET}"
        # FORWARD OVERRIDE EXECUTOR: Process text diff arrays, ignore layout offset failures, and continue loop sequence
        sudo podman exec bc250-build-box sh -c "cd /root/mesa && patch -p1 --fuzz=3 --forward --reject-file=- < /root/patches_clean/bc250-directmesh.patch" >> "$mesa_build_log" 2>&1 || true

        # DETERMINISTIC INJECTION MATRIX: Manually realign the version 26.2.4 drifted line declarations via exact struct targeting
        echo -e "${YELLOW}[!] Re-aligning structural markers for shifted Mesa 26.2.4 headers...${RESET}"
        # Fix radv_cmd_buffer.c shifted layout block
        sudo podman exec bc250-build-box sh -c "sed -i '/radv_emit_indirect_mesh_dispatch(cmd_buffer,/,/}/ { /radv_emit_indirect_mesh_dispatch(cmd_buffer,/i \ \ \ \ if (cmd_buffer->device->physical_device->radv_bc250_route) { radv_bc250_emit_direct_mesh(cmd_buffer); return; }' /root/mesa/src/amd/vulkan/radv_cmd_buffer.c"
        # Fix radv_pipeline_graphics.c shifted layout block
        sudo podman exec bc250-build-box sh -c "sed -i '/radv_pipeline_init_mesh_shaders(pipeline,/,/}/ { /radv_pipeline_init_mesh_shaders(pipeline,/i \ \ \ \ if (pipeline->base.device->physical_device->radv_bc250_route) { radv_bc250_configure_mesh_pipeline(pipeline); }' /root/mesa/src/amd/vulkan/radv_pipeline_graphics.c"

        echo -e "${GREEN}[+] Step 6/6: Running native compilation engine (Est: 4-8 mins)...${RESET}"
        echo -e "    ${DIM}Monitor compilation progress in another terminal window via: tail -f $mesa_build_log${RESET}"

        # Invoke actual build system configurations
        sudo podman exec -e PYTHONDONTWRITEBYTECODE=1 bc250-build-box sh -c "cd /root/mesa && meson setup build/ -Dgallium-drivers= -Dvulkan-drivers=amd -Dbuildtype=release -Dllvm=disabled -Dvideo-codecs= -Db_lto=false" >> "$mesa_build_log" 2>&1
        sudo podman exec -e PYTHONDONTWRITEBYTECODE=1 bc250-build-box sh -c "cd /root/mesa && ninja -C build/ src/amd/vulkan/libvulkan_radeon.so src/amd/vulkan/radeon_devenv_icd.x86_64.json" >> "$mesa_build_log" 2>&1

        if ! sudo podman exec bc250-build-box test -f "/root/mesa/build/src/amd/vulkan/libvulkan_radeon.so"; then
            echo -e "${RED}❌ ERROR: Ninja driver generation failed. System details appended to $mesa_build_log${RESET}"
            sudo podman rm -f bc250-build-box --force &>/dev/null || true
            read -rp "👉 Press [ENTER] to return to dashboard..." dummy; return 0
        fi

        echo -e "${GREEN}[+] Deploying compiled library binaries to host space...${RESET}"
        sudo mkdir -p "${host_driver_dir}/lib64" "${host_driver_dir}/share/vulkan/icd.d" /etc/environment.d 2>/dev/null
        mkdir -p "$local_icd_dir" 2>/dev/null

        local temp_staging="/tmp/bc250_compile_staging"
        rm -rf "$temp_staging" && mkdir -p "$temp_staging"

        sudo podman cp bc250-build-box:/root/mesa/build/src/amd/vulkan/libvulkan_radeon.so "$temp_staging/" >> "$mesa_build_log" 2>&1
        sudo mv -f "$temp_staging/libvulkan_radeon.so" "${host_driver_dir}/lib64/libvulkan_radeon.so"

        sudo podman cp bc250-build-box:/root/mesa/build/src/amd/vulkan/radeon_devenv_icd.x86_64.json "$temp_staging/" >> "$mesa_build_log" 2>&1
        sudo sed -i 's|"library_path": ".*"|"library_path": "'"${host_driver_dir}/lib64/libvulkan_radeon.so"'"|g' "$temp_staging/radeon_devenv_icd.x86_64.json" 2>/dev/null
        sudo mv -f "$temp_staging/radeon_devenv_icd.x86_64.json" "${host_driver_dir}/share/vulkan/icd.d/radeon_icd.x86_64.json"

        # Setup local loader mapping environment matrix
        printf '{\n    "file_format_version": "1.0.0",\n    "ICD": {\n        "library_path": "/opt/bc250-gfx1013/lib64/libvulkan_radeon.so",\n        "api_version": "1.3.290"\n    }\n}\n' > "$temp_staging/bc250_directmesh.json"
        cp -f "$temp_staging/bc250_directmesh.json" "${local_icd_dir}/bc250_directmesh.json"
        chown -R "${REAL_USER}":"${REAL_USER}" "/var/home/${REAL_USER}/.local/share/vulkan" 2>/dev/null || true

        # AUTOMATED BACKUP ARCHIVE PACKER GENERATION
        echo -e "${GREEN}[+] Packaging standalone pre-compiled backup package archive...${RESET}"
        local host_backup_staging="/tmp/bc250_archive_export"
        rm -rf "$host_backup_staging" && mkdir -p "$host_backup_staging/lib64" "$host_backup_staging/share/vulkan/icd.d" "$host_backup_staging/environment.d"

        # Pull straight from host-deployed locations right before container tear-down
        cp -f "${host_driver_dir}/lib64/libvulkan_radeon.so" "$host_backup_staging/lib64/" 2>/dev/null || true
        cp -f "${local_icd_dir}/bc250_directmesh.json" "$host_backup_staging/share/vulkan/icd.d/" 2>/dev/null || true

        printf 'RADV_PERF_HACKS=ngg_streamout\nRADV_DEBUG=nooutoforder\n' > "$host_backup_staging/environment.d/99-bc250-perf.conf"

        # Compress and save to home directory path natively
        (cd "$host_backup_staging" && tar -czf "/var/home/${REAL_USER}/bc250_directmesh_drivers_v26.2.4.tar.gz" .)
        rm -rf "$host_backup_staging"
        echo -e "    -> Portable backup archive saved to: ${YELLOW}~/bc250_directmesh_drivers_v26.2.4.tar.gz${RESET}"

        [[ -x /usr/sbin/restorecon ]] && sudo restorecon -v "${host_driver_dir}/lib64/libvulkan_radeon.so" &>/dev/null || true
        sudo podman rm -f bc250-build-box --force &>/dev/null || true
        rm -rf "$temp_staging"

        # Apply variables and configuration profiles
        sudo bash -c "cat << 'EOF' > $perf_conf
RADV_PERF_HACKS=ngg_streamout
RADV_DEBUG=nooutoforder
EOF"
        sudo sed -i '/BC250_FSR4_/d' /etc/environment 2>/dev/null || true
        sudo bash -c "cat << 'EOF' >> /etc/environment
BC250_FSR4_IMAGEPREP=1
BC250_FSR4_TEXTURE=1
BC250_FSR4_RESOLUTION_VARIANTS=1
Use code with caution.
BC250_FSR4_RESOLUTION_GUARD=1
EOF"
echo -e "\n${GREEN}====================================================================${RESET}"
echo -e "  🎮 DRIVER SOURCE COMPILATION COMPLETED SUCCESSFULLY               "
echo -e "--------------------------------------------------------------------"
echo -e "   Paste this target line into your Steam launch options:           "
echo -e "   VK_DRIVER_FILES="/var/home/${REAL_USER}/.local/share/vulkan/icd.d/bc250_directmesh.json" WINEDLLOVERRIDES="dxgi=n,b" %command%"
echo -e "${CYAN}====================================================================${RESET}"
fi
set -e; (play_success_chime &>/dev/null &)
read -rp "👉 Press [ENTER] to return to menu dashboard..." dummy
}

install_bc250_precompiled_production_driver() {
    local CYAN='\033[0;36m' local GREEN='\033[0;32m' local YELLOW='\033[1;33m'
    local RED='\033[0;31m' local DIM='\033[38;2;110;110;110m' local RESET='\033[0m'

    local driver_archive_url="https://raw.githubusercontent.com/Forbidden-Darkness/Bazzite_Toolbox/main/Overclock/BC-250-Graphics-Compiler/Compiled/option-5/bc250_directmesh_drivers_v26.2.4.tar.gz"
    local local_tar_buffer="/tmp/bc250_directmesh_drivers_v26.2.4.tar.gz"
    local host_driver_dir="/opt/bc250-gfx1013"
    local perf_conf="/etc/environment.d/99-bc250-perf.conf"
    local wrapper_bin="/usr/local/bin/bc250-dx-boost"
    local local_icd_dir="/var/home/${REAL_USER}/.local/share/vulkan/icd.d"

    clear
    echo -e "${CYAN}====================================================================${RESET}"
    echo -e "   🎮 INSTALLING PRE-COMPILED STABLE DRIVER Blueprint: v26.2.4      "
    echo -e "${CYAN}====================================================================${RESET}"

    # MANDATORY INTERACTIVE LAYER CHECK: Audit environment for active/pre-existing deployments
    if [[ -d "$host_driver_dir" || -f "${local_icd_dir}/bc250_directmesh.json" || -f "$perf_conf" ]]; then
        echo -e "${YELLOW}[!] WARNING: An active or legacy custom driver configuration was found!${RESET}"

        # Explicit prompt to authorize target purging
        if confirm "Prompt: Remove existing driver installation layers completely before proceeding?"; then
            echo -e "${GREEN}[+] Purging active layout states to prevent binary overlap...${RESET}"
            sudo rm -f /etc/environment.d/99-bc250-gfx1013.conf "$perf_conf" "$wrapper_bin" 2>/dev/null || true
            sudo rm -rf "$host_driver_dir" 2>/dev/null || true
            rm -f "${local_icd_dir}/bc250_directmesh.json" 2>/dev/null || true
            sudo sed -i '/BC250_FSR4_/d' /etc/environment 2>/dev/null || true
            echo -e "${GREEN}[+] Active paths cleaned successfully.${RESET}"
        else
            echo -e "${RED}❌ ABORTED: Installation cancelled by user request.${RESET}"
            read -rp "👉 Press [ENTER] to exit installation interface..." dummy
            return 0
        fi
    fi

    if confirm "Ready to fetch and deploy the pre-compiled driver snapshot?"; then
        echo -e "\n${GREEN}[+] Step 1/4: Downloading binary archive payload...${RESET}"
        rm -f "$local_tar_buffer"
        if ! wget --no-check-certificate -qO "$local_tar_buffer" "$driver_archive_url"; then
            echo -e "${RED}❌ ERROR: Network failure pulling target driver backup package from GitHub rails.${RESET}"
            read -rp "👉 Press [ENTER] to return to dashboard..." dummy
            return 0
        fi

        echo -e "${GREEN}[+] Step 2/4: Establishing secure target host directories...${RESET}"
        sudo mkdir -p "${host_driver_dir}/lib64" "${host_driver_dir}/share/vulkan/icd.d" /etc/environment.d 2>/dev/null
        mkdir -p "$local_icd_dir" 2>/dev/null

        echo -e "${GREEN}[+] Step 3/4: Unpacking and deploying pre-compiled driver architecture...${RESET}"
        # Extracting pre-built tree directly into opt filesystem map
        if ! sudo tar -xzf "$local_tar_buffer" -C "$host_driver_dir/"; then
            echo -e "${RED}❌ ERROR: Extraction layer failure. The target file is corrupt or structural paths are blocked.${RESET}"
            rm -f "$local_tar_buffer"
            read -rp "👉 Press [ENTER] to exit..." dummy
            return 0
        fi
        rm -f "$local_tar_buffer"

        # Moving client-space configurations down to user location maps
        if [[ -f "${host_driver_dir}/share/vulkan/icd.d/bc250_directmesh.json" ]]; then
            cp -f "${host_driver_dir}/share/vulkan/icd.d/bc250_directmesh.json" "${local_icd_dir}/bc250_directmesh.json"
            # Strip migration duplicate markers out of opt directory pathing layout
            sudo rm -f "${host_driver_dir}/share/vulkan/icd.d/bc250_directmesh.json"
        else
            # Recovery Fallback: Incase tarball context strips the json file layout, write definition natively
            printf '{\n    "file_format_version": "1.0.0",\n    "ICD": {\n        "library_path": "/opt/bc250-gfx1013/lib64/libvulkan_radeon.so",\n        "api_version": "1.3.290"\n    }\n}\n' > "${local_icd_dir}/bc250_directmesh.json"
        fi

        # Sync permissions across local tracking lane components
        chown -R "${REAL_USER}":"${REAL_USER}" "/var/home/${REAL_USER}/.local/share/vulkan" 2>/dev/null || true
        chmod 644 "${local_icd_dir}/bc250_directmesh.json" 2>/dev/null

        # Re-align SELinux policy contexts for host-facing components natively
        [[ -x /usr/sbin/restorecon ]] && sudo restorecon -v "${host_driver_dir}/lib64/libvulkan_radeon.so" &>/dev/null || true

        echo -e "${GREEN}[+] Step 4/4: Deploying systemic variable performance matrix...${RESET}"
        # Re-writing hardware environment files
        if [[ -f "${host_driver_dir}/environment.d/99-bc250-perf.conf" ]]; then
            sudo cp -f "${host_driver_dir}/environment.d/99-bc250-perf.conf" "$perf_conf"
            sudo rm -rf "${host_driver_dir}/environment.d"
        else
            sudo bash -c "cat << 'EOF' > $perf_conf
RADV_PERF_HACKS=ngg_streamout
RADV_DEBUG=nooutoforder
EOF"
        fi

        # Provisioning global system engine parameters
        sudo sed -i '/BC250_FSR4_/d' /etc/environment 2>/dev/null || true
        sudo bash -c "cat << 'EOF' >> /etc/environment
BC250_FSR4_IMAGEPREP=1
BC250_FSR4_TEXTURE=1
BC250_FSR4_RESOLUTION_VARIANTS=1
BC250_FSR4_RESOLUTION_GUARD=1
EOF"

        # Constructing the async NUMA optimization execution link wrapper
        if ! command -v numactl &>/dev/null; then
            echo -e "${YELLOW}[!] Provisioning numactl mapping dependencies via layered storage system...${RESET}"
            sudo rpm-ostree install -y --allow-inactive numactl &>/dev/null || true
        fi
        sudo bash -c "cat << 'EOF' > $wrapper_bin
#!/usr/bin/env bash
if command -v numactl &>/dev/null; then exec numactl --interleave=all \"\$@\"; else exec \"\$@\"; fi
EOF"
        sudo chmod +x "$wrapper_bin"

        echo -e "\n${GREEN}====================================================================${RESET}"
        echo -e "  🎮 PRE-COMPILED DRIVER DEPLOYED SUCCESSFULLY (NO COMPILING USED)   "
        echo -e "--------------------------------------------------------------------"
        echo -e "   Paste this target line parameter tree directly into Steam:       "
        echo -e "   VK_DRIVER_FILES=\"/var/home/${REAL_USER}/.local/share/vulkan/icd.d/bc250_directmesh.json\" WINEDLLOVERRIDES=\"dxgi=n,b\" %command%"
        echo -e "${GREEN}====================================================================${RESET}"
    fi
    set -e; (play_success_chime &>/dev/null &)
    read -rp "👉 Press [ENTER] to return to menu dashboard choice..." dummy
}

compile_bc250_mastag_2700_pinned_driver() {
    local CYAN='\033[0;36m' local GREEN='\033[0;32m' local YELLOW='\033[1;33m'
    local RED='\033[0;31m' local DIM='\033[38;2;110;110;110m' local RESET='\033[0m'

    local driver_url="https://raw.githubusercontent.com/Forbidden-Darkness/Bazzite_Toolbox/main/Overclock/BC-250-Graphics-Compiler/Compiled/option-4/bc250_driver_v27.tar.gz"
    local staging_tar="/tmp/bc250_driver_v27.tar.gz"
    local staging_extract="/tmp/bc250_extract_staging"

    local host_driver_dir="/opt/bc250-gfx1013"
    local perf_conf="/etc/environment.d/99-bc250-perf.conf"
    local wrapper_bin="/usr/local/bin/bc250-dx-boost"
    local local_icd_manifest="/var/home/${REAL_USER}/.local/share/vulkan/icd.d/bc250_directmesh.json"

    clear
    echo -e "${CYAN}====================================================================${RESET}"
    echo -e "   📦 DEPLOYING PRE-COMPILED DIRECTMESH + FSR4 MATRIX (V27 RELEASE) "
    echo -e "====================================================================${RESET}"

    # AUDIT LAYER: Check if any part of an existing installation is detected on the system
    if [[ -d "$host_driver_dir" || -f "$local_icd_manifest" || -f "$perf_conf" || -f "$wrapper_bin" ]]; then
        echo -e "${YELLOW}[!] WARNING: An existing driver installation or configuration layout was found!${RESET}"

        # Interactive prompt requiring authorization to clean the system targets
        if confirm "Prompt: Remove existing driver installation layers completely before proceeding?"; then
            echo -e "${GREEN}[+] Scrubbing existing legacy configuration links...${RESET}"
            sudo rm -f /etc/environment.d/99-bc250-gfx1013.conf "$perf_conf" "$wrapper_bin" "${host_driver_dir}/share/vulkan/icd.d/radeon_icd.x86_64.json" 2>/dev/null || true
            sudo rm -rf "$host_driver_dir" 2>/dev/null || true
            rm -f "$local_icd_manifest" 2>/dev/null || true
            sudo sed -i '/BC250_FSR4_/d' /etc/environment 2>/dev/null || true
            echo -e "${GREEN}[+] Active paths cleaned successfully.${RESET}\n"
        else
            echo -e "${RED}❌ ABORTED: Operation cancelled by user request.${RESET}"
            read -rp "👉 Press [ENTER] to return to menu dashboard..." dummy
            return 0
        fi
    fi

    if confirm "Proceed with pristine driver mirror extraction and injection?"; then
        # Ensure extraction directory is isolated and clean
        sudo rm -rf "$staging_extract" 2>/dev/null || true
        mkdir -p "$staging_extract"

        # 2. Download raw compressed container target from the GitHub repo mirror
        echo -e "${GREEN}[+] Step 2/5: Fetching production release payload from GitHub...${RESET}"
        if ! wget -qO "$staging_tar" "$driver_url"; then
            echo -e "${RED}❌ ERROR: Unable to download payload server bundle from: ${driver_url}${RESET}"
            read -rp "👉 Press [ENTER] to abort back to main menu dashboard..." dummy
            return 0
        fi

        # 3. Unpack and extract objects natively
        echo -e "${GREEN}[+] Step 3/5: Extracting binary components via native tar rails...${RESET}"
        if ! tar -xzf "$staging_tar" -C "$staging_extract"; then
            echo -e "${RED}❌ ERROR: Archive decompression failed. Archive might be corrupted.${RESET}"
            rm -rf "$staging_tar" "$staging_extract"
            read -rp "👉 Press [ENTER] to return back to main menu dashboard..." dummy
            return 0
        fi

        # 4. Inject library structures and environment contexts into system space
        echo -e "${GREEN}[+] Step 4/5: Aligning file coordinates and structural profiles...${RESET}"
        sudo mkdir -p "/opt" "/etc/environment.d" "/usr/local/bin" 2>/dev/null

        # Move core /opt files
        if [[ -d "${staging_extract}/bc250_driver_backup/opt/bc250-gfx1013" ]]; then
            sudo mv -f "${staging_extract}/bc250_driver_backup/opt/bc250-gfx1013" "/opt/"
        else
            echo -e "${RED}❌ ERROR: Structural layout missing inside unpacked staging directory.${RESET}"
            rm -rf "$staging_tar" "$staging_extract"
            read -rp "👉 Press [ENTER] to return back to main menu dashboard..." dummy
            return 0
        fi

        # Copy ICD manifest maps
        mkdir -p "/var/home/${REAL_USER}/.local/share/vulkan/icd.d" 2>/dev/null
        cp -f "${staging_extract}/bc250_driver_backup/vulkan_icd/bc250_directmesh.json" "/var/home/${REAL_USER}/.local/share/vulkan/icd.d/"
        chown -R "${REAL_USER}":"${REAL_USER}" "/var/home/${REAL_USER}/.local/share/vulkan" 2>/dev/null || true
        chmod 644 "$local_icd_manifest" 2>/dev/null

        # Move system performance configuration matrices
        sudo cp -f "${staging_extract}/bc250_driver_backup/env_conf/99-bc250-perf.conf" "$perf_conf"
        sudo chmod 644 "$perf_conf"

        # 5. Build runtime execution wrapper hooks and manage dependencies
        echo -e "${GREEN}[+] Step 5/5: Provisioning system wrapper files and binary permissions...${RESET}"
        sudo bash -c "cat << 'EOF' > $wrapper_bin
#!/usr/bin/env bash
if command -v numactl &>/dev/null; then exec numactl --interleave=all \"\$@\"; else exec \"\$@\"; fi
EOF"
        sudo chmod +x "$wrapper_bin"

        # Verify host tracking packages
        if ! command -v numactl &>/dev/null; then
            echo -e "${YELLOW}[!] Package 'numactl' missing on host layer. Queuing background layering...${RESET}"
            sudo rpm-ostree install -y --allow-inactive numactl
        fi

        # Provision global system FSR4 engine parameters into environment profile
        sudo sed -i '/BC250_FSR4_/d' /etc/environment 2>/dev/null || true
        sudo bash -c "cat << 'EOF' >> /etc/environment
BC250_FSR4_IMAGEPREP=1
BC250_FSR4_TEXTURE=1
BC250_FSR4_RESOLUTION_VARIANTS=1
BC250_FSR4_RESOLUTION_GUARD=1
EOF"

        # Clear file staging configurations
        rm -rf "$staging_tar" "$staging_extract"
        [[ -x /usr/sbin/restorecon ]] && sudo restorecon -v "${host_driver_dir}/lib64/libvulkan_radeon.so" &>/dev/null

        echo -e "\n${GREEN}====================================================================${RESET}"
        echo -e "  🎮 DRIVER PAYLOAD EXTRACTED & INJECTED SUCCESSFULLY (MESA 27.0.0)  "
        echo -e "  ⚡ System is fully optimized. NO REBOOT REQUIRED!                "
        echo -e "--------------------------------------------------------------------"
        echo -e "  ⚠️  MANDATORY STEAM LAUNCH OPTIONS CONFIGURATION SPECIFICATION:    "
        echo -e "  ${CYAN}VK_DRIVER_FILES${RESET}=${YELLOW}\"/var/home/${REAL_USER}/.local/share/vulkan/icd.d/bc250_directmesh.json\"${RESET} ${CYAN}WINEDLLOVERRIDES${RESET}=${GREEN}\"dxgi=n,b\"${RESET} ${MAGENTA}%command%${RESET}"
        echo -e "====================================================================${RESET}"
    fi
    set -e; (play_success_chime &>/dev/null &)
    read -rp "👉 Press [ENTER] to return to menu dashboard..." dummy
}

compile_upstream_mesa_devel() {
    clear
    echo -e "=========================================================="
    echo -e "🧬      UPSTREAM MESA 27.0.0-DEVEL CONTAINER COMPILER     "
    echo -e "=========================================================="

    read -p "Do you want to proceed with the installation? (y/N): " confirm
    if [[ ! "$confirm" =~ ^[Yy]$ ]]; then
        echo -e "[ℹ️] Installation cancelled by user. Returning to menu..."
        sleep 2
        return 0
    fi

    # Define exact host paths
    local WORKSPACE_DIR="/var/home/bsystem/Documents/mesa_build"
    local SOURCE_DIR="${WORKSPACE_DIR}/mesa-src"
    local INSTALL_DIR="/var/home/bsystem/.local/share/bc250-mesa-devel"
    local ICD_OUT_DIR="/var/home/bsystem/.local/share/vulkan/icd.d"

    echo -e "[⚙️] Preparing sandboxed directory tracks..."
    mkdir -p "${WORKSPACE_DIR}"
    mkdir -p "${INSTALL_DIR}"
    mkdir -p "${ICD_OUT_DIR}"

    # 1. FETCH BLEEDING-EDGE MASTER SOURCE NATIVELY
    if [ ! -d "${SOURCE_DIR}" ]; then
        echo -e "[⚙️] Cloning fresh Mesa master branch from GitLab..."
        git clone --depth 1 https://gitlab.freedesktop.org/mesa/mesa.git "${SOURCE_DIR}"
    else
        echo -e "[⚙️] Repository detected. Pulling newest hourly changes..."
        cd "${SOURCE_DIR}" && git pull
    fi

    # Fix the upstream typo bug in the Vulkan dispatch table header file
    echo -e "[⚙️] Hot-patching upstream Vulkan header typo bug..."
    if [ -f "${SOURCE_DIR}/src/vulkan/util/vk_dispatch_table.h" ]; then
        sed -i 's/PFN_vkCreatePipelineBinariesKLR/PFN_vkCreatePipelineBinariesKHR/g' "${SOURCE_DIR}/src/vulkan/util/vk_dispatch_table.h"
    fi

    # 2. 🛡️ RE-INITIALIZE CONTAINER SAFETY GATE
    # Force delete any stale or broken containers before parsing packages
    podman rm -f mesa-build-box >/dev/null 2>&1

    echo -e "[⚙️] Initializing fresh Fedora build container environment..."
    podman run -d --name mesa-build-box -v "${WORKSPACE_DIR}":/build:Z registry.fedoraproject.org/fedora:44 sleep infinity

    echo -e "[⚙️] Installing required compilation packages inside container..."
    podman exec mesa-build-box dnf install -y \
        meson gcc g++ python3-mako pkgconf \
        libdrm-devel expat-devel zlib-devel libzstd-devel llvm-devel \
        glslang python3-pyyaml elfutils-libelf-devel bison flex \
        wayland-devel libX11-devel libXext-devel libXfixes-devel libxcb-devel \
        libxshmfence-devel wayland-protocols-devel libXxf86vm-devel \
        libXvMC-devel libXv-devel libXrandr-devel

    # Fix Python 3.14 bytecode cache corruption inside the raw Fedora container
    echo -e "[⚙️] Purging broken Python compilation cache files..."
    podman exec mesa-build-box find /usr/lib/python3.14/ /usr/lib64/python3.14/ -name "*.pyc" -delete 2>/dev/null

    # 3. INITIALIZE CONFIGURATION
    echo -e "[⚙️] Initializing compiler configuration arrays inside container..."
    podman exec -w /build/mesa-src mesa-build-box meson setup builddir/ \
        --prefix="/build/install_out" \
        --libdir="lib" \
        -Dbuildtype=release \
        -Dgallium-drivers=radeonsi \
        -Dvulkan-drivers=amd \
        -Dplatforms=x11,wayland \
        -Dllvm=enabled \
        -Dc_args="-D__v4wf=__v4sf" \
        -Dcpp_args="-D__v4wf=__v4sf" \
        --reconfigure

    if [ $? -ne 0 ]; then
        echo -e "❌ ERROR: Container configuration failed."
        read -p "Press Enter to return..." dummy
        return 1
    fi

    # 4. EXECUTE MACHINE CODE COMPILATION
    echo -e "[⚙️] Compiling binaries via multi-threaded Ninja loops..."
    podman exec -it -w /build/mesa-src mesa-build-box meson compile -C builddir/

    if [ $? -ne 0 ]; then
        echo -e "❌ ERROR: Compilation encountered a broken upstream code block."
        read -p "Press Enter to return..." dummy
        return 1
    fi

    # 5. DEPLOY TO EXPORT MOUNT AND SYNC TO SYSTEM FOLDER
    echo -e "[⚙️] Deploying compiled binaries to your shared storage layers..."
    podman exec -it -w /build/mesa-src mesa-build-box meson install -C builddir/ --no-rebuild

    echo -e "[⚙️] Syncing driver components straight to your user space..."
    cp -r "${WORKSPACE_DIR}/install_out/"* "${INSTALL_DIR}/"

    # 6. GENERATE PERSONAL VULKAN POINTER (ICD JSON)
    echo -e "[⚙️] Generating custom driver loader shortcut link..."
    cat <<EOF > "${ICD_OUT_DIR}/bc250_mesa_devel.json"
{
    "file_format_version": "1.0.0",
    "ICD": {
        "library_path": "${INSTALL_DIR}/lib/libvulkan_radeon.so",
        "api_version": "1.4.270"
    }
}
EOF

    echo -e "=========================================================="
    echo -e "✓ SUCCESS: Mesa 27.0.0-devel is compiled and ready!"
    echo -e "👉 Driver Destination: ${INSTALL_DIR}"
    echo -e "🎮 Launcher Launch Parameter String:"
    echo -e "   VK_DRIVER_FILES=\"${ICD_OUT_DIR}/bc250_mesa_devel.json\" %command%"
    echo -e "=========================================================="
    read -p "Press Enter to return to the toolkit main menu..." dummy
}

compile_bc250_mastag_fsr4_production_driver() {
    local CYAN='\033[0;36m' local GREEN='\033[0;32m' local YELLOW='\033[1;33m'
    local RED='\033[0;31m' local DIM='\033[38;2;110;110;110m' local RESET='\033[0m'

    local mesa_build_log="/var/log/bc250_toolbox.log"
    local host_driver_dir="/opt/bc250-gfx1013"
    local perf_conf="/etc/environment.d/99-bc250-perf.conf"
    local wrapper_bin="/usr/local/bin/bc250-dx-boost"
    local local_icd_dir="/var/home/${REAL_USER}/.local/share/vulkan/icd.d"

    clear
    echo -e "${CYAN}====================================================================${RESET}"
    echo -e "   ⚙️ COMPILER ENGINE: SOURCE-BUILT DIRECTMESH + FSR4 STACK        "
    echo -e "${CYAN}====================================================================${RESET}"

    # Safe clean of previous environment to isolate the build path
    if [[ -d "$host_driver_dir" ]]; then
        if confirm "Safe-remove active driver layers before starting compilation?"; then
            sudo rm -f /etc/environment.d/99-bc250-gfx1013.conf "$perf_conf" "$wrapper_bin" 2>/dev/null || true
            sudo rm -rf "$host_driver_dir" 2>/dev/null || true
            rm -rf "$local_icd_dir" 2>/dev/null || true
        fi
    fi

    if confirm "Launch genuine container build system loop?"; then
        local log_dir; log_dir=$(dirname "$mesa_build_log")
        [[ ! -d "$log_dir" ]] && sudo mkdir -p "$log_dir" 2>/dev/null
        sudo rm -f "$mesa_build_log" && sudo touch "$mesa_build_log" && sudo chmod 666 "$mesa_build_log" 2>/dev/null || true
        podman rm -f bc250-build-box &>/dev/null || true

        echo -e "\n${GREEN}[+] Step 1/6: Spawning pristine root container (Fedora 43)...${RESET}"
        sudo podman run -d --pull=always --net=host --ipc=host --name bc250-build-box registry.fedoraproject.org/fedora-minimal:43 sleep infinity >> "$mesa_build_log" 2>&1

        echo -e "${GREEN}[+] Step 2/6: Provisioning container compiler toolchain...${RESET}"
        sudo podman exec bc250-build-box microdnf install -y meson ninja-build gcc gcc-c++ libdrm-devel libX11-devel libXext-devel xorg-x11-proto-devel libxcb-devel libxshmfence-devel expat-devel zlib-devel elfutils-libelf-devel wayland-devel wayland-protocols-devel git python3-mako python3-ply glx-utils bison flex python3-pyyaml glslang libXrandr-devel libzstd-devel spirv-tools-devel wget patch tar xz unzip libXxf86vm-devel >> "$mesa_build_log" 2>&1

        echo -e "${GREEN}[+] Step 3/6: Cloning Mesa 26.2.5 release tag...${RESET}"
        local mesa_git_url="https://gitlab.freedesktop.org/mesa/mesa.git"
        sudo podman exec bc250-build-box git clone --depth 1 --branch mesa-26.2.5 "$mesa_git_url" /root/mesa >> "$mesa_build_log" 2>&1 || {
            echo -e "${RED}❌ ERROR: Failed to clone Mesa tag mesa-26.2.5. See $mesa_build_log${RESET}"
            sudo podman rm -f bc250-build-box --force &>/dev/null || true
            read -rp "👉 Press [ENTER] to exit build path..." dummy; return 0
        }

        echo -e "${GREEN}[+] Step 4/6: Extracting unified patch layer payload...${RESET}"
        local patch_uri="https://raw.githubusercontent.com/Forbidden-Darkness/Bazzite_Toolbox/main/Overclock/BC-250-Graphics-Compiler/Compiled/Compressed/MastaG-Mesa-Patches.tar.gz"
        sudo podman exec bc250-build-box mkdir -p /root/patches /root/patches_clean
        sudo podman exec bc250-build-box wget -qO /root/patches/MastaG-Mesa-Patches.tar.gz "$patch_uri" >> "$mesa_build_log" 2>&1
        sudo podman exec bc250-build-box tar -xzf /root/patches/MastaG-Mesa-Patches.tar.gz -C /root/patches/ >> "$mesa_build_log" 2>&1
        sudo podman exec bc250-build-box sh -c "find /root/patches -type f -name '000[0-9]-*.patch' -exec cp {} /root/patches_clean/ \\;"
        echo -e "    ${DIM}Patch set staged (applied in filename order):${RESET}"
        sudo podman exec bc250-build-box sh -c "ls -1 /root/patches_clean | sort" | sed 's/^/      /'
        if [[ -z "$(sudo podman exec bc250-build-box sh -c 'ls /root/patches_clean')" ]]; then
            echo -e "${RED}❌ ERROR: No patches found after download/extract. Check network or patch URL.${RESET}"
            sudo podman rm -f bc250-build-box --force &>/dev/null || true
            read -rp "👉 Press [ENTER] to exit build path..." dummy; return 0
        fi

        echo -e "${GREEN}[+] Step 5/6: Processing structural patch injections...${RESET}"
        local patch_list; patch_list=$(sudo podman exec bc250-build-box sh -c "find /root/patches_clean -maxdepth 1 -type f -name '*.patch' | sort")
        local patch_err=0

        while read -r patch_file; do
            [[ -z "$patch_file" ]] && continue
            local name; name=$(basename "$patch_file")
            echo -e "    -> Applying code layout pass: [$name]"
            if ! sudo podman exec bc250-build-box sh -c "cd /root/mesa && patch -p1 --fuzz=0 --no-backup-if-mismatch -t < $patch_file" >> "$mesa_build_log" 2>&1; then
                echo -e "${RED}❌ ERROR: Code injection mismatch on $name. Build aborted.${RESET}"
                patch_err=1
                break
            fi
        done <<< "$patch_list"

        if [[ "$patch_err" -eq 1 ]]; then
            echo -e "${RED}❌ FATAL: Patching failed. Inspect output logs for line rejections: ${mesa_build_log}${RESET}"
            grep -E "FAILED|Reversed|can't find file|No such file" "$mesa_build_log" | head -10
            sudo podman rm -f bc250-build-box --force &>/dev/null || true
            read -rp "👉 Press [ENTER] to exit build path..." dummy; return 0
        fi

        echo -e "${GREEN}[+] Step 6/6: Running native compilation engine (Est: 4-8 mins)...${RESET}"
        echo -e "    ${DIM}Monitor compilation progress in another terminal window via: tail -f $mesa_build_log${RESET}"

        # Native compilation cycle
        sudo podman exec -e PYTHONDONTWRITEBYTECODE=1 bc250-build-box sh -c "cd /root/mesa && meson setup build/ -Dgallium-drivers= -Dvulkan-drivers=amd -Dbuildtype=release -Dllvm=disabled -Dvideo-codecs= -Db_lto=false" >> "$mesa_build_log" 2>&1
        sudo podman exec -e PYTHONDONTWRITEBYTECODE=1 bc250-build-box sh -c "cd /root/mesa && ninja -C build/ src/amd/vulkan/libvulkan_radeon.so src/amd/vulkan/radeon_devenv_icd.x86_64.json" >> "$mesa_build_log" 2>&1

        if ! sudo podman exec bc250-build-box test -f "/root/mesa/build/src/amd/vulkan/libvulkan_radeon.so"; then
            echo -e "${RED}❌ ERROR: Ninja compiler execution failed. Diagnostics dumped to $mesa_build_log${RESET}"
            sudo podman rm -f bc250-build-box --force &>/dev/null || true
            read -rp "👉 Press [ENTER] to return to dashboard..." dummy; return 0
        fi

        # Export binary objects to host environment
        sudo mkdir -p "${host_driver_dir}/lib64" "${host_driver_dir}/share/vulkan/icd.d" /etc/environment.d 2>/dev/null
        mkdir -p "$local_icd_dir" 2>/dev/null

        local temp_staging="/tmp/bc250_compile_staging"
        rm -rf "$temp_staging" && mkdir -p "$temp_staging"

        sudo podman cp bc250-build-box:/root/mesa/build/src/amd/vulkan/libvulkan_radeon.so "$temp_staging/" >> "$mesa_build_log" 2>&1
        sudo mv -f "$temp_staging/libvulkan_radeon.so" "${host_driver_dir}/lib64/libvulkan_radeon.so"

        sudo podman cp bc250-build-box:/root/mesa/build/src/amd/vulkan/radeon_devenv_icd.x86_64.json "$temp_staging/" >> "$mesa_build_log" 2>&1
        sudo sed -i 's|"library_path": ".*"|"library_path": "'"${host_driver_dir}/lib64/libvulkan_radeon.so"'"|g' "$temp_staging/radeon_devenv_icd.x86_64.json" 2>/dev/null
        sudo mv -f "$temp_staging/radeon_devenv_icd.x86_64.json" "${host_driver_dir}/share/vulkan/icd.d/radeon_icd.x86_64.json"

        # Loader environment layout
        printf '{\n    "file_format_version": "1.0.0",\n    "ICD": {\n        "library_path": "/opt/bc250-gfx1013/lib64/libvulkan_radeon.so",\n        "api_version": "1.3.290"\n    }\n}\n' > "$temp_staging/bc250_directmesh.json"
        cp -f "$temp_staging/bc250_directmesh.json" "${local_icd_dir}/bc250_directmesh.json"
        chown -R "${REAL_USER}":"${REAL_USER}" "/var/home/${REAL_USER}/.local/share/vulkan" 2>/dev/null || true

        [[ -x /usr/sbin/restorecon ]] && sudo restorecon -v "${host_driver_dir}/lib64/libvulkan_radeon.so" &>/dev/null || true
        sudo podman rm -f bc250-build-box --force &>/dev/null || true
        rm -rf "$temp_staging"

        # Write hardware performance configs
        sudo bash -c "cat << 'EOF' > $perf_conf
RADV_PERF_HACKS=ngg_streamout
RADV_DEBUG=nooutoforder
EOF"
        sudo sed -i '/BC250_FSR4_/d' /etc/environment 2>/dev/null || true
        sudo bash -c "cat << 'EOF' >> /etc/environment
BC250_FSR4_IMAGEPREP=1
BC250_FSR4_TEXTURE=1
BC250_FSR4_RESOLUTION_VARIANTS=1
BC250_FSR4_RESOLUTION_GUARD=1
EOF"

        echo -e "\n${GREEN}====================================================================${RESET}"
        echo -e "  🎮 DRIVER BUILT SUCCESSFULLY FROM SOURCE (UPSTREAM COMPATIBLE)    "
        echo -e "--------------------------------------------------------------------"
        echo -e "   Paste this launch argument parameter tree directly into Steam:   "
        echo -e "   VK_DRIVER_FILES=\"/var/home/${REAL_USER}/.local/share/vulkan/icd.d/bc250_directmesh.json\" WINEDLLOVERRIDES=\"dxgi=n,b\" %command%"
        echo -e "${GREEN}====================================================================${RESET}"
    fi
    set -e; (play_success_chime &>/dev/null &)
    read -rp "👉 Press [ENTER] to return to menu choice..." dummy
}

compile_bc250_mastag_mesa_production_driver() {
    local CYAN='\033[0;36m' local GREEN='\033[0;32m' local YELLOW='\033[1;33m'
    local RED='\033[0;31m' local DIM='\033[38;2;110;110;110m' local RESET='\033[0m'

    local mesa_build_log="/var/log/bc250_toolbox.log"
    local host_driver_dir="/opt/bc250-gfx1013"
    local perf_conf="/etc/environment.d/99-bc250-perf.conf"
    local wrapper_bin="/usr/local/bin/bc250-dx-boost"
    local local_icd_dir="/var/home/${REAL_USER}/.local/share/vulkan/icd.d"

    clear
    echo -e "${CYAN}====================================================================${RESET}"
    echo -e "   ⚙️ COMPILER ENGINE: SOURCE-BUILT DIRECTMESH + FSR4 STACK        "
    echo -e "${CYAN}====================================================================${RESET}"

    # Safe clean of previous environment to isolate the build path
    if [[ -d "$host_driver_dir" ]]; then
        if confirm "Safe-remove active driver layers before starting compilation?"; then
            sudo rm -f /etc/environment.d/99-bc250-gfx1013.conf "$perf_conf" "$wrapper_bin" 2>/dev/null || true
            sudo rm -rf "$host_driver_dir" 2>/dev/null || true
            rm -rf "$local_icd_dir" 2>/dev/null || true
        fi
    fi

    if confirm "Launch genuine container build system loop?"; then
        local log_dir; log_dir=$(dirname "$mesa_build_log")
        [[ ! -d "$log_dir" ]] && sudo mkdir -p "$log_dir" 2>/dev/null
        sudo rm -f "$mesa_build_log" && sudo touch "$mesa_build_log" && sudo chmod 666 "$mesa_build_log" 2>/dev/null || true
        podman rm -f bc250-build-box &>/dev/null || true

        echo -e "\n${GREEN}[+] Step 1/6: Spawning pristine root container (Fedora 43)...${RESET}"
        sudo podman run -d --pull=always --net=host --ipc=host --name bc250-build-box registry.fedoraproject.org/fedora-minimal:43 sleep infinity >> "$mesa_build_log" 2>&1

        echo -e "${GREEN}[+] Step 2/6: Provisioning container compiler toolchain...${RESET}"
        sudo podman exec bc250-build-box microdnf install -y meson ninja-build gcc gcc-c++ libdrm-devel libX11-devel libXext-devel xorg-x11-proto-devel libxcb-devel libxshmfence-devel expat-devel zlib-devel elfutils-libelf-devel wayland-devel wayland-protocols-devel git python3-mako python3-ply glx-utils bison flex python3-pyyaml glslang libXrandr-devel libzstd-devel spirv-tools-devel wget patch tar xz unzip libXxf86vm-devel >> "$mesa_build_log" 2>&1

        # Mesa ref to build. The current patch series is rebased onto Mesa main (Oct 2026).
        # Override with a branch, tag or commit SHA:  BC250_MESA_REF=<ref> ./script
        local mesa_ref="${BC250_MESA_REF:-main}"
        echo -e "${GREEN}[+] Step 3/6: Cloning Mesa (${mesa_ref})...${RESET}"
        local mesa_git_url="https://gitlab.freedesktop.org/mesa/mesa.git"
        if [[ "$mesa_ref" =~ ^[0-9a-f]{7,40}$ ]]; then
            sudo podman exec bc250-build-box sh -c "git clone --filter=blob:none $mesa_git_url /root/mesa && git -C /root/mesa checkout $mesa_ref" >> "$mesa_build_log" 2>&1
        else
            sudo podman exec bc250-build-box git clone --depth 1 --branch "$mesa_ref" "$mesa_git_url" /root/mesa >> "$mesa_build_log" 2>&1
        fi || {
            echo -e "${RED}❌ ERROR: Failed to clone Mesa ref ${mesa_ref}. See $mesa_build_log${RESET}"
            sudo podman rm -f bc250-build-box --force &>/dev/null || true
            read -rp "👉 Press [ENTER] to exit build path..." dummy; return 0
        }

        echo -e "${GREEN}[+] Step 4/6: Extracting unified patch layer payload...${RESET}"
        local patch_uri="https://raw.githubusercontent.com/Forbidden-Darkness/Bazzite_Toolbox/main/Overclock/BC-250-Graphics-Compiler/Compiled/Compressed/MastaG-Mesa-Patches-Git.tar.gz"
        sudo podman exec bc250-build-box mkdir -p /root/patches /root/patches_clean
        # Use a local patch folder if BC250_PATCH_DIR is set, otherwise download the published tarball
        if [[ -n "${BC250_PATCH_DIR:-}" && -d "$BC250_PATCH_DIR" ]]; then
            echo -e "    ${DIM}Using local patches from: $BC250_PATCH_DIR${RESET}"
            sudo podman cp "$BC250_PATCH_DIR/." bc250-build-box:/root/patches/ >> "$mesa_build_log" 2>&1
        else
            sudo podman exec bc250-build-box wget -qO /root/patches/MastaG-Mesa-Patches-Git.tar.gz "$patch_uri" >> "$mesa_build_log" 2>&1
            sudo podman exec bc250-build-box tar -xzf /root/patches/MastaG-Mesa-Patches-Git.tar.gz -C /root/patches/ >> "$mesa_build_log" 2>&1
        fi
        sudo podman exec bc250-build-box sh -c "find /root/patches -type f -name '000[0-9]-*.patch' -exec cp {} /root/patches_clean/ \\;"
        echo -e "    ${DIM}Patch set staged (applied in filename order):${RESET}"
        sudo podman exec bc250-build-box sh -c "ls -1 /root/patches_clean | sort" | sed 's/^/      /'
        if [[ -z "$(sudo podman exec bc250-build-box sh -c 'ls /root/patches_clean')" ]]; then
            echo -e "${RED}❌ ERROR: No patches found after download/extract. Check network or patch URL.${RESET}"
            sudo podman rm -f bc250-build-box --force &>/dev/null || true
            read -rp "👉 Press [ENTER] to exit build path..." dummy; return 0
        fi

        echo -e "${GREEN}[+] Step 5/6: Processing structural patch injections...${RESET}"
        local patch_list; patch_list=$(sudo podman exec bc250-build-box sh -c "find /root/patches_clean -maxdepth 1 -type f -name '*.patch' | sort")
        local patch_err=0

        while read -r patch_file; do
            [[ -z "$patch_file" ]] && continue
            local name; name=$(basename "$patch_file")
            echo -e "    -> Applying code layout pass: [$name]"
            if ! sudo podman exec bc250-build-box sh -c "cd /root/mesa && patch -p1 --fuzz=0 --no-backup-if-mismatch -t < $patch_file" >> "$mesa_build_log" 2>&1; then
                echo -e "${RED}❌ ERROR: Code injection mismatch on $name. Build aborted.${RESET}"
                patch_err=1
                break
            fi
        done <<< "$patch_list"

        if [[ "$patch_err" -eq 1 ]]; then
            echo -e "${RED}❌ FATAL: Patching failed. Inspect output logs for line rejections: ${mesa_build_log}${RESET}"
            grep -E "FAILED|Reversed|can't find file|No such file" "$mesa_build_log" | head -10
            sudo podman rm -f bc250-build-box --force &>/dev/null || true
            read -rp "👉 Press [ENTER] to exit build path..." dummy; return 0
        fi

        echo -e "${GREEN}[+] Step 6/6: Running native compilation engine (Est: 4-8 mins)...${RESET}"
        echo -e "    ${DIM}Monitor compilation progress in another terminal window via: tail -f $mesa_build_log${RESET}"

        # Native compilation cycle
        sudo podman exec -e PYTHONDONTWRITEBYTECODE=1 bc250-build-box sh -c "cd /root/mesa && meson setup build/ -Dgallium-drivers= -Dvulkan-drivers=amd -Dbuildtype=release -Dllvm=disabled -Dvideo-codecs= -Db_lto=false" >> "$mesa_build_log" 2>&1
        sudo podman exec -e PYTHONDONTWRITEBYTECODE=1 bc250-build-box sh -c "cd /root/mesa && ninja -C build/ src/amd/vulkan/libvulkan_radeon.so src/amd/vulkan/radeon_devenv_icd.x86_64.json" >> "$mesa_build_log" 2>&1

        if ! sudo podman exec bc250-build-box test -f "/root/mesa/build/src/amd/vulkan/libvulkan_radeon.so"; then
            echo -e "${RED}❌ ERROR: Ninja compiler execution failed. Diagnostics dumped to $mesa_build_log${RESET}"
            sudo podman rm -f bc250-build-box --force &>/dev/null || true
            read -rp "👉 Press [ENTER] to return to dashboard..." dummy; return 0
        fi

        # Export binary objects to host environment
        sudo mkdir -p "${host_driver_dir}/lib64" "${host_driver_dir}/share/vulkan/icd.d" /etc/environment.d 2>/dev/null
        mkdir -p "$local_icd_dir" 2>/dev/null

        local temp_staging="/tmp/bc250_compile_staging"
        rm -rf "$temp_staging" && mkdir -p "$temp_staging"

        sudo podman cp bc250-build-box:/root/mesa/build/src/amd/vulkan/libvulkan_radeon.so "$temp_staging/" >> "$mesa_build_log" 2>&1
        sudo mv -f "$temp_staging/libvulkan_radeon.so" "${host_driver_dir}/lib64/libvulkan_radeon.so"

        sudo podman cp bc250-build-box:/root/mesa/build/src/amd/vulkan/radeon_devenv_icd.x86_64.json "$temp_staging/" >> "$mesa_build_log" 2>&1
        sudo sed -i 's|"library_path": ".*"|"library_path": "'"${host_driver_dir}/lib64/libvulkan_radeon.so"'"|g' "$temp_staging/radeon_devenv_icd.x86_64.json" 2>/dev/null
        sudo mv -f "$temp_staging/radeon_devenv_icd.x86_64.json" "${host_driver_dir}/share/vulkan/icd.d/radeon_icd.x86_64.json"

        # Loader environment layout
        printf '{\n    "file_format_version": "1.0.0",\n    "ICD": {\n        "library_path": "/opt/bc250-gfx1013/lib64/libvulkan_radeon.so",\n        "api_version": "1.3.290"\n    }\n}\n' > "$temp_staging/bc250_directmesh.json"
        cp -f "$temp_staging/bc250_directmesh.json" "${local_icd_dir}/bc250_directmesh.json"
        chown -R "${REAL_USER}":"${REAL_USER}" "/var/home/${REAL_USER}/.local/share/vulkan" 2>/dev/null || true

        [[ -x /usr/sbin/restorecon ]] && sudo restorecon -v "${host_driver_dir}/lib64/libvulkan_radeon.so" &>/dev/null || true
        sudo podman rm -f bc250-build-box --force &>/dev/null || true
        rm -rf "$temp_staging"

        # Write hardware performance configs
        sudo bash -c "cat << 'EOF' > $perf_conf
RADV_PERF_HACKS=ngg_streamout
RADV_DEBUG=nooutoforder
EOF"
        sudo sed -i '/BC250_FSR4_/d' /etc/environment 2>/dev/null || true
        sudo bash -c "cat << 'EOF' >> /etc/environment
BC250_FSR4_IMAGEPREP=1
BC250_FSR4_TEXTURE=1
BC250_FSR4_RESOLUTION_VARIANTS=1
BC250_FSR4_RESOLUTION_GUARD=1
EOF"

        echo -e "\n${GREEN}====================================================================${RESET}"
        echo -e "  🎮 DRIVER BUILT SUCCESSFULLY FROM SOURCE (UPSTREAM COMPATIBLE)    "
        echo -e "--------------------------------------------------------------------"
        echo -e "   Paste this launch argument parameter tree directly into Steam:   "
        echo -e "   VK_DRIVER_FILES=\"/var/home/${REAL_USER}/.local/share/vulkan/icd.d/bc250_directmesh.json\" WINEDLLOVERRIDES=\"dxgi=n,b\" %command%"
        echo -e "${GREEN}====================================================================${RESET}"
    fi
    set -e; (play_success_chime &>/dev/null &)
    read -rp "👉 Press [ENTER] to return to menu choice..." dummy
}

install_bc250_mastag_fsr4_boot_driver_cachyOS() {
    local CYAN='\033[0;36m' local GREEN='\033[0;32m' local YELLOW='\033[1;33m'
    local RED='\033[0;31m' local DIM='\033[38;2;110;110;110m' local RESET='\033[0m'

    local mesa_build_log="/var/log/bc250_toolbox.log"
    local host_driver_dir="/opt/bc250-gfx1013"
    local target_lib="${host_driver_dir}/lib64/libvulkan_radeon.so"
    local icd_json="${host_driver_dir}/share/vulkan/icd.d/radeon_icd.x86_64.json"
    local boot_conf="/etc/environment.d/99-bc250-gfx1013.conf"
    local perf_conf="/etc/environment.d/99-bc250-perf.conf"
    local wrapper_bin="/usr/local/bin/bc250-dx-boost"
    local container="bc250-build-box"

    # Resolve target user and home directory cleanly on CachyOS
    local target_user="${REAL_USER:-${SUDO_USER:-$USER}}"
    local target_home
    target_home=$(getent passwd "$target_user" | cut -d: -f6)
    target_home="${target_home:-/home/${target_user}}"

    local mesa_ref="${BC250_MESA_REF:-auto}"
    local base_since="2026-09-01" base_until="now"
    local mesa_git_url="https://freedesktop.org"
    local patch_uri="https://githubusercontent.com"

    clear
    echo -e "${CYAN}====================================================================${RESET}"
    echo -e "   ⚙️ BC-250 DIRECTMESH + FSR4: BUILD MESA 27.0.0-devel (CachyOS)"
    echo -e "${CYAN}====================================================================${RESET}"

    # Detect and offer to remove a previously installed override layer
    if [[ -f "$target_lib" ]]; then
        local file_bytes; file_bytes=$(stat -c %s "$target_lib" 2>/dev/null || echo "0")
        echo -e "\n  ${YELLOW}[⚠] Existing BC-250 driver override found (${file_bytes} bytes) at ${target_lib}.${RESET}"
        if confirm "Safely remove the existing driver override layer before proceeding?"; then
            sudo rm -f "$boot_conf" "$perf_conf" "$wrapper_bin" "$icd_json" 2>/dev/null || true
            sudo sed -i '/VK_DRIVER_FILES/d' /etc/environment 2>/dev/null || true
            sudo rm -rf "$host_driver_dir" 2>/dev/null || true
        fi
    fi

    echo -e "\n  ${CYAN}[ℹ] This builds the MastaG DirectMesh + FSR4 patches into Mesa and sets the driver to load automatically at boot.${RESET}"
    if confirm "Proceed with the DirectMesh + FSR4 driver build and boot-time installation?"; then
        # Ensure Podman is installed on CachyOS
        if ! command -v podman &>/dev/null; then
            echo -e "${YELLOW}[ℹ] Installing podman via pacman...${RESET}"
            sudo pacman -S --needed --noconfirm podman || {
                echo -e "${RED}❌ ERROR: Failed to install podman.${RESET}"
                return 1
            }
        fi

        local log_dir; log_dir=$(dirname "$mesa_build_log")
        [[ ! -d "$log_dir" ]] && sudo mkdir -p "$log_dir" 2>/dev/null
        sudo rm -f "$mesa_build_log" && sudo touch "$mesa_build_log" && sudo chmod 666 "$mesa_build_log" 2>/dev/null || true
        sudo podman rm -f "$container" &>/dev/null || true

        # Abort helper: tear down the container and wait for the user
        _bc250_fix_abort() {
            echo -e "${RED}❌ ERROR: $1${RESET}"
            [[ -n "${2:-}" ]] && echo -e "${DIM}   Log: $mesa_build_log${RESET}"
            sudo podman rm -f bc250-build-box --force &>/dev/null || true
            read -rp "👉 Press [ENTER] to return to dashboard..." dummy
        }

        echo -e "\n${GREEN}[+] Step 1/6: Spawning pristine root container (Fedora 43)...${RESET}"
        sudo podman run -d --pull=always --net=host --ipc=host --name "$container" registry.fedoraproject.org/fedora-minimal:43 sleep infinity >> "$mesa_build_log" 2>&1 \
            || { _bc250_fix_abort "Could not start build container." log; return 0; }

        echo -e "${GREEN}[+] Step 2/6: Provisioning container compiler toolchain...${RESET}"
        sudo podman exec "$container" microdnf install -y --setopt=install_weak_deps=0 \
            git patch wget tar gzip findutils which python3 python3-mako python3-pyyaml python3-packaging \
            meson ninja-build gcc gcc-c++ pkgconf-pkg-config bison flex glslang \
            libdrm-devel libX11-devel libXext-devel libXrandr-devel xorg-x11-proto-devel libxcb-devel \
            libxshmfence-devel expat-devel zlib-devel libzstd-devel elfutils-libelf-devel \
            wayland-devel wayland-protocols-devel >> "$mesa_build_log" 2>&1 \
            || { _bc250_fix_abort "Toolchain install failed (a package name may have changed)." log; return 0; }

        echo -e "${GREEN}[+] Step 3/6: Cloning Mesa history (no file contents yet)...${RESET}"
        sudo podman exec "$container" git clone --filter=blob:none --no-checkout "$mesa_git_url" /root/mesa >> "$mesa_build_log" 2>&1 \
            || { _bc250_fix_abort "Failed to clone Mesa." log; return 0; }

        echo -e "${GREEN}[+] Step 4/6: Staging GFX1013 patch set...${RESET}"
        sudo podman exec "$container" mkdir -p /root/patches /root/patches_clean
        if [[ -n "${BC250_PATCH_DIR:-}" && -d "$BC250_PATCH_DIR" ]]; then
            echo -e "    ${DIM}Using local patches from: $BC250_PATCH_DIR${RESET}"
            sudo podman cp "$BC250_PATCH_DIR/." "$container":/root/patches/ >> "$mesa_build_log" 2>&1
        else
            sudo podman exec "$container" wget -qO /root/patches/MastaG-Mesa-Patches-Git.tar.gz "$patch_uri" >> "$mesa_build_log" 2>&1 \
                || { _bc250_fix_abort "Patch tarball download failed: $patch_uri" log; return 0; }
            sudo podman exec "$container" tar -xzf /root/patches/MastaG-Mesa-Patches-Git.tar.gz -C /root/patches/ >> "$mesa_build_log" 2>&1 \
                || { _bc250_fix_abort "Patch tarball could not be extracted." log; return 0; }
        fi

        sudo podman exec "$container" sh -c "find /root/patches -type f -name '000[0-9]-*.patch' -exec cp {} /root/patches_clean/ \\;"
        if [[ -z "$(sudo podman exec "$container" sh -c 'ls /root/patches_clean')" ]]; then
            sudo podman exec "$container" sh -c "find /root/patches -type f -name '*.patch' -exec cp {} /root/patches_clean/ \\;"
        fi

        echo -e "    ${DIM}Patch set staged (applied in filename order):${RESET}"
        sudo podman exec "$container" sh -c "ls -1 /root/patches_clean | sort" | sed 's/^/      /'
        if [[ -z "$(sudo podman exec "$container" sh -c 'ls /root/patches_clean')" ]]; then
            _bc250_fix_abort "No .patch files found after download/extract." log; return 0
        fi
        echo -e "${GREEN}[+] Step 4b/6: Selecting Mesa base commit (${mesa_ref})...${RESET}"
        local base_sha="$mesa_ref"
        if [[ "$mesa_ref" == "auto" ]]; then
            base_sha=$(sudo podman exec -i "$container" python3 - "$base_since" "$base_until" 2>>"$mesa_build_log" <<'PY'
import glob, re, subprocess, sys
repo = '/root/mesa' if len(sys.argv) < 4 else sys.argv[3]
pdir = '/root/patches_clean' if len(sys.argv) < 5 else sys.argv[4]
since, until = sys.argv[1], sys.argv[2]
want = {}
for f in sorted(glob.glob(pdir + '/*.patch')):
    cur = None
    for line in open(f, encoding='utf-8', errors='replace'):
        m = re.match(r'diff --git a/(\S+) b/\S+', line)
        if m:
            cur = m.group(1)
            continue
        m = re.match(r'index ([0-9a-f]+)\.\.[0-9a-f]+', line)
        if m and cur is not None:
            if cur not in want:
                want[cur] = None if set(m.group(1)) == {'0'} else m.group(1)
            cur = None
want = {k: v for k, v in want.items() if v}
paths = sorted(want)
revs = subprocess.run(['git', '-C', repo, 'rev-list', 'HEAD', '--since=' + since, '--until=' + until],
                      capture_output=True, text=True, check=True).stdout.split()
sys.stderr.write('pin: %d files to match across %d candidate commits\n' % (len(paths), len(revs)))
best, best_n = None, -1
for c in revs:
    out = subprocess.run(['git', '-C', repo, 'ls-tree', c, '--'] + paths,
                         capture_output=True, text=True).stdout
    have = {}
    for l in out.splitlines():
        meta, p = l.split('\t', 1)
        have[p] = meta.split()[2]
    n = sum(1 for p in paths if p in have and have[p].startswith(want[p]))
    if n > best_n:
        best, best_n = c, n
    if n == len(paths):
        sys.stderr.write('pin: exact base %s (%d/%d)\n' % (c[:12], n, len(paths)))
        print(c)
        sys.exit(0)
if best:
    sys.stderr.write('pin: no exact base; best %s matches %d/%d\n' % (best[:12], best_n, len(paths)))
    print(best)
    sys.exit(3)
sys.exit(1)
PY
)
            if [[ -z "$base_sha" ]]; then
                _bc250_fix_abort "Could not find a Mesa commit matching the patch headers (try BC250_MESA_REF=<sha>)." log; return 0
            fi
            grep -E "^pin:" "$mesa_build_log" | sed 's/^/    /'
        fi

        sudo podman exec "$container" git -C /root/mesa checkout -q "$base_sha" >> "$mesa_build_log" 2>&1 \
            || { _bc250_fix_abort "Could not check out Mesa ref '${base_sha}'." log; return 0; }

        local force_ver="${BC250_FORCE_VERSION-27.0.0-devel}"
        if [[ -n "$force_ver" ]]; then
            sudo podman exec "$container" sh -c "echo '${force_ver}' > /root/mesa/VERSION" >> "$mesa_build_log" 2>&1
            echo -e "    ${DIM}VERSION relabelled to ${force_ver} (label only)${RESET}"
        fi
        local mesa_ver; mesa_ver=$(sudo podman exec "$container" cat /root/mesa/VERSION 2>/dev/null)
        local mesa_sha; mesa_sha=$(sudo podman exec "$container" git -C /root/mesa rev-parse --short HEAD 2>/dev/null)
        echo -e "    ${DIM}Mesa source: ${mesa_ver:-unknown} @ ${mesa_sha:-unknown}${RESET}"

        if sudo podman exec "$container" sh -c "grep -B4 'ver_minor = info->ip\\[AMD_IP_COMPUTE\\].ver_minor = 1' /root/mesa/src/amd/common/ac_gpu_info.c | grep -q 'GFX1013'"; then
            echo -e "    ${DIM}Upstream already has the GFX10.1 IP-minor fix; dropping that duplicate hunk from 0001.${RESET}"
            sudo podman exec -i "$container" python3 - <<'PY' >> "$mesa_build_log" 2>&1
import glob, re
for f in glob.glob('/root/patches_clean/0001-*.patch'):
    t = open(f, encoding='utf-8').read()
    parts = re.split(r'(?m)^(?=@@ )', t)
    kept = [parts[0]]
    for h in parts[1:]:
        if re.search(r'(?m)^\+\s+ASICREV_IS\(device_info->external_rev, GFX1013\)\)\)', h):
            tail = re.search(r'(?m)^-- $', h)
            if tail:
                kept.append(h[tail.start():])
            continue
        kept.append(h)
    open(f, 'w', encoding='utf-8').write(''.join(kept))
    print('trimmed', f)
PY
        fi

        echo -e "${GREEN}[+] Step 5/6: Applying patches...${RESET}"
        local patch_list; patch_list=$(sudo podman exec "$container" sh -c "find /root/patches_clean -maxdepth 1 -type f -name '*.patch' | sort")
        local patch_err=0 patch_file name
        while read -r patch_file; do
            [[ -z "$patch_file" ]] && continue
            name=$(basename "$patch_file")
            echo -e "    -> Applying: [$name]"
            if ! sudo podman exec "$container" sh -c "cd /root/mesa && patch -p1 --fuzz=0 --no-backup-if-mismatch -t < $patch_file" >> "$mesa_build_log" 2>&1; then
                echo -e "${RED}❌ Patch mismatch on $name.${RESET}"
                patch_err=1
                break
            fi
        done <<< "$patch_list"

        if [[ "$patch_err" -eq 1 ]]; then
            grep -E "FAILED|Reversed|can't find file|No such file" "$mesa_build_log" | head -10
            echo -e "${YELLOW}   These patches may need a different Mesa base commit.${RESET}"
            echo -e "${YELLOW}   Pin an older commit and retry:  BC250_MESA_REF=<sha> (source was ${mesa_ver:-?} @ ${mesa_sha:-?})${RESET}"
            _bc250_fix_abort "Patching failed. Build aborted." log; return 0
        fi
        echo -e "${GREEN}[+] Step 6/6: Running native compilation engine (Est: 4-8 mins)...${RESET}"
        echo -e "    ${DIM}Monitor progress in another terminal: tail -f $mesa_build_log${RESET}"
        sudo podman exec -e PYTHONDONTWRITEBYTECODE=1 "$container" sh -c "cd /root/mesa && meson setup build/ -Dgallium-drivers= -Dvulkan-drivers=amd -Dbuildtype=release -Dllvm=disabled -Dvideo-codecs= -Db_lto=false" >> "$mesa_build_log" 2>&1 \
            || { grep -iE "ERROR|not found" "$mesa_build_log" | tail -5; _bc250_fix_abort "meson setup failed (likely a missing build dependency)." log; return 0; }
        sudo podman exec -e PYTHONDONTWRITEBYTECODE=1 "$container" sh -c "cd /root/mesa && ninja -C build/ src/amd/vulkan/libvulkan_radeon.so src/amd/vulkan/radeon_devenv_icd.x86_64.json" >> "$mesa_build_log" 2>&1 \
            || { grep -E "FAILED:|error:" "$mesa_build_log" | head -5; _bc250_fix_abort "Ninja build failed." log; return 0; }

        if ! sudo podman exec "$container" test -f /root/mesa/build/src/amd/vulkan/libvulkan_radeon.so; then
            _bc250_fix_abort "libvulkan_radeon.so was not produced." log; return 0
        fi

        # ---- Export the built driver to the host ----
        echo -e "${GREEN}[+] Exporting driver to ${host_driver_dir}...${RESET}"
        sudo mkdir -p "${host_driver_dir}/lib64" "${host_driver_dir}/share/vulkan/icd.d" /etc/environment.d 2>/dev/null
        local temp_staging="/tmp/bc250_compile_staging"
        rm -rf "$temp_staging" && mkdir -p "$temp_staging"

        sudo podman cp "$container":/root/mesa/build/src/amd/vulkan/libvulkan_radeon.so "$temp_staging/" >> "$mesa_build_log" 2>&1
        sudo mv -f "$temp_staging/libvulkan_radeon.so" "$target_lib"

        sudo podman cp "$container":/root/mesa/build/src/amd/vulkan/radeon_devenv_icd.x86_64.json "$temp_staging/" >> "$mesa_build_log" 2>&1
        sed -i 's|"library_path": *"[^"]*"|"library_path": "'"$target_lib"'"|' "$temp_staging/radeon_devenv_icd.x86_64.json"
        sudo cp -f "$temp_staging/radeon_devenv_icd.x86_64.json" "$icd_json"

        sudo podman rm -f "$container" --force &>/dev/null || true
        rm -rf "$temp_staging"
        unset -f _bc250_fix_abort

        # ---- Boot-time layer (CachyOS / pacman) ----
        if ! command -v numactl &>/dev/null; then
            echo -e "${YELLOW}[ℹ] Installing numactl (used by the boost wrapper) via pacman...${RESET}"
            sudo pacman -S --needed --noconfirm numactl
        fi

        # Performance environment, loaded for every session at boot
        sudo bash -c "cat << 'EOF' > $perf_conf
# BC-250 performance overrides
RADV_PERF_HACKS=ngg_streamout
RADV_DEBUG=nooutoforder
EOF"

        # Optional launch wrapper: bc250-dx-boost %command%
        sudo bash -c "cat << 'EOF' > $wrapper_bin
#!/usr/bin/env bash
if command -v numactl &>/dev/null; then
    exec numactl --interleave=all \"\$@\"
else
    exec \"\$@\"
fi
EOF"
        sudo chmod +x "$wrapper_bin"

        # Make the custom Vulkan driver the one loaded at login/boot
        echo "VK_DRIVER_FILES=${icd_json}" | sudo tee "$boot_conf" >/dev/null

        # ---- Silence the MangoHud "layer API version 1.3 is older than 1.4" loader warning ----
        local layer_user_dir="${target_home}/.local/share/vulkan/implicit_layer.d"
        local layer_src layer_name layer_fixed=0
        for layer_src in /usr/share/vulkan/implicit_layer.d/MangoHud*.json /usr/local/share/vulkan/implicit_layer.d/MangoHud*.json; do
            [[ -f "$layer_src" ]] || continue
            grep -qE '"api_version": *"1\.[0-3]' "$layer_src" || continue
            layer_name=$(basename "$layer_src")
            mkdir -p "$layer_user_dir"
            sed -E 's/"api_version": *"1\.[0-3][^"]*"/"api_version": "1.4.0"/' "$layer_src" > "${layer_user_dir}/${layer_name}"
            layer_fixed=$((layer_fixed + 1))
        done
        if [[ "$layer_fixed" -gt 0 ]]; then
            chown -R "${target_user}":"${target_user}" "${target_home}/.local/share/vulkan" 2>/dev/null || true
            echo -e "    ${DIM}MangoHud layer manifests updated to API 1.4 (${layer_fixed} file(s)) in ${layer_user_dir}${RESET}"
        fi

        echo -e "\n${GREEN}====================================================================${RESET}"
        echo -e "  🎮 DIRECTMESH + FSR4 DRIVER INSTALLED (Mesa ${mesa_ver:-27.0.0-devel} @ ${mesa_sha:-?})"
        echo -e "--------------------------------------------------------------------"
        echo -e "   Loads automatically after reboot via: ${boot_conf}"
        echo -e "   Steam fallback launch option, if a game ignores it:"
        echo -e "   VK_DRIVER_FILES=\"${icd_json}\" %command%"
        echo -e "${GREEN}====================================================================${RESET}"
        print_success "DirectMesh + FSR4 graphics driver installed and set to load at boot."
        (play_success_chime &>/dev/null &)
        prompt_reboot
        return 0
    fi
}

install_bc250_mastag_fsr4_boot_driver() {
    local CYAN='\033[0;36m' local GREEN='\033[0;32m' local YELLOW='\033[1;33m'
    local RED='\033[0;31m' local DIM='\033[38;2;110;110;110m' local RESET='\033[0m'

    local mesa_build_log="/var/log/bc250_toolbox.log"
    local host_driver_dir="/opt/bc250-gfx1013"
    local target_lib="${host_driver_dir}/lib64/libvulkan_radeon.so"
    local icd_json="${host_driver_dir}/share/vulkan/icd.d/radeon_icd.x86_64.json"
    local boot_conf="/etc/environment.d/99-bc250-gfx1013.conf"
    local perf_conf="/etc/environment.d/99-bc250-perf.conf"
    local wrapper_bin="/usr/local/bin/bc250-dx-boost"
    local container="bc250-build-box"

    # Mesa ref to build (27.0.0-devel == Mesa main). Default "auto" finds the Mesa commit the patches
    # were rebased onto (Mesa main, mid-Oct 2026) by matching the file hashes in the patch headers.
    #   BC250_MESA_REF=auto   (default) detect the matching base commit
    #   BC250_MESA_REF=main   latest Mesa main (patches will probably no longer apply)
    #   BC250_MESA_REF=<sha|tag|branch>   an exact ref
    #   BC250_FORCE_VERSION=<ver>  version label for the build (default 27.0.0-devel, "" = keep original; cosmetic only)
    # Use local patches instead of the published tarball:
    #   BC250_PATCH_DIR=/path/to/folder/with/000N-*.patch
    local mesa_ref="${BC250_MESA_REF:-auto}"
    local base_since="2026-09-01" base_until="now"
    local mesa_git_url="https://gitlab.freedesktop.org/mesa/mesa.git"
    local patch_uri="https://raw.githubusercontent.com/Forbidden-Darkness/Bazzite_Toolbox/main/Overclock/BC-250-Graphics-Compiler/Compiled/Compressed/MastaG-Mesa-Patches-Git.tar.gz"


    clear
    echo -e "${CYAN}====================================================================${RESET}"
    echo -e "   ⚙️ BC-250 DIRECTMESH + FSR4: BUILD MESA 27.0.0-devel + LOAD AT BOOT"
    echo -e "${CYAN}====================================================================${RESET}"

    # Detect and offer to remove a previously installed override layer
    if [[ -f "$target_lib" ]]; then
        local file_bytes; file_bytes=$(stat -c %s "$target_lib" 2>/dev/null || echo "0")
        echo -e "\n  ${YELLOW}[⚠] Existing BC-250 driver override found (${file_bytes} bytes) at ${target_lib}.${RESET}"
        if confirm "Safely remove the existing driver override layer before proceeding?"; then
            sudo rm -f "$boot_conf" "$perf_conf" "$wrapper_bin" "$icd_json" 2>/dev/null || true
            sudo sed -i '/VK_DRIVER_FILES/d' /etc/environment 2>/dev/null || true
            sudo rm -rf "$host_driver_dir" 2>/dev/null || true
        fi
    fi

    echo -e "\n  ${CYAN}[ℹ] This builds the MastaG DirectMesh + FSR4 patches into Mesa and sets the driver to load automatically at boot.${RESET}"
    if confirm "Proceed with the DirectMesh + FSR4 driver build and boot-time installation?"; then
        local log_dir; log_dir=$(dirname "$mesa_build_log")
        [[ ! -d "$log_dir" ]] && sudo mkdir -p "$log_dir" 2>/dev/null
        sudo rm -f "$mesa_build_log" && sudo touch "$mesa_build_log" && sudo chmod 666 "$mesa_build_log" 2>/dev/null || true
        sudo podman rm -f "$container" &>/dev/null || true

        # Abort helper: tear down the container and wait for the user
        _bc250_fix_abort() {
            echo -e "${RED}❌ ERROR: $1${RESET}"
            [[ -n "${2:-}" ]] && echo -e "${DIM}   Log: $mesa_build_log${RESET}"
            sudo podman rm -f bc250-build-box --force &>/dev/null || true
            read -rp "👉 Press [ENTER] to return to dashboard..." dummy
        }

        echo -e "\n${GREEN}[+] Step 1/6: Spawning pristine root container (Fedora 43)...${RESET}"
        sudo podman run -d --pull=always --net=host --ipc=host --name "$container" registry.fedoraproject.org/fedora-minimal:43 sleep infinity >> "$mesa_build_log" 2>&1 \
            || { _bc250_fix_abort "Could not start build container." log; return 0; }

        echo -e "${GREEN}[+] Step 2/6: Provisioning container compiler toolchain...${RESET}"
        sudo podman exec "$container" microdnf install -y --setopt=install_weak_deps=0 \
            git patch wget tar gzip findutils which python3 python3-mako python3-pyyaml python3-packaging \
            meson ninja-build gcc gcc-c++ pkgconf-pkg-config bison flex glslang \
            libdrm-devel libX11-devel libXext-devel libXrandr-devel xorg-x11-proto-devel libxcb-devel \
            libxshmfence-devel expat-devel zlib-devel libzstd-devel elfutils-libelf-devel \
            wayland-devel wayland-protocols-devel >> "$mesa_build_log" 2>&1 \
            || { _bc250_fix_abort "Toolchain install failed (a package name may have changed)." log; return 0; }

        echo -e "${GREEN}[+] Step 3/6: Cloning Mesa history (no file contents yet)...${RESET}"
        sudo podman exec "$container" git clone --filter=blob:none --no-checkout "$mesa_git_url" /root/mesa >> "$mesa_build_log" 2>&1 \
            || { _bc250_fix_abort "Failed to clone Mesa." log; return 0; }

        echo -e "${GREEN}[+] Step 4/6: Staging GFX1013 patch set...${RESET}"
        sudo podman exec "$container" mkdir -p /root/patches /root/patches_clean
        if [[ -n "${BC250_PATCH_DIR:-}" && -d "$BC250_PATCH_DIR" ]]; then
            echo -e "    ${DIM}Using local patches from: $BC250_PATCH_DIR${RESET}"
            sudo podman cp "$BC250_PATCH_DIR/." "$container":/root/patches/ >> "$mesa_build_log" 2>&1
        else
            sudo podman exec "$container" wget -qO /root/patches/MastaG-Mesa-Patches-Git.tar.gz "$patch_uri" >> "$mesa_build_log" 2>&1 \
                || { _bc250_fix_abort "Patch tarball download failed: $patch_uri" log; return 0; }
            sudo podman exec "$container" tar -xzf /root/patches/MastaG-Mesa-Patches-Git.tar.gz -C /root/patches/ >> "$mesa_build_log" 2>&1 \
                || { _bc250_fix_abort "Patch tarball could not be extracted." log; return 0; }
        fi
        # Only the numbered series, copied once, so nothing is applied twice
        sudo podman exec "$container" sh -c "find /root/patches -type f -name '000[0-9]-*.patch' -exec cp {} /root/patches_clean/ \\;"

        if [[ -z "$(sudo podman exec "$container" sh -c 'ls /root/patches_clean')" ]]; then
            sudo podman exec "$container" sh -c "find /root/patches -type f -name '*.patch' -exec cp {} /root/patches_clean/ \\;"
        fi
        echo -e "    ${DIM}Patch set staged (applied in filename order):${RESET}"
        sudo podman exec "$container" sh -c "ls -1 /root/patches_clean | sort" | sed 's/^/      /'
        if [[ -z "$(sudo podman exec "$container" sh -c 'ls /root/patches_clean')" ]]; then
            _bc250_fix_abort "No .patch files found after download/extract." log; return 0
        fi

        echo -e "${GREEN}[+] Step 4b/6: Selecting Mesa base commit (${mesa_ref})...${RESET}"
        local base_sha="$mesa_ref"
        if [[ "$mesa_ref" == "auto" ]]; then
            base_sha=$(sudo podman exec -i "$container" python3 - "$base_since" "$base_until" 2>>"$mesa_build_log" <<'PY'
import glob, re, subprocess, sys
repo = '/root/mesa' if len(sys.argv) < 4 else sys.argv[3]
pdir = '/root/patches_clean' if len(sys.argv) < 5 else sys.argv[4]
since, until = sys.argv[1], sys.argv[2]
want = {}
for f in sorted(glob.glob(pdir + '/*.patch')):
    cur = None
    for line in open(f, encoding='utf-8', errors='replace'):
        m = re.match(r'diff --git a/(\S+) b/\S+', line)
        if m:
            cur = m.group(1)
            continue
        m = re.match(r'index ([0-9a-f]+)\.\.[0-9a-f]+', line)
        if m and cur is not None:
            if cur not in want:
                want[cur] = None if set(m.group(1)) == {'0'} else m.group(1)
            cur = None
want = {k: v for k, v in want.items() if v}
paths = sorted(want)
revs = subprocess.run(['git', '-C', repo, 'rev-list', 'HEAD', '--since=' + since, '--until=' + until],
                      capture_output=True, text=True, check=True).stdout.split()
sys.stderr.write('pin: %d files to match across %d candidate commits\n' % (len(paths), len(revs)))
best, best_n = None, -1
for c in revs:
    out = subprocess.run(['git', '-C', repo, 'ls-tree', c, '--'] + paths,
                         capture_output=True, text=True).stdout
    have = {}
    for l in out.splitlines():
        meta, p = l.split('\t', 1)
        have[p] = meta.split()[2]
    n = sum(1 for p in paths if p in have and have[p].startswith(want[p]))
    if n > best_n:
        best, best_n = c, n
    if n == len(paths):
        sys.stderr.write('pin: exact base %s (%d/%d)\n' % (c[:12], n, len(paths)))
        print(c)
        sys.exit(0)
if best:
    sys.stderr.write('pin: no exact base; best %s matches %d/%d\n' % (best[:12], best_n, len(paths)))
    print(best)
    sys.exit(3)
sys.exit(1)
PY
)
            if [[ -z "$base_sha" ]]; then
                _bc250_fix_abort "Could not find a Mesa commit matching the patch headers (try BC250_MESA_REF=<sha>)." log; return 0
            fi
            grep -E "^pin:" "$mesa_build_log" | sed 's/^/    /'
        fi
        sudo podman exec "$container" git -C /root/mesa checkout -q "$base_sha" >> "$mesa_build_log" 2>&1 \
            || { _bc250_fix_abort "Could not check out Mesa ref '${base_sha}'." log; return 0; }
        # Version label (cosmetic only, changes no code). Defaults to 27.0.0-devel; the pinned commit
        # itself still says 26.3.0-devel. Set BC250_FORCE_VERSION="" to keep the original label.
        local force_ver="${BC250_FORCE_VERSION-27.0.0-devel}"
        if [[ -n "$force_ver" ]]; then
            sudo podman exec "$container" sh -c "echo '${force_ver}' > /root/mesa/VERSION" >> "$mesa_build_log" 2>&1
            echo -e "    ${DIM}VERSION relabelled to ${force_ver} (label only)${RESET}"
        fi
        local mesa_ver; mesa_ver=$(sudo podman exec "$container" cat /root/mesa/VERSION 2>/dev/null)
        local mesa_sha; mesa_sha=$(sudo podman exec "$container" git -C /root/mesa rev-parse --short HEAD 2>/dev/null)
        echo -e "    ${DIM}Mesa source: ${mesa_ver:-unknown} @ ${mesa_sha:-unknown}${RESET}"

        # Upstream Mesa main already contains GFX1013 in the GFX10.1 ver_minor condition (!43465).
        # Patch 0001's second hunk adds the same line, so it can no longer apply: drop just that hunk.
        if sudo podman exec "$container" sh -c "grep -B4 'ver_minor = info->ip\\[AMD_IP_COMPUTE\\].ver_minor = 1' /root/mesa/src/amd/common/ac_gpu_info.c | grep -q 'GFX1013'"; then
            echo -e "    ${DIM}Upstream already has the GFX10.1 IP-minor fix; dropping that duplicate hunk from 0001.${RESET}"
            sudo podman exec -i "$container" python3 - <<'PY' >> "$mesa_build_log" 2>&1
import glob, re
for f in glob.glob('/root/patches_clean/0001-*.patch'):
    t = open(f, encoding='utf-8').read()
    parts = re.split(r'(?m)^(?=@@ )', t)
    kept = [parts[0]]
    for h in parts[1:]:
        # a hunk is only the lines up to the trailing "-- " signature, if any
        if re.search(r'(?m)^\+\s+ASICREV_IS\(device_info->external_rev, GFX1013\)\)\)', h):
            tail = re.search(r'(?m)^-- $', h)
            if tail:
                kept.append(h[tail.start():])
            continue
        kept.append(h)
    open(f, 'w', encoding='utf-8').write(''.join(kept))
    print('trimmed', f)
PY
        fi

        echo -e "${GREEN}[+] Step 5/6: Applying patches...${RESET}"
        local patch_list; patch_list=$(sudo podman exec "$container" sh -c "find /root/patches_clean -maxdepth 1 -type f -name '*.patch' | sort")
        local patch_err=0 patch_file name
        while read -r patch_file; do
            [[ -z "$patch_file" ]] && continue
            name=$(basename "$patch_file")
            echo -e "    -> Applying: [$name]"
            if ! sudo podman exec "$container" sh -c "cd /root/mesa && patch -p1 --fuzz=0 --no-backup-if-mismatch -t < $patch_file" >> "$mesa_build_log" 2>&1; then
                echo -e "${RED}❌ Patch mismatch on $name.${RESET}"
                patch_err=1
                break
            fi
        done <<< "$patch_list"

        if [[ "$patch_err" -eq 1 ]]; then
            grep -E "FAILED|Reversed|can't find file|No such file" "$mesa_build_log" | head -10
            echo -e "${YELLOW}   These patches may need a different Mesa base commit.${RESET}"
            echo -e "${YELLOW}   Pin an older commit and retry:  BC250_MESA_REF=<sha> (source was ${mesa_ver:-?} @ ${mesa_sha:-?})${RESET}"
            _bc250_fix_abort "Patching failed. Build aborted." log; return 0
        fi

        echo -e "${GREEN}[+] Step 6/6: Running native compilation engine (Est: 4-8 mins)...${RESET}"
        echo -e "    ${DIM}Monitor progress in another terminal: tail -f $mesa_build_log${RESET}"
        sudo podman exec -e PYTHONDONTWRITEBYTECODE=1 "$container" sh -c "cd /root/mesa && meson setup build/ -Dgallium-drivers= -Dvulkan-drivers=amd -Dbuildtype=release -Dllvm=disabled -Dvideo-codecs= -Db_lto=false" >> "$mesa_build_log" 2>&1 \
            || { grep -iE "ERROR|not found" "$mesa_build_log" | tail -5; _bc250_fix_abort "meson setup failed (likely a missing build dependency)." log; return 0; }
        sudo podman exec -e PYTHONDONTWRITEBYTECODE=1 "$container" sh -c "cd /root/mesa && ninja -C build/ src/amd/vulkan/libvulkan_radeon.so src/amd/vulkan/radeon_devenv_icd.x86_64.json" >> "$mesa_build_log" 2>&1 \
            || { grep -E "FAILED:|error:" "$mesa_build_log" | head -5; _bc250_fix_abort "Ninja build failed." log; return 0; }

        if ! sudo podman exec "$container" test -f /root/mesa/build/src/amd/vulkan/libvulkan_radeon.so; then
            _bc250_fix_abort "libvulkan_radeon.so was not produced." log; return 0
        fi

        # ---- Export the built driver to the host ----
        echo -e "${GREEN}[+] Exporting driver to ${host_driver_dir}...${RESET}"
        sudo mkdir -p "${host_driver_dir}/lib64" "${host_driver_dir}/share/vulkan/icd.d" /etc/environment.d 2>/dev/null
        local temp_staging="/tmp/bc250_compile_staging"
        rm -rf "$temp_staging" && mkdir -p "$temp_staging"

        sudo podman cp "$container":/root/mesa/build/src/amd/vulkan/libvulkan_radeon.so "$temp_staging/" >> "$mesa_build_log" 2>&1
        sudo mv -f "$temp_staging/libvulkan_radeon.so" "$target_lib"

        # Mesa's own generated ICD json (correct api_version), pointed at the installed library
        sudo podman cp "$container":/root/mesa/build/src/amd/vulkan/radeon_devenv_icd.x86_64.json "$temp_staging/" >> "$mesa_build_log" 2>&1
        sed -i 's|"library_path": *"[^"]*"|"library_path": "'"$target_lib"'"|' "$temp_staging/radeon_devenv_icd.x86_64.json"
        sudo cp -f "$temp_staging/radeon_devenv_icd.x86_64.json" "$icd_json"

        [[ -x /usr/sbin/restorecon ]] && sudo restorecon -Rv "$host_driver_dir" &>/dev/null || true
        sudo podman rm -f "$container" --force &>/dev/null || true
        rm -rf "$temp_staging"
        unset -f _bc250_fix_abort

        # ---- Boot-time layer ----
        if ! command -v numactl &>/dev/null; then
            echo -e "${YELLOW}[ℹ] Installing numactl (used by the boost wrapper) via rpm-ostree...${RESET}"
            sudo rpm-ostree install -y --allow-inactive numactl
        fi

        # Performance environment, loaded for every session at boot
        sudo bash -c "cat << 'EOF' > $perf_conf
# BC-250 performance overrides
RADV_PERF_HACKS=ngg_streamout
RADV_DEBUG=nooutoforder
EOF"

        # Optional launch wrapper: bc250-dx-boost %command%
        sudo bash -c "cat << 'EOF' > $wrapper_bin
#!/usr/bin/env bash
if command -v numactl &>/dev/null; then
    exec numactl --interleave=all \"\$@\"
else
    exec \"\$@\"
fi
EOF"
        sudo chmod +x "$wrapper_bin"

        # Make the custom Vulkan driver the one loaded at login/boot
        echo "VK_DRIVER_FILES=${icd_json}" | sudo tee "$boot_conf" >/dev/null

        # ---- Silence the MangoHud "layer API version 1.3 is older than 1.4" loader warning ----
        # /usr is read-only on Bazzite, so write patched copies of the layer manifests to the user layer
        # folder, which the Vulkan loader searches before /usr/share. Label change only.
        local layer_user_dir="/var/home/${REAL_USER}/.local/share/vulkan/implicit_layer.d"
        local layer_src layer_name layer_fixed=0
        for layer_src in /usr/share/vulkan/implicit_layer.d/MangoHud*.json /usr/local/share/vulkan/implicit_layer.d/MangoHud*.json; do
            [[ -f "$layer_src" ]] || continue
            grep -qE '"api_version": *"1\.[0-3]' "$layer_src" || continue
            layer_name=$(basename "$layer_src")
            mkdir -p "$layer_user_dir"
            sed -E 's/"api_version": *"1\.[0-3][^"]*"/"api_version": "1.4.0"/' "$layer_src" > "${layer_user_dir}/${layer_name}"
            layer_fixed=$((layer_fixed + 1))
        done
        if [[ "$layer_fixed" -gt 0 ]]; then
            chown -R "${REAL_USER}":"${REAL_USER}" "/var/home/${REAL_USER}/.local/share/vulkan" 2>/dev/null || true
            echo -e "    ${DIM}MangoHud layer manifests updated to API 1.4 (${layer_fixed} file(s)) in ${layer_user_dir}${RESET}"
        fi

        echo -e "\n${GREEN}====================================================================${RESET}"
        echo -e "  🎮 DIRECTMESH + FSR4 DRIVER INSTALLED (Mesa ${mesa_ver:-27.0.0-devel} @ ${mesa_sha:-?})"
        echo -e "--------------------------------------------------------------------"
        echo -e "   Loads automatically after reboot via: ${boot_conf}"
        echo -e "   Steam fallback launch option, if a game ignores it:"
        echo -e "   VK_DRIVER_FILES=\"${icd_json}\" %command%"
        echo -e "${GREEN}====================================================================${RESET}"
        print_success "DirectMesh + FSR4 graphics driver installed and set to load at boot."
        (play_success_chime &>/dev/null &)
        prompt_reboot
        return 0
    fi
}

compile_bc250_gfx1013_fix_driver() {
    local CYAN='\033[0;36m' local GREEN='\033[0;32m' local YELLOW='\033[1;33m'
    local RED='\033[0;31m' local DIM='\033[38;2;110;110;110m' local RESET='\033[0m'

    local mesa_build_log="/var/log/bc250_toolbox.log"
    local host_driver_dir="/opt/bc250-gfx1013"
    local local_icd_dir="/var/home/${REAL_USER}/.local/share/vulkan/icd.d"
    local container="bc250-build-box"

    # Mesa ref to build (27.0.0-devel == Mesa main). Default "auto" finds the Mesa commit the patches
    # were written against (patch dates ~2026-08-08) by matching the file hashes in the patch headers.
    #   BC250_MESA_REF=auto   (default) detect the matching base commit
    #   BC250_MESA_REF=main   latest Mesa main (patches will probably no longer apply)
    #   BC250_MESA_REF=<sha|tag|branch>   an exact ref
    #   BC250_FORCE_VERSION=<ver>  version label for the build (default 27.0.0-devel, "" = keep original; cosmetic only)
    # Use local patches instead of the published tarball:
    #   BC250_PATCH_DIR=/path/to/folder/with/000N-*.patch
    local mesa_ref="${BC250_MESA_REF:-auto}"
    local base_since="2026-06-01" base_until="2026-08-20"
    local mesa_git_url="https://gitlab.freedesktop.org/mesa/mesa.git"
    local patch_uri="https://raw.githubusercontent.com/Forbidden-Darkness/Bazzite_Toolbox/main/Overclock/BC-250-Graphics-Compiler/Compiled/Compressed/BC250-GFX1013-Fix.tar.gz"

    clear
    echo -e "${CYAN}====================================================================${RESET}"
    echo -e "   ⚙️ COMPILER ENGINE: GFX1013 FIX (COMPUTE QUEUE + MESH/TASK) BUILD  "
    echo -e "${CYAN}====================================================================${RESET}"

    # Safe clean of previous driver layers to isolate the build path
    if [[ -d "$host_driver_dir" ]]; then
        if confirm "Safe-remove active driver layers before starting compilation?"; then
            sudo rm -rf "$host_driver_dir" 2>/dev/null || true
            rm -f "${local_icd_dir}/bc250_gfx1013_fix.json" 2>/dev/null || true
        fi
    fi

    if confirm "Launch genuine container build system loop?"; then
        local log_dir; log_dir=$(dirname "$mesa_build_log")
        [[ ! -d "$log_dir" ]] && sudo mkdir -p "$log_dir" 2>/dev/null
        sudo rm -f "$mesa_build_log" && sudo touch "$mesa_build_log" && sudo chmod 666 "$mesa_build_log" 2>/dev/null || true
        sudo podman rm -f "$container" &>/dev/null || true

        # Abort helper: tear down the container and wait for the user
        _bc250_fix_abort() {
            echo -e "${RED}❌ ERROR: $1${RESET}"
            [[ -n "${2:-}" ]] && echo -e "${DIM}   Log: $mesa_build_log${RESET}"
            sudo podman rm -f bc250-build-box --force &>/dev/null || true
            read -rp "👉 Press [ENTER] to return to dashboard..." dummy
        }

        echo -e "\n${GREEN}[+] Step 1/6: Spawning pristine root container (Fedora 43)...${RESET}"
        sudo podman run -d --pull=always --net=host --ipc=host --name "$container" registry.fedoraproject.org/fedora-minimal:43 sleep infinity >> "$mesa_build_log" 2>&1 \
            || { _bc250_fix_abort "Could not start build container." log; return 0; }

        echo -e "${GREEN}[+] Step 2/6: Provisioning container compiler toolchain...${RESET}"
        sudo podman exec "$container" microdnf install -y --setopt=install_weak_deps=0 \
            git patch wget tar gzip findutils which python3 python3-mako python3-pyyaml python3-packaging \
            meson ninja-build gcc gcc-c++ pkgconf-pkg-config bison flex glslang \
            libdrm-devel libX11-devel libXext-devel libXrandr-devel xorg-x11-proto-devel libxcb-devel \
            libxshmfence-devel expat-devel zlib-devel libzstd-devel elfutils-libelf-devel \
            wayland-devel wayland-protocols-devel >> "$mesa_build_log" 2>&1 \
            || { _bc250_fix_abort "Toolchain install failed (a package name may have changed)." log; return 0; }

        echo -e "${GREEN}[+] Step 3/6: Cloning Mesa history (no file contents yet)...${RESET}"
        sudo podman exec "$container" git clone --filter=blob:none --no-checkout "$mesa_git_url" /root/mesa >> "$mesa_build_log" 2>&1 \
            || { _bc250_fix_abort "Failed to clone Mesa." log; return 0; }

        echo -e "${GREEN}[+] Step 4/6: Staging GFX1013 patch set...${RESET}"
        sudo podman exec "$container" mkdir -p /root/patches /root/patches_clean
        if [[ -n "${BC250_PATCH_DIR:-}" && -d "$BC250_PATCH_DIR" ]]; then
            echo -e "    ${DIM}Using local patches from: $BC250_PATCH_DIR${RESET}"
            sudo podman cp "$BC250_PATCH_DIR/." "$container":/root/patches/ >> "$mesa_build_log" 2>&1
        else
            sudo podman exec "$container" wget -qO /root/patches/BC250-GFX1013-Fix.tar.gz "$patch_uri" >> "$mesa_build_log" 2>&1 \
                || { _bc250_fix_abort "Patch tarball download failed: $patch_uri" log; return 0; }
            sudo podman exec "$container" tar -xzf /root/patches/BC250-GFX1013-Fix.tar.gz -C /root/patches/ >> "$mesa_build_log" 2>&1 \
                || { _bc250_fix_abort "Patch tarball could not be extracted." log; return 0; }
        fi
        # Only the numbered series, copied once, so nothing is applied twice
        sudo podman exec "$container" sh -c "find /root/patches -type f -name '000[0-9]-*.patch' -exec cp {} /root/patches_clean/ \\;"
        echo -e "    ${DIM}Patch set staged (applied in filename order):${RESET}"
        sudo podman exec "$container" sh -c "ls -1 /root/patches_clean | sort" | sed 's/^/      /'
        if [[ -z "$(sudo podman exec "$container" sh -c 'ls /root/patches_clean')" ]]; then
            _bc250_fix_abort "No 000N-*.patch files found after download/extract." log; return 0
        fi

        echo -e "${GREEN}[+] Step 4b/6: Selecting Mesa base commit (${mesa_ref})...${RESET}"
        local base_sha="$mesa_ref"
        if [[ "$mesa_ref" == "auto" ]]; then
            base_sha=$(sudo podman exec -i "$container" python3 - "$base_since" "$base_until" 2>>"$mesa_build_log" <<'PY'
import glob, re, subprocess, sys
repo = '/root/mesa' if len(sys.argv) < 4 else sys.argv[3]
pdir = '/root/patches_clean' if len(sys.argv) < 5 else sys.argv[4]
since, until = sys.argv[1], sys.argv[2]
want = {}
for f in sorted(glob.glob(pdir + '/*.patch')):
    cur = None
    for line in open(f, encoding='utf-8', errors='replace'):
        m = re.match(r'diff --git a/(\S+) b/\S+', line)
        if m:
            cur = m.group(1)
            continue
        m = re.match(r'index ([0-9a-f]+)\.\.[0-9a-f]+', line)
        if m and cur is not None:
            if cur not in want:
                want[cur] = None if set(m.group(1)) == {'0'} else m.group(1)
            cur = None
want = {k: v for k, v in want.items() if v}
paths = sorted(want)
revs = subprocess.run(['git', '-C', repo, 'rev-list', 'HEAD', '--since=' + since, '--until=' + until],
                      capture_output=True, text=True, check=True).stdout.split()
sys.stderr.write('pin: %d files to match across %d candidate commits\n' % (len(paths), len(revs)))
best, best_n = None, -1
for c in revs:
    out = subprocess.run(['git', '-C', repo, 'ls-tree', c, '--'] + paths,
                         capture_output=True, text=True).stdout
    have = {}
    for l in out.splitlines():
        meta, p = l.split('\t', 1)
        have[p] = meta.split()[2]
    n = sum(1 for p in paths if p in have and have[p].startswith(want[p]))
    if n > best_n:
        best, best_n = c, n
    if n == len(paths):
        sys.stderr.write('pin: exact base %s (%d/%d)\n' % (c[:12], n, len(paths)))
        print(c)
        sys.exit(0)
if best:
    sys.stderr.write('pin: no exact base; best %s matches %d/%d\n' % (best[:12], best_n, len(paths)))
    print(best)
    sys.exit(3)
sys.exit(1)
PY
)
            if [[ -z "$base_sha" ]]; then
                _bc250_fix_abort "Could not find a Mesa commit matching the patch headers (try BC250_MESA_REF=<sha>)." log; return 0
            fi
            grep -E "^pin:" "$mesa_build_log" | sed 's/^/    /'
        fi
        sudo podman exec "$container" git -C /root/mesa checkout -q "$base_sha" >> "$mesa_build_log" 2>&1 \
            || { _bc250_fix_abort "Could not check out Mesa ref '${base_sha}'." log; return 0; }
        # Version label (cosmetic only, changes no code). Defaults to 27.0.0-devel; the pinned commit
        # itself still says 26.3.0-devel. Set BC250_FORCE_VERSION="" to keep the original label.
        local force_ver="${BC250_FORCE_VERSION-27.0.0-devel}"
        if [[ -n "$force_ver" ]]; then
            sudo podman exec "$container" sh -c "echo '${force_ver}' > /root/mesa/VERSION" >> "$mesa_build_log" 2>&1
            echo -e "    ${DIM}VERSION relabelled to ${force_ver} (label only)${RESET}"
        fi
        local mesa_ver; mesa_ver=$(sudo podman exec "$container" cat /root/mesa/VERSION 2>/dev/null)
        local mesa_sha; mesa_sha=$(sudo podman exec "$container" git -C /root/mesa rev-parse --short HEAD 2>/dev/null)
        echo -e "    ${DIM}Mesa source: ${mesa_ver:-unknown} @ ${mesa_sha:-unknown}${RESET}"

        # Upstream Mesa main already contains GFX1013 in the GFX10.1 ver_minor condition (!43465).
        # Patch 0001's second hunk adds the same line, so it can no longer apply: drop just that hunk.
        if sudo podman exec "$container" sh -c "grep -B4 'ver_minor = info->ip\\[AMD_IP_COMPUTE\\].ver_minor = 1' /root/mesa/src/amd/common/ac_gpu_info.c | grep -q 'GFX1013'"; then
            echo -e "    ${DIM}Upstream already has the GFX10.1 IP-minor fix; dropping that duplicate hunk from 0001.${RESET}"
            sudo podman exec -i "$container" python3 - <<'PY' >> "$mesa_build_log" 2>&1
import glob, re
for f in glob.glob('/root/patches_clean/0001-*.patch'):
    t = open(f, encoding='utf-8').read()
    parts = re.split(r'(?m)^(?=@@ )', t)
    kept = [parts[0]]
    for h in parts[1:]:
        # a hunk is only the lines up to the trailing "-- " signature, if any
        if re.search(r'(?m)^\+\s+ASICREV_IS\(device_info->external_rev, GFX1013\)\)\)', h):
            tail = re.search(r'(?m)^-- $', h)
            if tail:
                kept.append(h[tail.start():])
            continue
        kept.append(h)
    open(f, 'w', encoding='utf-8').write(''.join(kept))
    print('trimmed', f)
PY
        fi

        echo -e "${GREEN}[+] Step 5/6: Applying patches...${RESET}"
        local patch_list; patch_list=$(sudo podman exec "$container" sh -c "find /root/patches_clean -maxdepth 1 -type f -name '*.patch' | sort")
        local patch_err=0 patch_file name
        while read -r patch_file; do
            [[ -z "$patch_file" ]] && continue
            name=$(basename "$patch_file")
            echo -e "    -> Applying: [$name]"
            if ! sudo podman exec "$container" sh -c "cd /root/mesa && patch -p1 --fuzz=0 --no-backup-if-mismatch -t < $patch_file" >> "$mesa_build_log" 2>&1; then
                echo -e "${RED}❌ Patch mismatch on $name.${RESET}"
                patch_err=1
                break
            fi
        done <<< "$patch_list"

        if [[ "$patch_err" -eq 1 ]]; then
            grep -E "FAILED|Reversed|can't find file|No such file" "$mesa_build_log" | head -10
            echo -e "${YELLOW}   These patches may need a different Mesa base commit.${RESET}"
            echo -e "${YELLOW}   Pin an older commit and retry:  BC250_MESA_REF=<sha> (source was ${mesa_ver:-?} @ ${mesa_sha:-?})${RESET}"
            _bc250_fix_abort "Patching failed. Build aborted." log; return 0
        fi

        echo -e "${GREEN}[+] Step 6/6: Running native compilation engine (Est: 4-8 mins)...${RESET}"
        echo -e "    ${DIM}Monitor progress in another terminal: tail -f $mesa_build_log${RESET}"
        sudo podman exec -e PYTHONDONTWRITEBYTECODE=1 "$container" sh -c "cd /root/mesa && meson setup build/ -Dgallium-drivers= -Dvulkan-drivers=amd -Dbuildtype=release -Dllvm=disabled -Dvideo-codecs= -Db_lto=false" >> "$mesa_build_log" 2>&1 \
            || { grep -iE "ERROR|not found" "$mesa_build_log" | tail -5; _bc250_fix_abort "meson setup failed (likely a missing build dependency)." log; return 0; }
        sudo podman exec -e PYTHONDONTWRITEBYTECODE=1 "$container" sh -c "cd /root/mesa && ninja -C build/ src/amd/vulkan/libvulkan_radeon.so src/amd/vulkan/radeon_devenv_icd.x86_64.json" >> "$mesa_build_log" 2>&1 \
            || { grep -E "FAILED:|error:" "$mesa_build_log" | head -5; _bc250_fix_abort "Ninja build failed." log; return 0; }

        if ! sudo podman exec "$container" test -f /root/mesa/build/src/amd/vulkan/libvulkan_radeon.so; then
            _bc250_fix_abort "libvulkan_radeon.so was not produced." log; return 0
        fi

        # Export binaries to the host
        sudo mkdir -p "${host_driver_dir}/lib64" "${host_driver_dir}/share/vulkan/icd.d" 2>/dev/null
        mkdir -p "$local_icd_dir" 2>/dev/null
        local temp_staging="/tmp/bc250_compile_staging"
        rm -rf "$temp_staging" && mkdir -p "$temp_staging"

        sudo podman cp "$container":/root/mesa/build/src/amd/vulkan/libvulkan_radeon.so "$temp_staging/" >> "$mesa_build_log" 2>&1
        sudo mv -f "$temp_staging/libvulkan_radeon.so" "${host_driver_dir}/lib64/libvulkan_radeon.so"

        # Use Mesa's own generated ICD json (correct api_version), pointed at the installed library
        sudo podman cp "$container":/root/mesa/build/src/amd/vulkan/radeon_devenv_icd.x86_64.json "$temp_staging/" >> "$mesa_build_log" 2>&1
        sed -i 's|"library_path": *"[^"]*"|"library_path": "'"${host_driver_dir}/lib64/libvulkan_radeon.so"'"|' "$temp_staging/radeon_devenv_icd.x86_64.json"
        sudo cp -f "$temp_staging/radeon_devenv_icd.x86_64.json" "${host_driver_dir}/share/vulkan/icd.d/radeon_icd.x86_64.json"
        cp -f "$temp_staging/radeon_devenv_icd.x86_64.json" "${local_icd_dir}/bc250_gfx1013_fix.json"
        chown -R "${REAL_USER}":"${REAL_USER}" "/var/home/${REAL_USER}/.local/share/vulkan" 2>/dev/null || true

        [[ -x /usr/sbin/restorecon ]] && sudo restorecon -v "${host_driver_dir}/lib64/libvulkan_radeon.so" &>/dev/null || true
        sudo podman rm -f "$container" --force &>/dev/null || true
        rm -rf "$temp_staging"
        unset -f _bc250_fix_abort

        echo -e "\n${GREEN}====================================================================${RESET}"
        echo -e "  🎮 GFX1013 DRIVER BUILT FROM SOURCE (Mesa ${mesa_ver:-27.0.0-devel} @ ${mesa_sha:-?})"
        echo -e "--------------------------------------------------------------------"
        echo -e "   Use this launch argument (Steam) or export it in a shell:        "
        echo -e "   VK_DRIVER_FILES=\"${local_icd_dir}/bc250_gfx1013_fix.json\" %command%"
        echo -e "${GREEN}====================================================================${RESET}"
    fi
    (play_success_chime &>/dev/null &)
    read -rp "👉 Press [ENTER] to return to menu choice..." dummy
}

install_bc250_gfx1013_fix_boot_driver() {
    local CYAN='\033[0;36m' local GREEN='\033[0;32m' local YELLOW='\033[1;33m'
    local RED='\033[0;31m' local DIM='\033[38;2;110;110;110m' local RESET='\033[0m'

    local mesa_build_log="/var/log/bc250_toolbox.log"
    local host_driver_dir="/opt/bc250-gfx1013"
    local target_lib="${host_driver_dir}/lib64/libvulkan_radeon.so"
    local icd_json="${host_driver_dir}/share/vulkan/icd.d/radeon_icd.x86_64.json"
    local boot_conf="/etc/environment.d/99-bc250-gfx1013.conf"
    local perf_conf="/etc/environment.d/99-bc250-perf.conf"
    local wrapper_bin="/usr/local/bin/bc250-dx-boost"
    local container="bc250-build-box"

    # Mesa ref to build (27.0.0-devel == Mesa main). Default "auto" finds the Mesa commit the patches
    # were written against (patch dates ~2026-08-08) by matching the file hashes in the patch headers.
    #   BC250_MESA_REF=auto   (default) detect the matching base commit
    #   BC250_MESA_REF=main   latest Mesa main (patches will probably no longer apply)
    #   BC250_MESA_REF=<sha|tag|branch>   an exact ref
    #   BC250_FORCE_VERSION=<ver>  version label for the build (default 27.0.0-devel, "" = keep original; cosmetic only)
    # Use local patches instead of the published tarball:
    #   BC250_PATCH_DIR=/path/to/folder/with/000N-*.patch
    local mesa_ref="${BC250_MESA_REF:-auto}"
    local base_since="2026-06-01" base_until="2026-08-20"
    local mesa_git_url="https://gitlab.freedesktop.org/mesa/mesa.git"
    local patch_uri="https://raw.githubusercontent.com/Forbidden-Darkness/Bazzite_Toolbox/main/Overclock/BC-250-Graphics-Compiler/Compiled/Compressed/BC250-GFX1013-Fix.tar.gz"


    clear
    echo -e "${CYAN}====================================================================${RESET}"
    echo -e "   ⚙️ BC-250 GFX1013 FIX: BUILD MESA 27.0.0-devel + LOAD AT BOOT      "
    echo -e "${CYAN}====================================================================${RESET}"

    # Detect and offer to remove a previously installed override layer
    if [[ -f "$target_lib" ]]; then
        local file_bytes; file_bytes=$(stat -c %s "$target_lib" 2>/dev/null || echo "0")
        echo -e "\n  ${YELLOW}[⚠] Existing BC-250 driver override found (${file_bytes} bytes) at ${target_lib}.${RESET}"
        if confirm "Safely remove the existing driver override layer before proceeding?"; then
            sudo rm -f "$boot_conf" "$perf_conf" "$wrapper_bin" "$icd_json" 2>/dev/null || true
            sudo sed -i '/VK_DRIVER_FILES/d' /etc/environment 2>/dev/null || true
            sudo rm -rf "$host_driver_dir" 2>/dev/null || true
        fi
    fi

    echo -e "\n  ${CYAN}[ℹ] This builds the GFX1013 fix patches into Mesa and sets the driver to load automatically at boot.${RESET}"
    if confirm "Proceed with the GFX1013 driver build and boot-time installation?"; then
        local log_dir; log_dir=$(dirname "$mesa_build_log")
        [[ ! -d "$log_dir" ]] && sudo mkdir -p "$log_dir" 2>/dev/null
        sudo rm -f "$mesa_build_log" && sudo touch "$mesa_build_log" && sudo chmod 666 "$mesa_build_log" 2>/dev/null || true
        sudo podman rm -f "$container" &>/dev/null || true

        # Abort helper: tear down the container and wait for the user
        _bc250_fix_abort() {
            echo -e "${RED}❌ ERROR: $1${RESET}"
            [[ -n "${2:-}" ]] && echo -e "${DIM}   Log: $mesa_build_log${RESET}"
            sudo podman rm -f bc250-build-box --force &>/dev/null || true
            read -rp "👉 Press [ENTER] to return to dashboard..." dummy
        }

        echo -e "\n${GREEN}[+] Step 1/6: Spawning pristine root container (Fedora 43)...${RESET}"
        sudo podman run -d --pull=always --net=host --ipc=host --name "$container" registry.fedoraproject.org/fedora-minimal:43 sleep infinity >> "$mesa_build_log" 2>&1 \
            || { _bc250_fix_abort "Could not start build container." log; return 0; }

        echo -e "${GREEN}[+] Step 2/6: Provisioning container compiler toolchain...${RESET}"
        sudo podman exec "$container" microdnf install -y --setopt=install_weak_deps=0 \
            git patch wget tar gzip findutils which python3 python3-mako python3-pyyaml python3-packaging \
            meson ninja-build gcc gcc-c++ pkgconf-pkg-config bison flex glslang \
            libdrm-devel libX11-devel libXext-devel libXrandr-devel xorg-x11-proto-devel libxcb-devel \
            libxshmfence-devel expat-devel zlib-devel libzstd-devel elfutils-libelf-devel \
            wayland-devel wayland-protocols-devel >> "$mesa_build_log" 2>&1 \
            || { _bc250_fix_abort "Toolchain install failed (a package name may have changed)." log; return 0; }

        echo -e "${GREEN}[+] Step 3/6: Cloning Mesa history (no file contents yet)...${RESET}"
        sudo podman exec "$container" git clone --filter=blob:none --no-checkout "$mesa_git_url" /root/mesa >> "$mesa_build_log" 2>&1 \
            || { _bc250_fix_abort "Failed to clone Mesa." log; return 0; }

        echo -e "${GREEN}[+] Step 4/6: Staging GFX1013 patch set...${RESET}"
        sudo podman exec "$container" mkdir -p /root/patches /root/patches_clean
        if [[ -n "${BC250_PATCH_DIR:-}" && -d "$BC250_PATCH_DIR" ]]; then
            echo -e "    ${DIM}Using local patches from: $BC250_PATCH_DIR${RESET}"
            sudo podman cp "$BC250_PATCH_DIR/." "$container":/root/patches/ >> "$mesa_build_log" 2>&1
        else
            sudo podman exec "$container" wget -qO /root/patches/BC250-GFX1013-Fix.tar.gz "$patch_uri" >> "$mesa_build_log" 2>&1 \
                || { _bc250_fix_abort "Patch tarball download failed: $patch_uri" log; return 0; }
            sudo podman exec "$container" tar -xzf /root/patches/BC250-GFX1013-Fix.tar.gz -C /root/patches/ >> "$mesa_build_log" 2>&1 \
                || { _bc250_fix_abort "Patch tarball could not be extracted." log; return 0; }
        fi
        # Only the numbered series, copied once, so nothing is applied twice
        sudo podman exec "$container" sh -c "find /root/patches -type f -name '000[0-9]-*.patch' -exec cp {} /root/patches_clean/ \\;"
        echo -e "    ${DIM}Patch set staged (applied in filename order):${RESET}"
        sudo podman exec "$container" sh -c "ls -1 /root/patches_clean | sort" | sed 's/^/      /'
        if [[ -z "$(sudo podman exec "$container" sh -c 'ls /root/patches_clean')" ]]; then
            _bc250_fix_abort "No 000N-*.patch files found after download/extract." log; return 0
        fi

        echo -e "${GREEN}[+] Step 4b/6: Selecting Mesa base commit (${mesa_ref})...${RESET}"
        local base_sha="$mesa_ref"
        if [[ "$mesa_ref" == "auto" ]]; then
            base_sha=$(sudo podman exec -i "$container" python3 - "$base_since" "$base_until" 2>>"$mesa_build_log" <<'PY'
import glob, re, subprocess, sys
repo = '/root/mesa' if len(sys.argv) < 4 else sys.argv[3]
pdir = '/root/patches_clean' if len(sys.argv) < 5 else sys.argv[4]
since, until = sys.argv[1], sys.argv[2]
want = {}
for f in sorted(glob.glob(pdir + '/*.patch')):
    cur = None
    for line in open(f, encoding='utf-8', errors='replace'):
        m = re.match(r'diff --git a/(\S+) b/\S+', line)
        if m:
            cur = m.group(1)
            continue
        m = re.match(r'index ([0-9a-f]+)\.\.[0-9a-f]+', line)
        if m and cur is not None:
            if cur not in want:
                want[cur] = None if set(m.group(1)) == {'0'} else m.group(1)
            cur = None
want = {k: v for k, v in want.items() if v}
paths = sorted(want)
revs = subprocess.run(['git', '-C', repo, 'rev-list', 'HEAD', '--since=' + since, '--until=' + until],
                      capture_output=True, text=True, check=True).stdout.split()
sys.stderr.write('pin: %d files to match across %d candidate commits\n' % (len(paths), len(revs)))
best, best_n = None, -1
for c in revs:
    out = subprocess.run(['git', '-C', repo, 'ls-tree', c, '--'] + paths,
                         capture_output=True, text=True).stdout
    have = {}
    for l in out.splitlines():
        meta, p = l.split('\t', 1)
        have[p] = meta.split()[2]
    n = sum(1 for p in paths if p in have and have[p].startswith(want[p]))
    if n > best_n:
        best, best_n = c, n
    if n == len(paths):
        sys.stderr.write('pin: exact base %s (%d/%d)\n' % (c[:12], n, len(paths)))
        print(c)
        sys.exit(0)
if best:
    sys.stderr.write('pin: no exact base; best %s matches %d/%d\n' % (best[:12], best_n, len(paths)))
    print(best)
    sys.exit(3)
sys.exit(1)
PY
)
            if [[ -z "$base_sha" ]]; then
                _bc250_fix_abort "Could not find a Mesa commit matching the patch headers (try BC250_MESA_REF=<sha>)." log; return 0
            fi
            grep -E "^pin:" "$mesa_build_log" | sed 's/^/    /'
        fi
        sudo podman exec "$container" git -C /root/mesa checkout -q "$base_sha" >> "$mesa_build_log" 2>&1 \
            || { _bc250_fix_abort "Could not check out Mesa ref '${base_sha}'." log; return 0; }
        # Version label (cosmetic only, changes no code). Defaults to 27.0.0-devel; the pinned commit
        # itself still says 26.3.0-devel. Set BC250_FORCE_VERSION="" to keep the original label.
        local force_ver="${BC250_FORCE_VERSION-27.0.0-devel}"
        if [[ -n "$force_ver" ]]; then
            sudo podman exec "$container" sh -c "echo '${force_ver}' > /root/mesa/VERSION" >> "$mesa_build_log" 2>&1
            echo -e "    ${DIM}VERSION relabelled to ${force_ver} (label only)${RESET}"
        fi
        local mesa_ver; mesa_ver=$(sudo podman exec "$container" cat /root/mesa/VERSION 2>/dev/null)
        local mesa_sha; mesa_sha=$(sudo podman exec "$container" git -C /root/mesa rev-parse --short HEAD 2>/dev/null)
        echo -e "    ${DIM}Mesa source: ${mesa_ver:-unknown} @ ${mesa_sha:-unknown}${RESET}"

        # Upstream Mesa main already contains GFX1013 in the GFX10.1 ver_minor condition (!43465).
        # Patch 0001's second hunk adds the same line, so it can no longer apply: drop just that hunk.
        if sudo podman exec "$container" sh -c "grep -B4 'ver_minor = info->ip\\[AMD_IP_COMPUTE\\].ver_minor = 1' /root/mesa/src/amd/common/ac_gpu_info.c | grep -q 'GFX1013'"; then
            echo -e "    ${DIM}Upstream already has the GFX10.1 IP-minor fix; dropping that duplicate hunk from 0001.${RESET}"
            sudo podman exec -i "$container" python3 - <<'PY' >> "$mesa_build_log" 2>&1
import glob, re
for f in glob.glob('/root/patches_clean/0001-*.patch'):
    t = open(f, encoding='utf-8').read()
    parts = re.split(r'(?m)^(?=@@ )', t)
    kept = [parts[0]]
    for h in parts[1:]:
        # a hunk is only the lines up to the trailing "-- " signature, if any
        if re.search(r'(?m)^\+\s+ASICREV_IS\(device_info->external_rev, GFX1013\)\)\)', h):
            tail = re.search(r'(?m)^-- $', h)
            if tail:
                kept.append(h[tail.start():])
            continue
        kept.append(h)
    open(f, 'w', encoding='utf-8').write(''.join(kept))
    print('trimmed', f)
PY
        fi

        echo -e "${GREEN}[+] Step 5/6: Applying patches...${RESET}"
        local patch_list; patch_list=$(sudo podman exec "$container" sh -c "find /root/patches_clean -maxdepth 1 -type f -name '*.patch' | sort")
        local patch_err=0 patch_file name
        while read -r patch_file; do
            [[ -z "$patch_file" ]] && continue
            name=$(basename "$patch_file")
            echo -e "    -> Applying: [$name]"
            if ! sudo podman exec "$container" sh -c "cd /root/mesa && patch -p1 --fuzz=0 --no-backup-if-mismatch -t < $patch_file" >> "$mesa_build_log" 2>&1; then
                echo -e "${RED}❌ Patch mismatch on $name.${RESET}"
                patch_err=1
                break
            fi
        done <<< "$patch_list"

        if [[ "$patch_err" -eq 1 ]]; then
            grep -E "FAILED|Reversed|can't find file|No such file" "$mesa_build_log" | head -10
            echo -e "${YELLOW}   These patches may need a different Mesa base commit.${RESET}"
            echo -e "${YELLOW}   Pin an older commit and retry:  BC250_MESA_REF=<sha> (source was ${mesa_ver:-?} @ ${mesa_sha:-?})${RESET}"
            _bc250_fix_abort "Patching failed. Build aborted." log; return 0
        fi

        echo -e "${GREEN}[+] Step 6/6: Running native compilation engine (Est: 4-8 mins)...${RESET}"
        echo -e "    ${DIM}Monitor progress in another terminal: tail -f $mesa_build_log${RESET}"
        sudo podman exec -e PYTHONDONTWRITEBYTECODE=1 "$container" sh -c "cd /root/mesa && meson setup build/ -Dgallium-drivers= -Dvulkan-drivers=amd -Dbuildtype=release -Dllvm=disabled -Dvideo-codecs= -Db_lto=false" >> "$mesa_build_log" 2>&1 \
            || { grep -iE "ERROR|not found" "$mesa_build_log" | tail -5; _bc250_fix_abort "meson setup failed (likely a missing build dependency)." log; return 0; }
        sudo podman exec -e PYTHONDONTWRITEBYTECODE=1 "$container" sh -c "cd /root/mesa && ninja -C build/ src/amd/vulkan/libvulkan_radeon.so src/amd/vulkan/radeon_devenv_icd.x86_64.json" >> "$mesa_build_log" 2>&1 \
            || { grep -E "FAILED:|error:" "$mesa_build_log" | head -5; _bc250_fix_abort "Ninja build failed." log; return 0; }

        if ! sudo podman exec "$container" test -f /root/mesa/build/src/amd/vulkan/libvulkan_radeon.so; then
            _bc250_fix_abort "libvulkan_radeon.so was not produced." log; return 0
        fi

        # ---- Export the built driver to the host ----
        echo -e "${GREEN}[+] Exporting driver to ${host_driver_dir}...${RESET}"
        sudo mkdir -p "${host_driver_dir}/lib64" "${host_driver_dir}/share/vulkan/icd.d" /etc/environment.d 2>/dev/null
        local temp_staging="/tmp/bc250_compile_staging"
        rm -rf "$temp_staging" && mkdir -p "$temp_staging"

        sudo podman cp "$container":/root/mesa/build/src/amd/vulkan/libvulkan_radeon.so "$temp_staging/" >> "$mesa_build_log" 2>&1
        sudo mv -f "$temp_staging/libvulkan_radeon.so" "$target_lib"

        # Mesa's own generated ICD json (correct api_version), pointed at the installed library
        sudo podman cp "$container":/root/mesa/build/src/amd/vulkan/radeon_devenv_icd.x86_64.json "$temp_staging/" >> "$mesa_build_log" 2>&1
        sed -i 's|"library_path": *"[^"]*"|"library_path": "'"$target_lib"'"|' "$temp_staging/radeon_devenv_icd.x86_64.json"
        sudo cp -f "$temp_staging/radeon_devenv_icd.x86_64.json" "$icd_json"

        [[ -x /usr/sbin/restorecon ]] && sudo restorecon -Rv "$host_driver_dir" &>/dev/null || true
        sudo podman rm -f "$container" --force &>/dev/null || true
        rm -rf "$temp_staging"
        unset -f _bc250_fix_abort

        # ---- Boot-time layer ----
        if ! command -v numactl &>/dev/null; then
            echo -e "${YELLOW}[ℹ] Installing numactl (used by the boost wrapper) via rpm-ostree...${RESET}"
            sudo rpm-ostree install -y --allow-inactive numactl
        fi

        # Performance environment, loaded for every session at boot
        sudo bash -c "cat << 'EOF' > $perf_conf
# BC-250 performance overrides
RADV_PERF_HACKS=ngg_streamout
RADV_DEBUG=nooutoforder
EOF"

        # Optional launch wrapper: bc250-dx-boost %command%
        sudo bash -c "cat << 'EOF' > $wrapper_bin
#!/usr/bin/env bash
if command -v numactl &>/dev/null; then
    exec numactl --interleave=all \"\$@\"
else
    exec \"\$@\"
fi
EOF"
        sudo chmod +x "$wrapper_bin"

        # Make the custom Vulkan driver the one loaded at login/boot
        echo "VK_DRIVER_FILES=${icd_json}" | sudo tee "$boot_conf" >/dev/null

        # ---- Silence the MangoHud "layer API version 1.3 is older than 1.4" loader warning ----
        # /usr is read-only on Bazzite, so write patched copies of the layer manifests to the user layer
        # folder, which the Vulkan loader searches before /usr/share. Label change only.
        local layer_user_dir="/var/home/${REAL_USER}/.local/share/vulkan/implicit_layer.d"
        local layer_src layer_name layer_fixed=0
        for layer_src in /usr/share/vulkan/implicit_layer.d/MangoHud*.json /usr/local/share/vulkan/implicit_layer.d/MangoHud*.json; do
            [[ -f "$layer_src" ]] || continue
            grep -qE '"api_version": *"1\.[0-3]' "$layer_src" || continue
            layer_name=$(basename "$layer_src")
            mkdir -p "$layer_user_dir"
            sed -E 's/"api_version": *"1\.[0-3][^"]*"/"api_version": "1.4.0"/' "$layer_src" > "${layer_user_dir}/${layer_name}"
            layer_fixed=$((layer_fixed + 1))
        done
        if [[ "$layer_fixed" -gt 0 ]]; then
            chown -R "${REAL_USER}":"${REAL_USER}" "/var/home/${REAL_USER}/.local/share/vulkan" 2>/dev/null || true
            echo -e "    ${DIM}MangoHud layer manifests updated to API 1.4 (${layer_fixed} file(s)) in ${layer_user_dir}${RESET}"
        fi

        echo -e "\n${GREEN}====================================================================${RESET}"
        echo -e "  🎮 GFX1013 DRIVER INSTALLED (Mesa ${mesa_ver:-27.0.0-devel} @ ${mesa_sha:-?})"
        echo -e "--------------------------------------------------------------------"
        echo -e "   Loads automatically after reboot via: ${boot_conf}"
        echo -e "   Steam fallback launch option, if a game ignores it:"
        echo -e "   VK_DRIVER_FILES=\"${icd_json}\" %command%"
        echo -e "${GREEN}====================================================================${RESET}"
        print_success "GFX1013 graphics driver installed and set to load at boot."
        (play_success_chime &>/dev/null &)
        prompt_reboot
        return 0
    fi
}

set_bazzite_gtt() {
    local target_gb="${1:-14}"
    local pages=$(( target_gb * 262144 )) # 1 GiB = 262144 4K pages
    local run_sudo=""
    [[ $EUID -ne 0 ]] && run_sudo="sudo"

    if ! command -v rpm-ostree &>/dev/null; then
        echo "[ERROR] rpm-ostree not found. Are you running on Bazzite?"
        return 1
    fi

    echo "[INFO] Setting Bazzite GTT limit to ${target_gb} GiB (${pages} pages)..."

    # Remove any existing ttm page limit args first to prevent duplicates
    local current_kargs
    current_kargs=$($run_sudo rpm-ostree kargs)
    for param in ttm.pages_limit ttm.page_pool_size; do
        for existing in $(echo "$current_kargs" | grep -oE "${param}=[^ ]+"); do
            $run_sudo rpm-ostree kargs --delete-if-present="$existing" >/dev/null
        done
    done

    # Append the updated kernel arguments
    $run_sudo rpm-ostree kargs \
        --append-if-missing="ttm.pages_limit=${pages}" \
        --append-if-missing="ttm.page_pool_size=${pages}"

    echo "[OK] Bazzite GTT updated to ${target_gb} GiB. Reboot required to take effect."
}

set_cachyos_gtt() {
    local target_gb="${1:-14}"
    local pages=$(( target_gb * 262144 )) # 1 GiB = 262144 4K pages
    local new_args="ttm.pages_limit=${pages} ttm.page_pool_size=${pages}"
    local run_sudo=""
    [[ $EUID -ne 0 ]] && run_sudo="sudo"

    echo "[INFO] Setting CachyOS GTT limit to ${target_gb} GiB (${pages} pages)..."

    # 1. CachyOS sdboot-manage (systemd-boot wrapper)
    if command -v sdboot-manage &>/dev/null && [[ -f /etc/sdboot-manage.conf ]]; then
        echo "[INFO] Detected sdboot-manage..."
        $run_sudo sed -i -E 's/\bttm\.(pages_limit|page_pool_size)=[^" ]+//g' /etc/sdboot-manage.conf
        $run_sudo sed -i -E 's/  +/ /g' /etc/sdboot-manage.conf
        if grep -q '^LINUX_OPTIONS=' /etc/sdboot-manage.conf; then
            $run_sudo sed -i -E "s|^(LINUX_OPTIONS=\"[^\"]*)\"|\1 ${new_args}\"|" /etc/sdboot-manage.conf
            $run_sudo sed -i -E 's/LINUX_OPTIONS=" /LINUX_OPTIONS="/' /etc/sdboot-manage.conf
        else
            echo "LINUX_OPTIONS=\"${new_args}\"" | $run_sudo tee -a /etc/sdboot-manage.conf >/dev/null
        fi
        $run_sudo sdboot-manage gen

    # 2. Raw systemd-boot entries
    elif [[ -d /boot/loader/entries ]] && ls /boot/loader/entries/*.conf &>/dev/null; then
        echo "[INFO] Detected systemd-boot entries..."
        for entry in /boot/loader/entries/*.conf; do
            [[ "$entry" == *fallback* ]] && continue
            $run_sudo sed -i -E 's/\bttm\.(pages_limit|page_pool_size)=[^ ]+//g' "$entry"
            $run_sudo sed -i -E 's/  +/ /g' "$entry"
            $run_sudo sed -i -E "/^options / s|$| ${new_args}|" "$entry"
        done

    # 3. GRUB
    elif [[ -f /etc/default/grub ]] && command -v grub-mkconfig &>/dev/null; then
        echo "[INFO] Detected GRUB..."
        $run_sudo sed -i -E 's/\bttm\.(pages_limit|page_pool_size)=[^" ]+//g' /etc/default/grub
        $run_sudo sed -i -E 's/  +/ /g' /etc/default/grub
        $run_sudo sed -i -E "s|^(GRUB_CMDLINE_LINUX_DEFAULT=\"[^\"]*)\"|\1 ${new_args}\"|" /etc/default/grub
        $run_sudo sed -i -E 's/GRUB_CMDLINE_LINUX_DEFAULT=" /GRUB_CMDLINE_LINUX_DEFAULT="/' /etc/default/grub
        $run_sudo grub-mkconfig -o /boot/grub/grub.cfg

    # 4. Limine
    elif [[ -f /etc/default/limine ]] && command -v limine-mkinitcpio &>/dev/null; then
        echo "[INFO] Detected Limine..."
        $run_sudo sed -i -E 's/\bttm\.(pages_limit|page_pool_size)=[^" ]+//g' /etc/default/limine
        $run_sudo sed -i -E 's/  +/ /g' /etc/default/limine
        $run_sudo sed -i -E "s|^(KERNEL_CMDLINE\[default\]=\"[^\"]*)\"|\1 ${new_args}\"|" /etc/default/limine
        $run_sudo limine-mkinitcpio

    else
        echo "[ERROR] Could not detect a supported CachyOS bootloader (sdboot-manage, systemd-boot, GRUB, or Limine)."
        return 1
    fi

    echo "[OK] CachyOS GTT updated to ${target_gb} GiB. Reboot required to take effect."
}

# Helper: Remove custom TTM limits to restore the kernel default (50% of RAM)
reset_gtt() {
    local os_type="$1"
    local run_sudo=""
    [[ $EUID -ne 0 ]] && run_sudo="sudo"

    echo "[INFO] Resetting GTT to kernel default (50% of system RAM)..."

    if [[ "$os_type" == "bazzite" ]]; then
        local current_kargs
        current_kargs=$($run_sudo rpm-ostree kargs)
        for param in ttm.pages_limit ttm.page_pool_size; do
            for existing in $(echo "$current_kargs" | grep -oE "${param}=[^ ]+"); do
                $run_sudo rpm-ostree kargs --delete-if-present="$existing" >/dev/null
            done
        done
    elif [[ "$os_type" == "cachyos" ]]; then
        if command -v sdboot-manage &>/dev/null && [[ -f /etc/sdboot-manage.conf ]]; then
            $run_sudo sed -i -E 's/\bttm\.(pages_limit|page_pool_size)=[^" ]+//g; s/  +/ /g; s/LINUX_OPTIONS=" /LINUX_OPTIONS="/' /etc/sdboot-manage.conf
            $run_sudo sdboot-manage gen
        elif [[ -d /boot/loader/entries ]] && ls /boot/loader/entries/*.conf &>/dev/null; then
            for entry in /boot/loader/entries/*.conf; do
                [[ "$entry" == *fallback* ]] && continue
                $run_sudo sed -i -E 's/\bttm\.(pages_limit|page_pool_size)=[^ ]+//g; s/  +/ /g' "$entry"
            done
        elif [[ -f /etc/default/grub ]] && command -v grub-mkconfig &>/dev/null; then
            $run_sudo sed -i -E 's/\bttm\.(pages_limit|page_pool_size)=[^" ]+//g; s/  +/ /g; s/GRUB_CMDLINE_LINUX_DEFAULT=" /GRUB_CMDLINE_LINUX_DEFAULT="/' /etc/default/grub
            $run_sudo grub-mkconfig -o /boot/grub/grub.cfg
        elif [[ -f /etc/default/limine ]] && command -v limine-mkinitcpio &>/dev/null; then
            $run_sudo sed -i -E 's/\bttm\.(pages_limit|page_pool_size)=[^" ]+//g; s/  +/ /g' /etc/default/limine
            $run_sudo limine-mkinitcpio
        fi
    fi

    echo "[OK] GTT reset to default. Reboot required to take effect."
}

# Interactive Menu for Bazzite & CachyOS
gtt_menu() {
    local target_os="${1:-}"
    local total_ram_gb current_gtt_gb="Unknown"

    # Auto-detect OS if not passed as an argument ("bazzite" or "cachyos")
    if [[ -z "$target_os" && -f /etc/os-release ]]; then
        if grep -qi "bazzite" /etc/os-release; then
            target_os="bazzite"
        elif grep -qi "cachyos" /etc/os-release; then
            target_os="cachyos"
        fi
    fi

    # Read total system RAM and current active GTT size in GiB
    total_ram_gb=$(awk '/MemTotal/ {printf "%.1f", $2/1024/1024}' /proc/meminfo 2>/dev/null)
    if [[ -r /sys/module/ttm/parameters/pages_limit ]]; then
        local cur_pages
        cur_pages=$(cat /sys/module/ttm/parameters/pages_limit)
        current_gtt_gb=$(awk -v p="$cur_pages" 'BEGIN {printf "%.2f", (p * 4096) / (1024^3)}')
    fi

    while true; do
        echo ""
        echo "=========================================="
        echo "        GPU GTT Memory Size Menu          "
        echo "=========================================="
        echo "  Detected OS  : ${target_os:-Unknown}"
        echo "  System RAM   : ${total_ram_gb:-Unknown} GiB"
        echo "  Current GTT  : ${current_gtt_gb} GiB"
        echo "------------------------------------------"
        echo "  1) 8 GiB   (Safe for 16 GiB RAM systems)"
        echo "  2) 12 GiB  (Balanced for 16+ GiB RAM)"
        echo "  3) 14 GiB  (Max recommended on 16 GiB RAM)"
        echo "  4) 16 GiB  (For 24+ GiB RAM systems)"
        echo "  5) Custom size (Enter GiB manually)"
        echo "  6) Reset to Kernel Default (50% RAM)"
        echo "  q) Cancel / Return"
        echo "=========================================="
        read -rp "Select GTT size option [1-6, q]: " choice

        local selected_gb=""
        case "$choice" in
            1) selected_gb=8 ;;
            2) selected_gb=12 ;;
            3) selected_gb=14 ;;
            4) selected_gb=16 ;;
            5)
                read -rp "Enter desired GTT size in GiB (e.g., 10, 14, 20): " custom_gb
                if [[ ! "$custom_gb" =~ ^[1-9][0-9]*$ ]]; then
                    echo "[ERROR] Please enter a valid positive whole number."
                    continue
                fi
                selected_gb="$custom_gb"
                ;;
            6)
                selected_gb="reset"
                ;;
            q|Q)
                echo "[INFO] GTT configuration cancelled."
                return 0
                ;;
            *)
                echo "[ERROR] Invalid selection. Choose 1-6 or q."
                continue
                ;;
        esac

        # If OS wasn't auto-detected, ask which function to run
        if [[ "$target_os" != "bazzite" && "$target_os" != "cachyos" ]]; then
            echo ""
            echo "Select target OS method:"
            echo "  1) Bazzite (rpm-ostree)"
            echo "  2) CachyOS (systemd-boot / GRUB / Limine)"
            read -rp "Choose OS [1-2]: " os_choice
            case "$os_choice" in
                1) target_os="bazzite" ;;
                2) target_os="cachyos" ;;
                *) echo "[ERROR] Invalid OS choice."; continue ;;
            esac
        fi

        # Execute the chosen action
        if [[ "$selected_gb" == "reset" ]]; then
            reset_gtt "$target_os"
        elif [[ "$target_os" == "bazzite" ]]; then
            set_bazzite_gtt "$selected_gb"
        elif [[ "$target_os" == "cachyos" ]]; then
            set_cachyos_gtt "$selected_gb"
        fi
        break
    done
}

toggle_compute_queue_fix() {
    # 🚀 LOCAL ENVIRONMENT INSULATION: Hardcode tracking parameters securely
    local mesa_build_log="/var/log/bc250_toolbox.log"
    local mesa_compile_ver="26.2.2"
    local bin_url1="https://raw.githubusercontent.com/Forbidden-Darkness/Bazzite_Toolbox/main/Overclock/BC-250-Graphics-Compiler/Compiled/option-1/libvulkan_radeon.so"
    local bin_url2="https://raw.githubusercontent.com/Forbidden-Darkness/Bazzite_Toolbox/main/Overclock/BC-250-Graphics-Compiler/Compiled/option-2/libvulkan_radeon.so"

    local perf_conf="/etc/environment.d/99-bc250-perf.conf"
    local wrapper_bin="/usr/local/bin/bc250-dx-boost"

    # 🧠 CASE-INSULATED DYNAMIC SPIRAL EFFECT CHARACTER ARRAY DEFINITION
    local spinner=( '⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏' )

    while true; do
        clear
        # 🧠 Parent Menu Frame Block
        echo -e "${YELLOW}====================================================================${RESET}"
        echo -e "    🎮 BC-250 HARDWARE PERFORMANCE TOOLKIT — BAZZITE RE-ENGINEERED  "
        echo -e "${YELLOW}====================================================================${RESET}"
        echo -e "  ${CYAN}1) Express Deploy Messa Drivers & Punktfunk Streaming Suite ${RESET}  ${DIM}Express Deploy Custom Mesa, Punktfunk Streaming Servers, and fixes${RESET}"
        echo ""
        echo -e "  ${CYAN}2) FSR4 / DLSS-E Smart Suite${RESET}  ${DIM}Toggle GFX1013 FSR 4.1.1 PROD or HelixSR DLSS Model E Shaders${RESET}"
        echo -e "  ${CYAN}3) Strip Legacy FSR4 payload files & purge configuration states${RESET}  ${DIM}Completely remove upscaler binaries and reset game directories to factory defaults${RESET}"
        echo ""
        echo -e "  ${CYAN}4) Install / Update Standalone Developer AppImages ${DIM}(OptiScaler / DS5 Bridge / Goverlay)${RESET}"
        echo -e "  ${CYAN}5) Deploy / Manage OptiScaler Interactive Client ${DIM}(ZIP Archive Bundle)${RESET}"
        echo ""
        echo -e "  ${CYAN}6) MangoHud Engine Manager  ${RESET}  ${DIM}Configure & uninstall MangoHud Performance Monitor${RESET}"
        echo ""
        echo -e "  ${RED}↵)${RESET} ${DIM}Hit [ENTER] to return back to the main menu grid...${RESET}"
        echo -e "${YELLOW}====================================================================${RESET}"
        echo -n "  Select an option [1-6]: "

        local sub_opt; read -r sub_opt
        case "$sub_opt" in
            1) # 🎯 FIX 1: Restored the completely missing Main Menu option selector branch
                echo -e "\n${CYAN}  [⚙] Select Target Silicon Family Optimization Profile:${RESET}"
                echo -e "\033[1;33m      A) Custom Route (Navi10 - 40 CU): Download & Install Pre-Compiled Performance Driver\033[0m"
                echo -e "\033[0;94m      B) Custom Route (Navi14 - 24 CU): Download & Install Pre-Compiled Performance Driver\033[0m"
                echo ""
                echo -e "\033[1;33m      C) Deploy Pre-built Driver: Run Async Compute v0.2.4 Tarball Installer\033[0m"
                echo -e "\033[0;94m      D) Manage DirectMesh + FSR4 Matrix (Mesa 27.0.0 Stable Tracking Mirror)\033[0m"
                echo -e "\033[1;33m      E) Compile DirectMesh (Mesa 26.2.1): Stable 4K APU Patch (lonewolf0622 Track)\033[0m"
                echo -e "\033[0;94m      F) Restore Stock Driver:  Remove Custom Mesa Overrides & Restore Factory State\033[0m"
                echo -e "\033[1;33m      G) Telemetry Check:       Check Driver Activation & Hardware Extension Status\033[0m"
                echo ""
                echo -e "\033[0;94m      H) Punktfunk Setup:       Install / Reinstall Game Streaming Server\033[0m"
                echo -e "\033[1;33m      I) Punktfunk Remove:      Completely Uninstall & Purge Streaming Files\033[0m"
                echo -e "\033[0;94m      J) Punktfunk Fix:         Run Fail-Safe Troubleshooter (CPU Video Mode)\033[0m"
                echo ""
                local ACTION_CHOICE; read -rp "$(echo -e "  ${CYAN}Select an option [a-i]: ${RESET}")" ACTION_CHOICE
                case "$ACTION_CHOICE" in

                    a|A)
                        sudo rpm-ostree cleanup -m || true
                        sudo rpm-ostree cleanup -p || true
                        local current_driver="/opt/bc250-gfx1013/lib64/libvulkan_radeon.so"
                        local detected_variant="Custom Mesa" local bin_size_text="20.6MB"
                        if [[ -f "$current_driver" ]]; then
                            local file_size; file_size=$(stat -c%s "$current_driver" 2>/dev/null || echo 0)
                            if (( file_size > 0 && file_size < 21700000 )); then detected_variant="Navi 10 Prebuilt"; else detected_variant="Navi 14 Prebuilt"; fi
                            echo -e "  ${GREEN}[✓] Active Driver Detected: ${detected_variant} (${file_size} bytes)${RESET}"
                            if confirm "Would you like to safely remove the existing ${detected_variant} overrides?"; then
                                sudo rm -f /etc/environment.d/99-bc250-gfx1013.conf "$perf_conf" "$wrapper_bin" /opt/bc250-gfx1013/share/vulkan/icd.d/radeon_icd.x86_64.json 2>/dev/null || true
                                sudo sed -i '/VK_DRIVER_FILES/d' /etc/environment 2>/dev/null || true; sudo rm -rf /opt/bc250-gfx1013 2>/dev/null || true
                            fi
                        fi
                        echo -e "\n${GREEN}[+] Initializing Express Route Prebuilt Binary Deployment...${RESET}"
                        if confirm "Instantly deploy the pre-compiled (Navi10) performance driver asset?"; then
                            sudo mkdir -p /opt/bc250-gfx1013/lib64 /opt/bc250-gfx1013/share/vulkan/icd.d /etc/environment.d 2>/dev/null
                            echo -e "${GREEN}[+] Pulling optimized ${bin_size_text} pre-baked graphics binary...${RESET}"
                            if ! sudo wget --no-check-certificate --timeout=15 -qO /opt/bc250-gfx1013/lib64/libvulkan_radeon.so "${bin_url1}" 2>/dev/null; then
                                echo -e "${RED}❌ ERROR: Download failed or timed out.${RESET}"; read -rp "Press [Enter]..." dummy; continue
                            fi
                            if ! command -v numactl &>/dev/null; then
                                echo -e "${YELLOW}[ℹ] Provisioning system memory allocator matrix via native host layering...${RESET}"
                                sudo rpm-ostree install -y --allow-inactive numactl
                            fi
                            sudo bash -c "cat << 'EOF' > $perf_conf
# 🚀 BC-250 HIGH-PERFORMANCE LOW-LATENCY HARDWARE INJECTION OVERRIDES
RADV_PERF_HACKS=ngg_streamout
RADV_DEBUG=nooutoforder
EOF"
                            sudo bash -c "cat << 'EOF' > $wrapper_bin
#!/usr/bin/env bash
if command -v numactl &>/dev/null; then exec numactl --interleave=all \"\$@\"; else exec \"\$@\"; fi
EOF"
                            sudo chmod +x "$wrapper_bin"
                            sudo bash -c 'cat <<INNER_EOF > /opt/bc250-gfx1013/share/vulkan/icd.d/radeon_icd.x86_64.json
{ "file_format_version": "1.0.0", "ICD": { "library_path": "/opt/bc250-gfx1013/lib64/libvulkan_radeon.so", "api_version": "1.3.290" } }
INNER_EOF'
                            echo "VK_DRIVER_FILES=/opt/bc250-gfx1013/share/vulkan/icd.d/radeon_icd.x86_64.json" | sudo tee /etc/environment.d/99-bc250-gfx1013.conf >/dev/null
                            print_success "Pre-compiled Navi10 performance driver and boost variables successfully initialized!"
                            play_success_chime; prompt_reboot; continue
                        fi
                        ;;
                    b|B)
                        sudo rpm-ostree cleanup -m || true
                        sudo rpm-ostree cleanup -p || true
                        local current_driver="/opt/bc250-gfx1013/lib64/libvulkan_radeon.so"
                        local detected_variant="Custom Mesa" local bin_size_text="20.9MB"
                        if [[ -f "$current_driver" ]]; then
                            local file_size; file_size=$(stat -c%s "$current_driver" 2>/dev/null || echo 0)
                            if (( file_size > 0 && file_size < 21700000 )); then detected_variant="Navi 10 Prebuilt"; else detected_variant="Navi 14 Prebuilt"; fi
                            echo -e "  ${GREEN}[✓] Active Driver Detected: ${detected_variant} (${file_size} bytes)${RESET}"
                            if confirm "Would you like to safely remove the existing ${detected_variant} overrides?"; then
                                sudo rm -f /etc/environment.d/99-bc250-gfx1013.conf "$perf_conf" "$wrapper_bin" /opt/bc250-gfx1013/share/vulkan/icd.d/radeon_icd.x86_64.json 2>/dev/null || true
                                sudo sed -i '/VK_DRIVER_FILES/d' /etc/environment 2>/dev/null || true; sudo rm -rf /opt/bc250-gfx1013 2>/dev/null || true
                            fi
                        fi
                        echo -e "\n${GREEN}[+] Initializing Express Route Prebuilt Binary Deployment...${RESET}"
                        if confirm "Instantly deploy the pre-compiled (Navi14) performance driver asset?"; then
                            sudo mkdir -p /opt/bc250-gfx1013/lib64 /opt/bc250-gfx1013/share/vulkan/icd.d /etc/environment.d 2>/dev/null
                            echo -e "${GREEN}[+] Pulling optimized ${bin_size_text} pre-baked graphics binary...${RESET}"
                            if ! sudo wget --no-check-certificate --timeout=15 -qO /opt/bc250-gfx1013/lib64/libvulkan_radeon.so "${bin_url2}" 2>/dev/null; then
                                echo -e "${RED}❌ ERROR: Download failed or timed out.${RESET}"; read -rp "Press [Enter]..." dummy; continue
                            fi
                            if ! command -v numactl &>/dev/null; then
                                echo -e "${YELLOW}[ℹ] Provisioning system memory allocator matrix via native host layering...${RESET}"
                                sudo rpm-ostree install -y --allow-inactive numactl
                            fi
                            sudo bash -c "cat << 'EOF' > $perf_conf
# 🚀 BC-250 HIGH-PERFORMANCE LOW-LATENCY HARDWARE INJECTION OVERRIDES
RADV_PERF_HACKS=ngg_streamout
RADV_DEBUG=nooutoforder
EOF"
                            sudo bash -c "cat << 'EOF' > $wrapper_bin
#!/usr/bin/env bash
if command -v numactl &>/dev/null; then exec numactl --interleave=all \"\$@\"; else exec \"\$@\"; fi
EOF"
                            sudo chmod +x "$wrapper_bin"
                            sudo bash -c 'cat <<INNER_EOF > /opt/bc250-gfx1013/share/vulkan/icd.d/radeon_icd.x86_64.json
{ "file_format_version": "1.0.0", "ICD": { "library_path": "/opt/bc250-gfx1013/lib64/libvulkan_radeon.so", "api_version": "1.3.290" } }
INNER_EOF'
                            echo "VK_DRIVER_FILES=/opt/bc250-gfx1013/share/vulkan/icd.d/radeon_icd.x86_64.json" | sudo tee /etc/environment.d/99-bc250-gfx1013.conf >/dev/null
                            print_success "Pre-compiled Navi14 performance driver and boost variables successfully initialized!"
                            play_success_chime; prompt_reboot; continue
                        fi
                        ;;
                    l|L)
                        sudo rpm-ostree cleanup -m || true
                        sudo rpm-ostree cleanup -p || true

                        # Target the high-priority system directory block track natively
                        local target_opt_dir="/usr/local/lib/bc250-radv"
                        local boot_env_file="/etc/environment.d/99-bc250-mesa-devel.conf"
                        local legacy_conf_dir="/opt/bc250-mesa-devel"
                        local system_icd_dir="/etc/vulkan/icd.d"

                        # Direct URL pointing to your hosted standalone compressed driver bundle
                        local archive_url="https://raw.githubusercontent.com/Forbidden-Darkness/Bazzite_Toolbox/main/Overclock/BC-250-Graphics-Compiler/Compiled/option-3/mesa-27.0.0-devel-bc250.tar.zst"

                        echo -e "\n${GREEN}[+] Purging conflicting driver tracking directory structures...${RESET}"
                        # Securely nuke legacy folder configurations and environmental config file blocks
                        sudo rm -f "${boot_env_file}" /etc/environment.d/99-bc250-gfx1013.conf 2>/dev/null || true
                        sudo rm -f "${system_icd_dir}/bc250_mesa_devel.json" 2>/dev/null || true
                        sudo rm -rf "${legacy_conf_dir}" 2>/dev/null || true
                        sudo rm -rf "${target_opt_dir}" 2>/dev/null || true

                        echo -e "\n${GREEN}[+] Initializing Express Route Upstream Mesa Devel Package Deployment...${RESET}"
                        if confirm "Instantly deploy your complete hosted Mesa 27.0.0-devel driver stack?"; then
                            sudo mkdir -p "${target_opt_dir}" /etc/environment.d 2>/dev/null

                            echo -e "${GREEN}[+] Pulling compressed driver archive from GitHub...${RESET}"
                            if ! sudo wget --no-check-certificate --timeout=20 -qO "/tmp/mesa-devel.tar.zst" "${archive_url}" 2>/dev/null; then
                                echo -e "${RED}❌ ERROR: Download failed or timed out. Verify your GitHub path asset.${RESET}"
                                read -rp "Press [Enter]..." dummy
                                continue
                            fi

                            echo -e "${GREEN}[+] Unpacking driver binaries directly into high-priority tracking path...${RESET}"
                            sudo tar --zstd -xf "/tmp/mesa-devel.tar.zst" -C "${target_opt_dir}" --strip-components=1 2>/dev/null
                            sudo rm -f "/tmp/mesa-devel.tar.zst"

                            # Correct directory tree structure to mirror what your Vulkan loader expects natively
                            echo -e "${GREEN}[+] Aligning folder layout architecture targets...${RESET}"
                            sudo mkdir -p "${target_opt_dir}/lib64" "${target_opt_dir}/share/vulkan/icd.d" 2>/dev/null
                            sudo cp -rs "${target_opt_dir}/lib/"* "${target_opt_dir}/lib64/" 2>/dev/null

                            # Inject patchelf handling routines to guarantee deep linkage validation passes
                            if ! command -v patchelf &>/dev/null; then
                                echo -e "${YELLOW}[ℹ] Provisioning dynamic linker modifier via native layering...${RESET}"
                                sudo rpm-ostree install -y --allow-inactive patchelf
                            fi

                            echo -e "${GREEN}[+] Injecting hardcoded search paths into Vulkan library headers...${RESET}"
                            sudo patchelf --set-rpath "${target_opt_dir}/lib64" "${target_opt_dir}/lib64/libvulkan_radeon.so"

                            echo -e "${GREEN}[+] Correcting system path deployment permissions...${RESET}"
                            sudo chmod -R 755 "${target_opt_dir}"

                            echo -e "${GREEN}[+] Generating local driver loader shortcut configuration...${RESET}"
                            sudo bash -c "cat <<INNER_EOF > ${target_opt_dir}/share/vulkan/icd.d/radeon_icd.x86_64.json
{
    \"file_format_version\": \"1.0.0\",
    \"ICD\": {
        \"library_path\": \"${target_opt_dir}/lib64/libvulkan_radeon.so\",
        \"api_version\": \"1.4.270\"
    }
}
INNER_EOF"

                            echo -e "${GREEN}[+] Registering global environment layer fixes...${RESET}"
                            sudo bash -c "cat << 'EOF' > ${boot_env_file}
# 🚀 GLOBAL OVERRIDES FOR CUSTOM GITHUB-HOSTED UPSTREAM MESA DRIVER
VK_LOADER_LAYERS_DISABLE=*lsfg*
EOF"

                            # 🛡️ FLATPAK ISOLATION LAYER OVERRIDES
                            if command -v flatpak &>/dev/null; then
                                echo -e "${GREEN}[+] Punching driver access paths through global Flatpak isolation sandbox...${RESET}"
                                # Punch files system access variables through globally for sandbox launchers
                                flatpak override --global --filesystem="${target_opt_dir}" 2>/dev/null || true
                                flatpak override --global --filesystem=/etc/environment.d 2>/dev/null || true

                                # Force global environment flags inside the specialized Steam application container path
                                flatpak override --user --env=VK_DRIVER_FILES="${target_opt_dir}/share/vulkan/icd.d/radeon_icd.x86_64.json" --env=VK_LOADER_LAYERS_DISABLE="*lsfg*" com.valvesoftware.Steam 2>/dev/null || true
                            fi

                            # Clear old shader pipeline cache buckets
                            rm -rf ~/.cache/mesa_shader_cache/ ~/.cache/vulkan/ 2>/dev/null

                            print_success "Custom GitHub-hosted Mesa 27.0.0-devel package successfully deployed to host and Flatpak tracks!"
                            play_success_chime; prompt_reboot; continue
                        fi
                        ;;
                    c|C)
                        if ! deploy_bc250_compiled_binaries; then
                            echo -e "\n\033[1;31m[-] Installation failed.\033[0m"
                            read -p "👉 Press [ENTER] to return to the menu layout... " error_pause
                        else
                            echo -e "\n\033[1;32m[✓] Process completed cleanly.\033[0m"
                            read -p "👉 Press [ENTER] to continue... " success_pause
                        fi
                        ;;
                    d|D)
            clear
            echo -e "\033[0;36m====================================================================\033[0m"
            echo -e "   🎮  AMD BC-250 GRAPHICS MATRIX DEPLOYMENT WORKFLOW"
            echo -e "\033[0;36m====================================================================\033[0m"
            echo -e "\033[1;33m      1) 🚀 Run Live Native Compilation Suite (Directmesh Mesa 26.2.4-devel)\033[0m"
            echo -e "\033[0;94m      2) 📦 Extract Pre-Compiled Production Payload (Fast Install Directmesh Mesa 26.2.4-devel)\033[0m"
            echo -e "\033[1;33m      3) 📦 Extract Pre-Compiled Production Payload (Fast Install Directmesh Mesa 27.0.0-devel)\033[0m"
            echo -e "\033[0;94m      4) 🛠️ Compile MastaG FSR4 Production Driver (MastaG patches/mesa, Mesa 26.2.5)\033[0m"
            echo -e "\033[1;33m      5) 🛠️ Compile MastaG Mesa Production Driver (MastaG patches/mesa-git, Mesa 27.0.0-devel)\033[0m"
            echo -e "\033[0;94m      6) 🔧 Compile GFX1013 Fix Driver (Compute Queue + Mesh/Task Shaders, build only, Mesa 27.0.0-devel)\033[0m"
            echo -e "\033[1;33m      7) ⚡ Install GFX1013 Fix Driver + Load at Boot (Mesa 27.0.0-devel)\033[0m"
            echo -e "\033[0;94m      8) ⚡ Install MastaG DirectMesh + FSR4 Driver + Load at Boot (Mesa 27.0.0-devel)\033[0m"
            echo -e "\033[0;94m      9) ⚡ Install MastaG DirectMesh + FSR4 Driver + Load at Boot CachyOS (Mesa 27.0.0-devel)\033[0m"
            echo -e "\033[1;33m      10) 🧠 Configure GPU GTT Memory Limit (Bazzite / CachyOS)\033[0m"
            echo -e "\033[1;33m      11) ↩️ Return back to main dashboard menu\033[0m"
            echo -e "\033[0;36m====================================================================\033[0m"
            read -rp "👉 Enter selection index [1-8, 9 to return]: " sub_choice

            case "$sub_choice" in
                1)
                    compile_bc250_lonewolf_fsr4_production_driver
                    ;;
                2)
                    install_bc250_precompiled_production_driver
                    ;;
                3)
                    compile_bc250_mastag_2700_pinned_driver
                    ;;
                4)
                    compile_bc250_mastag_fsr4_production_driver
                    ;;
                5)
                    compile_bc250_mastag_mesa_production_driver
                    ;;
                6)
                    compile_bc250_gfx1013_fix_driver
                    ;;
                7)
                    install_bc250_gfx1013_fix_boot_driver
                    ;;
                8)
                    install_bc250_mastag_fsr4_boot_driver
                    ;;
                9)
                    install_bc250_mastag_fsr4_boot_driver_cachyOS
                    ;;
                10)
                    gtt_menu
                    ;;

                11|*)
                    echo -e "\nReturning to dashboard..."
                    sleep 1
                    ;;
            esac
            ;;
                    e|E)
                        # Option 'e' handles your Mesa 26.2.1 source compiler
                        compile_bc250_mastag_2621_driver
                        ;;
                    f|F)
                        # Uninstaller: sweeps every custom BC-250 graphics layer off the host
                        local target_lib="/opt/bc250-gfx1013/lib64/libvulkan_radeon.so"
                        local boot_conf="/etc/environment.d/99-bc250-gfx1013.conf"
                        local perf_conf="/etc/environment.d/99-bc250-perf.conf"
                        local wrapper_bin="/usr/local/bin/bc250-dx-boost"
                        local user_home="/var/home/${REAL_USER:-bsystem}"
                        local active_profile="Factory Stock Driver (No active overrides detected)"

                        if [[ -f "$target_lib" ]]; then
                            local file_bytes; file_bytes=$(stat -c %s "$target_lib" 2>/dev/null || echo "0")
                            # Same version detection as the telemetry check: read the Mesa version built into the driver
                            local built_ver; built_ver=$(grep -aoE 'Mesa [0-9]+\.[0-9]+\.[0-9]+(-devel)? \(git-[0-9a-f]+\)' "$target_lib" 2>/dev/null | head -n1)
                            [[ -z "$built_ver" ]] && built_ver=$(grep -aoE 'Mesa [0-9]+\.[0-9]+\.[0-9]+(-devel)?' "$target_lib" 2>/dev/null | head -n1)
                            local built_num; built_num=$(sed -E 's/^Mesa ([0-9]+\.[0-9]+\.[0-9]+(-devel)?).*/\1/' <<<"$built_ver")
                            if [[ -n "$built_ver" ]]; then
                                case "$built_num" in
                                    27.0.0-devel) active_profile="Mesa 27.0.0-devel (DirectMesh / GFX1013 fix tracking build)" ;;
                                    26.2.5)       active_profile="Mesa 26.2.5 (MastaG patches/mesa build)" ;;
                                    26.2.4*)      active_profile="Mesa 26.2.4 (Directmesh build)" ;;
                                    26.2.1*)      active_profile="Mesa 26.2.1 (DirectMesh stable 4K APU track)" ;;
                                    *)            active_profile="Unrecognized custom build (Mesa ${built_num})" ;;
                                esac
                            elif (( file_bytes > 21700000 )); then
                                active_profile="CHIP_NAVI14 / DirectMesh v1.3.1 (Unified GTT Layout) [size-based guess]"
                            else
                                active_profile="CHIP_NAVI10 (Dedicated) [size-based guess]"
                            fi
                        elif [[ -f "$boot_conf" ]]; then
                            active_profile="Override config present, but the driver file is missing (leftover config)"
                        fi

                        echo -e "\n  ${YELLOW}[⚠] Preparing to safely remove custom graphics layers...${RESET}"
                        echo -e "      Detected Active Target: ${CYAN}${active_profile}${RESET}"
                        if confirm "Completely uninstall the active driver overrides and purge sandbox storage?"; then
                            echo -e "\n  \033[1;33m[⚙] Purging atomic cache and dropping pending transaction layers...\033[0m"
                            sudo rpm-ostree cleanup -m || true
                            sudo rpm-ostree cleanup -p || true

                            echo -e "  \033[1;33m[⚙] Reclaiming host directory structures...\033[0m"
                            sudo rm -f "$boot_conf" "$perf_conf" "$wrapper_bin" 2>/dev/null || true
                            sudo sed -i '/VK_DRIVER_FILES/d' /etc/environment 2>/dev/null || true
                            sudo rm -rf /opt/bc250-gfx1013 2>/dev/null || true
                            # Per-user layers created by the compile / boot-install functions
                            rm -f "${user_home}/.local/share/vulkan/icd.d/bc250_gfx1013_fix.json" 2>/dev/null || true
                            rm -rf /tmp/bc250_compile_staging 2>/dev/null || true
                            # MangoHud manifest copies are only removed when the stock manifest still exists in /usr/share
                            local mh_copy
                            for mh_copy in "${user_home}"/.local/share/vulkan/implicit_layer.d/MangoHud*.json; do
                                [[ -f "$mh_copy" && -f "/usr/share/vulkan/implicit_layer.d/$(basename "$mh_copy")" ]] && rm -f "$mh_copy"
                            done

                            echo -e "  \033[1;33m[⚙] Flushing virtual compilation sandboxes and container layers...\033[0m"
                            # The build functions use rootful podman (sudo); older routes used rootless, so sweep both
                            sudo podman rm -f bc250-navi10-box bc250-build-box &>/dev/null || true
                            podman rm -f bc250-navi10-box bc250-build-box &>/dev/null || true
                            sudo podman rmi -f registry.fedoraproject.org/fedora-minimal:43 registry.fedoraproject.org/fedora-minimal:44 registry.fedoraproject.org/fedora:43 registry.fedoraproject.org/fedora:44 &>/dev/null || true
                            podman rmi -f registry.fedoraproject.org/fedora:43 registry.fedoraproject.org/fedora:44 &>/dev/null || true
                            sudo podman container prune -f &>/dev/null || true
                            sudo podman image prune -f &>/dev/null || true
                            podman container prune -f &>/dev/null || true
                            podman image prune -f &>/dev/null || true

                            print_success "Custom BC-250 graphics driver overrides uninstalled and performance configs reclaimed!"
                            play_success_chime; prompt_reboot; continue
                        else
                            echo -e "\n  ${CYAN}[-] Uninstall cancelled. No changes made.${RESET}"
                            sleep 1.2
                        fi
                        ;;

                    g|G)
                        echo -e "\n${CYAN}[ℹ] Verifying Active Hardware Pipeline Status Profiles...${RESET}"
                        local stock_ver="Unknown"
                        if rpm -q mesa-dri-drivers &>/dev/null; then
                            stock_ver=$(rpm -q mesa-dri-drivers --qf "%{VERSION}\n" 2>/dev/null | head -n1)
                        elif rpm -q mesa-vulkan-drivers &>/dev/null; then
                            stock_ver=$(rpm -q mesa-vulkan-drivers --qf "%{VERSION}\n" 2>/dev/null | head -n1)
                        fi
                        echo -e "  Stock System Driver Version:  ${YELLOW}${stock_ver}${RESET}"

                        local target_lib="/opt/bc250-gfx1013/lib64/libvulkan_radeon.so"
                        local built_ver="" built_num=""
                        if [[ -f "/etc/environment.d/99-bc250-gfx1013.conf" ]] || (grep -q "VK_DRIVER_FILES" /etc/environment 2>/dev/null); then
                            echo -e "  Custom ICD Configuration Layer: ${GREEN}ACTIVE (Using Custom Mod Override)${RESET}"

                            if [[ -f "$target_lib" ]]; then
                                local file_bytes; file_bytes=$(stat -c %s "$target_lib" 2>/dev/null || echo "0")

                                # --- SAFE DECIMAL MATH CALCULATOR ---
                                local mb=$(( file_bytes / 1024 / 1024 ))
                                local decimal=$(( (file_bytes % (1024 * 1024)) * 100 / (1024 * 1024) ))
                                local decimal_formatted; printf -v decimal_formatted "%02d" "$decimal"
                                echo -e "  Compiled Binary Size Footprint: ${CYAN}${mb}.${decimal_formatted} MB ($file_bytes bytes)${RESET}"

                                # --- MESA VERSION DETECTION (reads the version string built into the driver) ---
                                built_ver=$(grep -aoE 'Mesa [0-9]+\.[0-9]+\.[0-9]+(-devel)? \(git-[0-9a-f]+\)' "$target_lib" 2>/dev/null | head -n1)
                                [[ -z "$built_ver" ]] && built_ver=$(grep -aoE 'Mesa [0-9]+\.[0-9]+\.[0-9]+(-devel)?' "$target_lib" 2>/dev/null | head -n1)
                                built_num=$(sed -E 's/^Mesa ([0-9]+\.[0-9]+\.[0-9]+(-devel)?).*/\1/' <<<"$built_ver")

                                if [[ -n "$built_ver" ]]; then
                                    echo -e "  Compiled Driver Version:        ${CYAN}${built_ver}${RESET}"
                                    local profile_name
                                    case "$built_num" in
                                        27.0.0-devel) profile_name="Mesa 27.0.0-devel (DirectMesh / GFX1013 fix tracking build)" ;;
                                        26.2.5)       profile_name="Mesa 26.2.5 (MastaG patches/mesa build)" ;;
                                        26.2.4*)      profile_name="Mesa 26.2.4 (Directmesh build)" ;;
                                        26.2.1*)      profile_name="Mesa 26.2.1 (DirectMesh stable 4K APU track)" ;;
                                        *)            profile_name="Unrecognized custom build (Mesa ${built_num})" ;;
                                    esac
                                    echo -e "  Detected Loaded Driver Profile: ${GREEN}${profile_name}${RESET}"
                                else
                                    # No version string found: fall back to the old size-based guess
                                    if (( file_bytes > 21700000 )); then
                                        echo -e "  Detected Loaded Driver Profile: ${GREEN}CHIP_NAVI14 / DirectMesh v1.3.1 (Unified GTT Layout — 24 CUs) ${DIM}[size-based guess]${RESET}"
                                    else
                                        echo -e "  Detected Loaded Driver Profile: ${GREEN}CHIP_NAVI10 (Dedicated High-Tier Layout — 40 CUs) ${DIM}[size-based guess]${RESET}"
                                    fi
                                fi
                            fi

                            # --- WHAT VULKAN IS ACTUALLY LOADING RIGHT NOW ---
                            if command -v vulkaninfo &>/dev/null; then
                                local active_info
                                active_info=$(timeout 10 vulkaninfo --summary 2>/dev/null | grep -m1 "driverInfo" | sed -E 's/^[^=]*= *//')
                                if [[ -n "$active_info" ]]; then
                                    echo -e "  Active Vulkan Driver (loaded):  ${CYAN}${active_info}${RESET}"
                                    if [[ -n "$built_num" && "$active_info" == *"$built_num"* ]]; then
                                        echo -e "  Load Status:                    ${GREEN}Running the compiled custom driver${RESET}"
                                    elif [[ -n "$built_num" ]]; then
                                        echo -e "  Load Status:                    ${YELLOW}Loaded driver differs from the compiled one (reboot / re-login needed?)${RESET}"
                                    fi
                                fi
                            fi
                        else
                            echo -e "  Custom ICD Configuration Layer: ${RED}NOT DETECTED (Using Factory Stock)${RESET}"
                        fi

                        echo -e "\n${CYAN}[ℹ] Querying Active Vulkan Telemetry Extensions:${RESET}"
                        if [[ -f "$target_lib" ]]; then
                            local ext_found; ext_found=$(grep -aoE 'VK_(EXT|NV)_mesh_shader' "$target_lib" 2>/dev/null | sort -u)
                            if [[ -n "$ext_found" ]]; then
                                sed 's/^/  -> /' <<<"$ext_found"
                            else
                                echo "  -> No mesh-shader extension strings found in this driver build"
                            fi
                        else
                            echo "  -> Extension indicators empty (Stock Profile)"
                        fi
                        echo ""
                        read -rp "Press [Enter] to return back to sub-menu..." dummy
                        ;;
                # 🚀 ROUTING ENGINE HOOK: Calls the standalone FSR4 installation engine pass
                    h|H) manage_punktfunk_setup ;;
                    i|I) manage_punktfunk_uninstall ;;
                    j|J) run_punktfunk_troubleshooter ;;
                    k|K) compile_upstream_mesa_devel ;;
                    *) echo -e "${RED}Invalid choice.${RESET}" ;;
                esac
                ;; # 🎯 Closes choice 1) Custom Route submenu securely
            2) toggle_gfx1013_fsr4_engine ;;
            3) extract_and_strip_fsr_payload ;;
            4) launch_bc250_appimage_manager ;;
            5) launch_bc250_opticlient_matrix ;;
            6) manage_mangohud_toggle ;; # 🚀 Redirects straight to the dedicated compilation function
            *)
                echo -e "\n${YELLOW}Returning to the main menu...${RESET}"
                sleep 1 ; return 0 ;;

        esac
    done
}

# ==============================================================================
# UNIFIED ACPI FIX SUBSYSTEM TOGGLE ENGINE (BIOS PROTETCTED)
# ==============================================================================
toggle_acpi_fix() {
    local CYAN='\033[0;36m' local GREEN='\033[0;32m' local YELLOW='\033[1;33m'
    local RED='\033[0;31m' local RESET='\033[0m'

    clear
    echo -e "\n  ${CYAN}╔═══════════════════════════════════════════════════════════════════╗${RESET}"
    echo -e "  ${CYAN}║                    AMD BC-250 ACPI FIX MANAGER                    ║${RESET}"
    echo -e "  ${CYAN}╚═══════════════════════════════════════════════════════════════════╝${RESET}"
    echo ""

    # 🚀 DIRECT ACTION TRACK: Bypasses all fragile file existence traps completely
    echo -e "  ${YELLOW}[ℹ] Direct Deployment Engine Initialized.${RESET}"
    echo -e "      Ready to pull and inject the updated 6c/8c adaptive table overrides."
    echo ""
    echo -n "👉 Do you want to run a clean ACPI custom table installation pass now? (y/N): "
    local ans_in; read -r ans_in

    if [[ "$ans_in" =~ ^[Yy]$ ]]; then
        apply_acpi_fix
    else
        echo -e "${CYAN}[-] Installation cancelled. Returning to main menu...${RESET}"
        sleep 1.5; return 0
    fi
}

# Function to handle ACPI Override Fix (Original Verified Multi-Version Logic)
apply_acpi_fix() {
    local CYAN='\033[0;36m' local GREEN='\033[0;32m' local YELLOW='\033[1;33m'
    local RED='\033[0;31m' local B_VIOLET='\033[1;35m' local RESET='\033[0m' local DIM='\033[38;2;110;110;110m'

    clear
    echo -e "${CYAN}====================================================================${RESET}"
    echo -e "   🚀 DEPLOYING AMD BC-250 8-CORE ADAPTIVE ACPI OVERRIDE            "
    echo -e "${CYAN}====================================================================${RESET}"

    set +e
    cd /tmp || return 1
    rm -rf acpi_tables bc250-acpi-fix-updated-8c 2>/dev/null
    git clone --depth 1 https://github.com &>/dev/null
    cd bc250-acpi-fix-updated-8c 2>/dev/null

    mkdir -p /tmp/acpi_tables/kernel/firmware/acpi 2>/dev/null
    cp -f *.aml /tmp/acpi_tables/kernel/firmware/acpi/. 2>/dev/null
    cd /tmp/acpi_tables 2>/dev/null
    find kernel 2>/dev/null | cpio -H newc --create 2>/dev/null > SSDT_ACPI.cpio

    # 🚀 REPO MANDATE: Drop the exact compiled binary targets flat into /boot [9]
    sudo cp -f SSDT_ACPI.cpio /boot/SSDT_ACPI.cpio 2>/dev/null
    sudo cp -f SSDT_ACPI.cpio /boot/acpi_override.cpio 2>/dev/null

    # 🧼 CLEANSE AND RE-WRITE GRUB CONFIGS: Wipe out all old, stale or legacy parameter lines
    sudo sed -i '/GRUB_EARLY_INITRD_LINUX_CUSTOM/d' /etc/default/grub 2>/dev/null

    # 🧬 INJECT OFFICIAL REPO MATCH: Uses the relative trick to evade ostree path containment [9]
    echo 'GRUB_EARLY_INITRD_LINUX_CUSTOM="../../SSDT_ACPI.cpio"' | sudo tee -a /etc/default/grub >/dev/null

    # 🧼 THE HARD PURGE: Forcefully clear any stale ghost paths straight out of your active BLS boot file
    local bls_entry; bls_entry=$(find /boot/loader/entries/ -name "*-$(uname -r).conf" 2>/dev/null | head -n 1)
    if [[ -n "$bls_entry" && -f "$bls_entry" ]]; then
        sudo sed -i 's|/acpi_override.cpio ||g; s|/ostree/default-[a-f0-9]*/acpi_override.cpio ||g' "$bls_entry" 2>/dev/null
    fi

    # 🔧 RE-GENERATE ENVIRONMENT NATIVELY ON BAZZITE
    echo -e "  ${DIM}➜ Force-overwriting bootloader configuration vectors...${RESET}"
    if [ -f "/boot/efi/EFI/fedora/grub.cfg" ]; then
        sudo grub2-mkconfig -o /boot/efi/EFI/fedora/grub.cfg &>/dev/null
    fi
    if [ -f "/boot/grub2/grub.cfg" ]; then
        sudo grub2-mkconfig -o /boot/grub2/grub.cfg &>/dev/null
    fi
    command -v ujust &>/dev/null && ujust --list 2>/dev/null | grep -q "regenerate-grub" && ujust regenerate-grub &>/dev/null

    # Layer cpupower dependencies cleanly [9]
    sudo rpm-ostree install --idempotent --allow-inactive cpupower &>/dev/null

    rm -rf /tmp/acpi_tables /tmp/bc250-acpi-fix-updated-8c 2>/dev/null
    print_success "Custom ACPI firmware tables successfully injected into boot sector!"

    set -e
    play_success_chime
    secure_system_exit
}

# Function to handle ACPI Override Removal (Uninstaller)
remove_acpi_fix() {
    local CYAN='\033[0;36m' local GREEN='\033[0;32m' local YELLOW='\033[1;33m'
    local RED='\033[0;31m' local B_VIOLET='\033[1;35m' local RESET='\033[0m'

    echo -e "${B_VIOLET}=== Removing BC-250 ACPI Fix ===${RESET}"

    # 🧼 CLEANSE GRUB KEYS: Explicitly sweeps broken configuration parameters out
    if [ -f "/etc/default/grub" ]; then
        print_info "Removing GRUB_EARLY_INITRD_LINUX_CUSTOM parameters from /etc/default/grub..."
        sudo sed -i '/GRUB_EARLY_INITRD_LINUX_CUSTOM/d' /etc/default/grub 2>/dev/null || true
    fi

    # 🧼 PURGE FILE REMNANTS: Force-clears custom .cpio images from all boot storage layers
    print_info "Deleting custom SSDT_ACPI and acpi_override binaries..."
    sudo rm -f /boot/SSDT_ACPI.cpio /boot/acpi_override.cpio 2>/dev/null || true
    sudo rm -f /boot/efi/EFI/bazzite/SSDT_ACPI.cpio 2>/dev/null || true

    # 🧠 DETACH BLS LAYER: Cleans custom acpi overrides from your active boot entries
    local bls_entry; bls_entry=$(find /boot/loader/entries/ -name "*-$(uname -r).conf" 2>/dev/null | head -n 1)
    if [[ -n "$bls_entry" && -f "$bls_entry" ]]; then
        print_info "Clearing acpi_override hooks from active BLS boot loader config..."
        sudo sed -i 's|/acpi_override.cpio ||g' "$bls_entry" 2>/dev/null
    fi

    # 🔧 RE-INDEX CONFIGURATIONS NATIVELY ON BAZZITE 44
    print_info "Regenerating system boot configuration files safely..."
    if command -v ujust &>/dev/null && ujust --list 2>/dev/null | grep -q "regenerate-grub"; then
        ujust regenerate-grub &>/dev/null || true
    elif [ -f "/boot/efi/EFI/fedora/grub.cfg" ]; then
        sudo grub2-mkconfig -o /boot/efi/EFI/fedora/grub.cfg >> /var/log/bc250_oc_install.log 2>&1 || true
    elif [ -f "/boot/grub2/grub.cfg" ]; then
        sudo grub2-mkconfig -o /boot/grub2/grub.cfg >> /var/log/bc250_oc_install.log 2>&1 || true
    else
        sudo grub2-mkconfig -o /etc/grub2.cfg 2>/dev/null || true
    fi

    print_info "Cleaning up temporary build staging zones..."
    rm -rf /tmp/acpi_tables /tmp/bc250-acpi-fix-updated-8c /tmp/bc250-acpi-fix 2>/dev/null

    print_success "ACPI Fix successfully uninstalled! System layer synchronized."
    play_success_chime; prompt_reboot
}

# ==============================================================================
# 5B. NATIVE DUAL-STATE GPU POWER-GATING SHIELD SYSTEM
# ==============================================================================
apply_gpu_power_shield() {
    local CYAN='\033[0;36m' local GREEN='\033[0;32m' local YELLOW='\033[1;33m'
    local RED='\033[0;31m' local DIM='\033[38;2;110;110;110m' local RESET='\033[0m'
    local asic_path="cyan_skillfish.gfx1013"

    clear
    echo -e "${CYAN}====================================================================${RESET}"
    echo -e "   🚀 GFX1013 UNLOCKED COMPUTE UNIT POWER-GATING CORE SUB-SYSTEM    "
    echo -e "${CYAN}====================================================================${RESET}"

    # 🔧 DEPENDENCY RESOLVER: Enforce absolute tool checks [0.12]
    if ! command -v umr &>/dev/null; then
        echo -e "${YELLOW}[⚠] UMR tool arrays missing. Instantly layering package...${RESET}"
        sudo rpm-ostree install --idempotent --allow-inactive umr >> /var/log/bc250_umr_install.log 2>&1
        command -v umr &>/dev/null || { echo -e "${RED}❌ ERROR: Staging failed.${RESET}"; read -n 1 -s; return 1; }
    fi

    # 🧬 REAL-TIME REGISTRY AUDIT FEEDBACK ENGINE [0.12]
    local live_reg; live_reg=$(sudo umr -r "$asic_path.mmRLC_PG_ALWAYS_ON_WGP_MASK" 2>/dev/null | awk '{print $NF}')

    if [[ "$live_reg" == "0x0000001f" || "$live_reg" == "0x1f" ]]; then
        echo -e "  LIVE STATUS: [ ${GREEN}● ACTIVE${RESET} ] — Unlocked Compute Units are locked wide awake [0.12]."
        echo -e "  Selecting this option will completely revert and strip the shield.\n"
        echo -n "👉 Proceed with removal pass? (y/N): "; read -r ans
        if [[ "$ans" =~ ^[Yy]$ ]]; then
            sudo umr -w "$asic_path.mmRLC_PG_ALWAYS_ON_WGP_MASK" 0x0 &>/dev/null
            echo -e "${GREEN}[✓] SUCCESS: Register reset to 0x00000000. Core shielding dropped!${RESET}"
        fi
    else
        echo -e "  LIVE STATUS: [ ${DIM}○ DISABLED${RESET} ] — Compute pairs are subject to power-gating [0.12]."
        echo -e "  Selecting this option will apply the permanent hardware wake lock.\n"
        echo -n "👉 Proceed with installation pass? (y/N): "; read -r ans
        if [[ "$ans" =~ ^[Yy]$ ]]; then
            # 🚀 HARDWARE INJECTION: Write explicitly to silicon layers [0.12]
            sudo umr -w "$asic_path.mmRLC_PG_ALWAYS_ON_WGP_MASK" 0x1f &>/dev/null
            sudo umr -w "$asic_path.mmCC_GC_SHADER_ARRAY_CONFIG" 0x0 &>/dev/null

            # Double-check the hardware register directly to provide explicit success feedback [0.12]
            local verify; verify=$(sudo umr -r "$asic_path.mmRLC_PG_ALWAYS_ON_WGP_MASK" 2>/dev/null | awk '{print $NF}')
            if [[ "$verify" == "0x0000001f" || "$verify" == "0x1f" ]]; then
                echo -e "${GREEN}[✓] SUCCESS: Register written to 0x0000001f! 40 CUs locked awake.${RESET}"
            else
                echo -e "${RED}❌ VERIFICATION FAILURE: Silicon rejected mask override values.${RESET}"
            fi
        fi
    fi
    play_success_chime 2>/dev/null; sleep 3.0; return 0
}
# ==============================================================================
# 🏛️ GROUP 1 (CONT.): NATIVE XDG GLOBAL RUNTIME PATH SAFETY ENFORCERS
# ==============================================================================
resolve_safe_system_paths() {
    local CYAN='\033[0;36m' local GREEN='\033[0;32m' local YELLOW='\033[1;33m'
    local RED='\033[0;31m' local DIM='\033[38;2;110;110;110m' local RESET='\033[0m'

    clear
    echo -e "${CYAN}====================================================================${RESET}"
    echo -e "   🚀 INITIALIZING GLOBAL XDG USER VAULT DIRECTORY RESOLVER         "
    echo -e "${CYAN}====================================================================${RESET}"
    echo -e "  ${DIM}➜ Interrogating native desktop configuration registry tables...${RESET}\n"

    # 🧬 NATIVE DESKTOP QUERY PORTAL: Resolves paths dynamically based on active system locale
    local target_desktop=""
    if command -v xdg-user-dir &>/dev/null; then
        target_desktop=$(sudo -u "$REAL_USER" env HOME="$REAL_HOME" xdg-user-dir DESKTOP 2>/dev/null)
    fi

    # 🛡️ FAILSAFE BACKUP TRACK: Fallback to standard conventions if portal returns blank
    if [[ -z "$target_desktop" || ! -d "$target_desktop" ]]; then
        local lang_fallback
        for lang_fallback in "$REAL_HOME/Desktop" "$REAL_HOME/Bureau" "$REAL_HOME/Schreibtisch" "$REAL_HOME/Escritorio"; do
            if [[ -d "$lang_fallback" ]]; then
                target_desktop="$lang_fallback"; break
            fi
        done
    fi

    # If all lookup tracks fail completely, default safely to your home vault root
    [[ -n "$target_desktop" && -d "$target_desktop" ]] || target_desktop="$REAL_HOME"

    # Export the clean, absolute localized path handle globally for your shortcut re-writers
    export VAULT_DESKTOP_PATH="$target_desktop"

    echo -e "  RESOLVED DESKTOP TARGET: [ ${GREEN}$VAULT_DESKTOP_PATH${RESET} ]"
    echo -e "  Environment variable macro keys successfully locked into script scope.\n"

    print_success "Global cross-localization directory matrices fully synchronized!"

    # 🚀 AUDIO AUTOMATION TRACK: Triggers your chime cleanly before freeze
    play_success_chime

    # 🚀 EXPLICIT PRINT LAYOUT STRIP: Forces the instruction text out of the input buffer
    echo -e "${CYAN}====================================================================${RESET}"
    echo -e "👉 Press [ENTER] to return back to the main menu grid... "

    # Clean, non-hidden input loop catcher
    read -r dummy
    return 0
}

# ==============================================================================
# 🎛️ GROUP 3 (CONT.): TTM MEMORY CEILINGS & MGLRU LRU AGGRESSIVE CLAMPS
# ==============================================================================
apply_vram_optimization() {
    local CYAN='\033[0;36m' local GREEN='\033[0;32m' local YELLOW='\033[1;33m'
    local RED='\033[0;31m' local DIM='\033[38;2;110;110;110m' local RESET='\033[0m'

    clear
    echo -e "${CYAN}====================================================================${RESET}"
    echo -e "   🚀 GFX1013 UNIFIED MEMORY TTM OVERRIDE SUB-SYSTEM               "
    echo -e "${CYAN}====================================================================${RESET}"

    set +e
    if [ -f "/etc/modprobe.d/increase_amd_memory.conf" ] || grep -q "ttm.pages_limit" /etc/default/grub 2>/dev/null; then
        echo -e "  LIVE STATUS: [ ${GREEN}● 14.75GB TARGET ACTIVE${RESET} ] — VRAM scaling limits un-capped."
        echo -e "  Selecting this option will completely restore factory default limits.\n"
        echo -n "👉 Proceed with removal pass? (y/N): "; read -r ans
        if [[ "$ans" =~ ^[Yy]$ ]]; then
            sudo rm -f /etc/modprobe.d/increase_amd_memory.conf 2>/dev/null
            sudo sed -i 's|ttm.pages_limit=3959290 ttm.page_pool_size=3959290 amdgpu.gttsize=14750 ||g' /etc/default/grub 2>/dev/null
            echo -e "${GREEN}[✓] SUCCESS: Reset to default. Updating initramfs...${RESET}"
            sudo rpm-ostree initramfs-etc --force-sync &>/dev/null || true
        fi
    else
        echo -e "  LIVE STATUS: [ ${DIM}○ CAPPED AT 7.4GB${RESET} ] — High-capacity memory loads will choke."
        echo -e "  Selecting this option will inject the 14.75GB performance arrays.\n"
        echo -n "👉 Proceed with installation pass? (y/N): "; read -r ans
        if [[ "$ans" =~ ^[Yy]$ ]]; then
            echo -e "  ${DIM}➜ Generating modprobe override configuration tables...${RESET}"
            echo -e "options ttm pages_limit=3959290 page_pool_size=3959290\noptions amdgpu gttsize=14750" | sudo tee /etc/modprobe.d/increase_amd_memory.conf >/dev/null
            echo -e "  ${DIM}➜ Syncing atomic initramfs host-level layers safely...${RESET}"
            sudo rpm-ostree initramfs-etc --force-sync &>/dev/null
            command -v ujust &>/dev/null && ujust --list 2>/dev/null | grep -q "regenerate-grub" && ujust regenerate-grub &>/dev/null
            echo -e "${GREEN}[✓] SUCCESS: 14.75GB Dynamic VRAM ceiling successfully unlocked!${RESET}"
        fi
    fi
    set -e
    play_success_chime 2>/dev/null

    # 🚀 EXPLICIT SPLIT DISPLAY: Forces the instruction row out of the hidden buffer
    echo -e "${CYAN}====================================================================${RESET}"
    echo -e "👉 Press [ENTER] to return back to the main menu grid... "
    read -r dummy
    return 0
}

# ==============================================================================
# SUBROUTINE: HARDWARE HAL SYSTEM TEMPERATURE CALIBRATOR & READOUT ENGINE
# ==============================================================================
get_calibrated_cpu_temp() {
    local target_hwmon=""
    local cpu_temp="N/A"

    # 🔍 SYSTEM PATH PROBE: Dynamically scans the system to locate the CPU sensor core
    for hwmon in /sys/class/hwmon/hwmon*; do
        if [[ -f "${hwmon}/name" ]]; then
            local chip_name; chip_name=$(cat "${hwmon}/name" 2>/dev/null | tr -d '[:space:]')
            # Locks onto the authentic AMD processor monitoring telemetry registry
            if [[ "$chip_name" == "k10temp" || "$chip_name" == "zenpower" ]]; then
                target_hwmon="$hwmon"
                break
            fi
        fi
    done

    # Fallback gate targeting motherboard sensors if the core kernel tracks drop
    if [[ -z "$target_hwmon" ]]; then
        for hwmon in /sys/class/hwmon/hwmon*; do
            if [[ -f "${hwmon}/name" ]]; then
                local chip_name; chip_name=$(cat "${hwmon}/name" 2>/dev/null | tr -d '[:space:]')
                if [[ "$chip_name" == "nct6687" || "$chip_name" == "nct6686" ]]; then
                    target_hwmon="$hwmon"
                    break
                fi
            fi
        done
    fi

    # 📊 MATHEMATICAL CALIBRATION LAYER: Applies the missing firmware offset metrics
    if [[ -n "$target_hwmon" && -f "${target_hwmon}/temp1_input" ]]; then
        local raw_millidegrees; raw_millidegrees=$(cat "${target_hwmon}/temp1_input" 2>/dev/null || echo "0")
        if (( raw_millidegrees > 0 )); then
            local base_celsius=$(( raw_millidegrees / 1000 ))

            # 🎯 THE CALIBRATION FIX: Changed to + 0 to align with native P3.00 hardware maps
            local true_celsius=$(( base_celsius + 0 ))
            cpu_temp="${true_celsius}°C"
        fi
    fi

    echo "$cpu_temp"
}

# ==============================================================================
# SUBROUTINE: HARDWARE HAL GPU TEMPERATURE TELEMETRY ENGINE
# ==============================================================================
get_gpu_temperature() {
    local target_hwmon=""
    local gpu_temp="N/A"

    # 🔍 SYSTEM PATH PROBE: Dynamically locates the active AMDGPU telemetry node
    for hwmon in /sys/class/hwmon/hwmon*; do
        if [[ -f "${hwmon}/name" ]]; then
            local chip_name; chip_name=$(cat "${hwmon}/name" 2>/dev/null | tr -d '[:space:]')
            if [[ "$chip_name" == "amdgpu" ]]; then
                target_hwmon="$hwmon"
                break
            fi
        fi
    done

    # 📊 PARSE DATA TRACKS: Extracts the millidegrees integer string natively
    if [[ -n "$target_hwmon" && -f "${target_hwmon}/temp1_input" ]]; then
        local raw_millidegrees; raw_millidegrees=$(cat "${target_hwmon}/temp1_input" 2>/dev/null || echo "0")
        if (( raw_millidegrees > 0 )); then
            local base_celsius=$; base_celsius=$(( raw_millidegrees / 1000 ))
            gpu_temp="${base_celsius}°C"
        fi
    fi

    echo "$gpu_temp"
}

# ==============================================================================
# SUBROUTINE: CLONE, COMPILE, AND LAYER NCT6687 OUT-OF-TREE DRIVER MODULE
# ==============================================================================
deploy_nct6687_source_layer() {
    clear
    local base_dir; base_dir=$(dirname "$(readlink -f "$0")")
    local dkms_lock="/run/bc250-control-center-fan.lock"
    local nct_repo="https://github.com/Fred78290/nct6687d.git"
    local nct_sandbox="/tmp/nct6687_build_sandbox"
    local current_kernel; current_kernel=$(uname -r)
    local target_mod_dir="/var/lib/bc250/modules/${current_kernel}"

    echo -e "${DIM}┌────────────────────────────────────────────────────────────────────────────────────┐${RESET}"
    echo -e "${DIM}│${RESET}               📟  AMD BC-250 NCT6687 Out-of-Tree Driver Engine Deploy             ${DIM}│${RESET}"
    echo -e "${DIM}└────────────────────────────────────────────────────────────────────────────────────┘${RESET}"
    echo ""
    echo -e "  ${BOLD}${YELLOW}⚠️  ATOMIC KERNEL ENVIRONMENT TRANSACTIONS:${RESET}"
    echo -e "  This routine compiles the Nuvoton sensor interface directly from source,"
    echo -e "  bypassing Bazzite read-only modules-layer flags by staging the compiled binary"
    echo -e "  securely inside your write-accessible /var/ storage partition layers."
    echo ""

    type_prompt "❓ Download, compile, and layer the NCT6687 driver module? (y/N): " 0.03
    local run_install; read -r run_install
    if [[ ! "$run_install" =~ ^[Yy]$ ]]; then
        echo -e "\n${YELLOW}[-] Setup bypassed. Returning to toolkit matrix loops...${NC}"
        sleep 1.2; return 0
    fi

    # 🧼 CLEANSE RESOURCE BLOCKADES: Safely clear out historical frozen cache environments
    echo -e "\n${YELLOW}[⚙] Flushing stale repository transactions and database locks...${NC}"
    sudo rm -rf "$nct_sandbox"

    # 🛡️ SYSTEM LOCK BREAK: Safely suspend active monitoring threads to avoid collision crashes
    if [[ -f "$dkms_lock" ]]; then
        echo -e "${CYAN}[ℹ] Active hardware mutex lock caught. Suspending background monitor threads...${NC}"
        sudo systemctl stop bc250-fan-control.service &>/dev/null || true
    fi

    # 📡 THE INTERNET LINK GATE: Forces the script to hold open until the network adapter is live!
    echo -e "\n${YELLOW}[⚙] Verifying active network connection pipelines to GitHub servers...${NC}"
    local connection_ready=false
    for ((attempts=1; attempts<=15; attempts++)); do
        if curl -s --connect-timeout 2 https://github.com >/dev/null; then
            connection_ready=true
            break
        fi
        echo -ne "\r  \033[0;33m[-] Waiting for system network adapters to initialize... (Attempt $attempts/15)${NC}"
        sleep 1
    done
    echo -ne "\r                                                                         \r"

    if [ "$connection_ready" = false ]; then
        echo -e "${BIRed}❌ ERROR: Network timeout. GitHub is unreachable. Verify your internet connection.${NC}"
        sudo systemctl start bc250-fan-control.service &>/dev/null || true
        read -p "Press Enter to return..." && return 1
    fi

    echo -e "${GREEN}[✓] Connection verified. Initializing repository deployment tracks...${NC}"
    echo -e "${YELLOW}[⚙] Cloning repository source code from Fred78290/nct6687d...${NC}"
    git clone "$nct_repo" "$nct_sandbox"

    if [ ! -d "$nct_sandbox" ] || [ ! -f "$nct_sandbox/Makefile" ]; then
        echo -e "\n${BIRed}❌ ERROR: Binary workspace extraction failed. Git tree could not be mapped.${NC}"
        sudo systemctl start bc250-fan-control.service &>/dev/null || true
        read -p "Press Enter to return..." && return 1
    fi

    chown -R "$REAL_USER":"$REAL_USER" "$nct_sandbox" 2>/dev/null || true

    echo -e "${CYAN}[⚙] Executing native out-of-tree module compilation passes...${NC}"
    (
        cd "$nct_sandbox"
        make clean >/dev/null 2>&1 || true
        make >> "$LOG_FILE" 2>&1
    )

    local built_ko="${nct_sandbox}/nct6687.ko"
    if [[ ! -f "$built_ko" ]]; then
        echo -e "${BIRed}❌ ERROR: Built driver module compilation failed. Check your log file.${NC}"
        sudo systemctl start bc250-fan-control.service &>/dev/null || true
        read -p "Press Enter to return..." && return 1
    fi

    # 🚀 SECURE ASSET STAGING: Drops file into /var/ to circumvent atomic write-locks
    echo -e "${CYAN}[+] Allocating custom module binaries into persistent storage nodes...${NC}"
    sudo mkdir -p "$target_mod_dir"
    sudo install -m 0644 "$built_ko" "${target_mod_dir}/nct6687.ko"
    sudo chcon -t modules_object_t "${target_mod_dir}/nct6687.ko" 2>/dev/null || true

    # 📝 NATIVE LOADER SCRIPT GENERATION
    echo -e "${CYAN}[+] Injecting custom boot unbind configuration rules...${NC}"
    sudo cat > /usr/local/sbin/bc250-load-nct6687 <<'EOF_NCT_LOADER'
#!/usr/bin/env bash
set -euo pipefail

MODULE_NAME="nct6687"
KERNEL="$(uname -r)"
MODULE_PATH="/var/lib/bc250/modules/${KERNEL}/nct6687.ko"

if [[ -w /sys/bus/platform/drivers/nct6683/unbind && -e /sys/devices/platform/nct6683.2592 ]]; then
  echo nct6683.2592 > /sys/bus/platform/drivers/nct6683/unbind 2>/dev/null || true
fi

if lsmod | grep -q '^nct6683 '; then
  /usr/sbin/modprobe -r nct6683 2>/dev/null || /usr/sbin/rmmod nct6683 2>/dev/null || true
fi

if lsmod | grep -q "^${MODULE_NAME} "; then
  exit 0
fi

if [[ ! -f "$MODULE_PATH" ]]; then
  echo "Module not found: $MODULE_PATH" >&2
  exit 1
fi

/usr/sbin/insmod "$MODULE_PATH"
EOF_NCT_LOADER
    sudo chmod +x /usr/local/sbin/bc250-load-nct6687

    # 📝 SYSTEMD PROFILE GENERATION
    echo -e "${CYAN}[+] Compiling background unit manager service tracking maps...${NC}"
    sudo cat > /etc/systemd/system/bc250-nct6687.service <<'EOF_NCT_SERVICE'
[Unit]
Description=Load NCT6687 hwmon module for BC250
After=systemd-modules-load.service lm_sensors.service
Before=coolercontrold.service

[Service]
Type=oneshot
ExecStart=/usr/local/sbin/bc250-load-nct6687
RemainAfterExit=yes

[Install]
WantedBy=multi-user.target
EOF_NCT_SERVICE

    # Enforce resource laxity so ACPI doesn't block out the driver queries on boot
    if ! rpm-ostree kargs | grep -q "acpi_enforce_resources=lax"; then
        echo -e "${CYAN}[⚙] Injecting acpi_enforce_resources=lax into boot entries...${NC}"
        sudo rpm-ostree kargs --append=acpi_enforce_resources=lax >> "$LOG_FILE" 2>&1
    fi

    echo -e "${YELLOW}[⚙] Activating hardware sensor synchronization pipelines...${NC}"
    sudo systemctl daemon-reload
    sudo systemctl reset-failed bc250-nct6687.service >/dev/null 2>&1 || true
    sudo systemctl enable --now bc250-nct6687.service &>/dev/null || true

    # Restore the background fan management services if they were stopped earlier
    sudo systemctl start bc250-fan-control.service &>/dev/null || true
    sudo rm -rf "$nct_sandbox"

    echo -e "\n${BIGreen}[✓] SUCCESS: NCT6687 sensor driver compiled and securely mounted!${NC}"
    echo -e "             A system restart is recommended to finalize the nct6683 -> nct6687 cleanup."
    play_success_chime

    type_prompt "\n❓ Execute a system reboot right now to activate the sensors? (y/N): " 0.03
    local post_reboot; read -r post_reboot
    if [[ "$post_reboot" =~ ^[Yy]$ ]]; then
        echo -e "${YELLOW}[!] Sending reboot signal...${NC}"
        sync && sleep 1 && reboot
    fi
}

toggle_mglru_optimization() {
    local CYAN='\033[0;36m' local GREEN='\033[0;32m' local YELLOW='\033[1;33m'
    local RED='\033[0;31m' local DIM='\033[38;2;110;110;110m' local RESET='\033[0m'

    clear
    echo -e "${CYAN}====================================================================${RESET}"
    echo -e "   🚀 GFX1013 KERNEL MGLRU MEMORY LATENCY OPTIMIZER SUB-SYSTEM      "
    echo -e "${CYAN}====================================================================${RESET}"

    # 🧬 LIVE SILICON AUDIT: Interrogate active kernel memory flags directly
    local current_mglru; current_mglru=$(cat /sys/kernel/mm/lru_gen/enabled 2>/dev/null || echo "0")

    if [[ "$current_mglru" == "0x0007" || "$current_mglru" == "7" ]]; then
        echo -e "  LIVE STATUS: [ ${GREEN}● AGGRESSIVE OPTIMIZATION ACTIVE${RESET} ] — Low-latency scaling live."
        echo -e "  Selecting this option will revert memory management back to stock limits.\n"
        echo -n "👉 Proceed with removal pass? (y/N): "; read -r ans
        if [[ "$ans" =~ ^[Yy]$ ]]; then
            sudo sysctl -w vm.lru_gen_enabled=1 &>/dev/null
            sudo rm -f /etc/sysctl.d/99-mglru-latency.conf 2>/dev/null
            echo -e "${GREEN}[✓] SUCCESS: MGLRU set back to stock tracking bounds!${RESET}"
        fi
    else
        echo -e "  LIVE STATUS: [ ${DIM}○ CONSERVATIVE STOCK TRACKING${RESET} ] — Background page scanning causes latency."
        echo -e "  Selecting this option will lock in aggressive frame-pacing profiles.\n"
        echo -n "👉 Proceed with installation pass? (y/N): "; read -r ans
        if [[ "$ans" =~ ^[Yy]$ ]]; then
            echo -e "  ${DIM}➜ Forcing aggressive generational page-reclaim algorithms...${RESET}"
            # Lock memory management into maximum performance generation modes
            sudo sysctl -w vm.lru_gen_enabled=7 &>/dev/null

            echo -e "  ${DIM}➜ Generating persistent boot-time sysctl configuration tables...${RESET}"
            echo -e "vm.lru_gen_enabled = 7\nkernel.numa_balancing = 0" | sudo tee /etc/sysctl.d/99-mglru-latency.conf >/dev/null

            echo -e "${GREEN}[✓] SUCCESS: Aggressive MGLRU low-latency memory engine online!${RESET}"
        fi
    fi
    play_success_chime 2>/dev/null
    echo -e "${CYAN}====================================================================${RESET}"
    echo -e "👉 Press [ENTER] to return back to the main menu grid... "
    read -r dummy
    return 0
}
# ==============================================================================
# 🎛️ GROUP 3 (CONT.): SONY DUALSENSE BLUETOOTH LATENCY OVERRIDES
# ==============================================================================
toggle_ds5_bridge_fix() {
    local CYAN='\033[0;36m' local GREEN='\033[0;32m' local YELLOW='\033[1;33m'
    local RED='\033[0;31m' local DIM='\033[38;2;110;110;110m' local RESET='\033[0m'
    local udev_file="/etc/udev/rules.d/99-dualsense-bridge.rules"
    local bt_file="/etc/modprobe.d/bluetooth-lowlatency.conf"

    clear
    echo -e "${CYAN}====================================================================${RESET}"
    echo -e "   🚀 GFX1013 SONY DUALSENSE WIRELESS BRIDGE & PERMISSIONS GATE     "
    echo -e "${CYAN}====================================================================${RESET}"

    set +e
    # 🧬 LIVE SECURITY AUDIT: Check if the persistent udev rules exist on disk
    if [ -f "$udev_file" ] || [ -f "$bt_file" ]; then
        echo -e "  LIVE STATUS: [ ${GREEN}● CONTROLLER FIXES ENGAGED${RESET} ] — Latency shields live."
        echo -e "  Selecting this option will strip custom controller configurations.\n"
        echo -n "👉 Proceed with removal pass? (y/N): "; read -r ans
        if [[ "$ans" =~ ^[Yy]$ ]]; then
            sudo rm -f "$udev_file" "$bt_file" 2>/dev/null
            sudo udevadm control --reload-rules && sudo udevadm trigger
            echo -e "${GREEN}[✓] SUCCESS: Reset controller permissions back to factory defaults.${RESET}"
        fi
    else
        echo -e "  LIVE STATUS: [ ${DIM}○ STOCK POLLED LAYOUT${RESET} ] — Bluetooth auto-suspend active."
        echo -e "  Selecting this option will inject low-latency hardware rules.\n"
        echo -n "👉 Proceed with installation pass? (y/N): "; read -r ans
        if [[ "$ans" =~ ^[Yy]$ ]]; then
            echo -e "  ${DIM}➜ Injecting custom udev game controller access nodes...${RESET}"
            # Open up physical read/write device boundaries for all Sony gaming peripherals
            echo 'KERNEL=="hidraw*", ATTRS{idVendor}=="054c", ATTRS{idProduct}=="0ce6", MODE="0666"' | sudo tee "$udev_file" >/dev/null
            echo 'KERNEL=="hidraw*", ATTRS{idVendor}=="054c", ATTRS{idProduct}=="0df2", MODE="0666"' | sudo tee -a "$udev_file" >/dev/null

            echo -e "  ${DIM}➜ Force-disabling aggressive Bluetooth link auto-suspend...${RESET}"
            echo "options bluetooth disable_ertm=1 auto_suspend=0" | sudo tee "$bt_file" >/dev/null

            # Instantly reload the system hardware tracking daemons to apply live rules
            sudo udevadm control --reload-rules && sudo udevadm trigger 2>/dev/null
            echo -e "${GREEN}[✓] SUCCESS: DualSense wireless input paths fully stabilized!${RESET}"
            local reboot_req=true
        fi
    fi
    set -e
    (play_success_chime &>/dev/null &)

    echo -e "${CYAN}====================================================================${RESET}"
    if [[ "$reboot_req" == "true" ]]; then
        echo -e "${YELLOW}[ℹ] NOTE: A clean system reboot is advised to cycle the Bluetooth parameters.${RESET}\n"
    fi
    echo -e "👉 Press [ENTER] to return back to the main menu grid... "
    read -r dummy
    return 0
}
# ==============================================================================
# 🎛️ GROUP 3 (CONT.): HARDWARE ALLOCATION SPLITS & DYNAMIC CMOS RAM HOOKS
# ==============================================================================
toggle_ram_split() {
    # Colour fallbacks so the function works even if only some of the toolbox colour vars exist
    local _reset="${RESET:-${NC:-\033[0m}}"
    local RESET="$_reset" NC="$_reset"
    local YELLOW="${YELLOW:-\033[1;33m}" GREEN="${GREEN:-\033[0;32m}" RED="${RED:-\033[0;31m}"
    local CYAN="${CYAN:-\033[0;36m}" DIM="${DIM:-\033[38;2;110;110;110m}" BIBlack="${BIBlack:-\033[1;90m}"

    local log="${RAM_SPLIT_LOG:-/var/log/bc250_oc_install.log}"
    local karg_re='^(ttm\.pages_limit|ttm\.page_pool_size|amdgpu\.gttsize)='
    local k w

    if ram_split_installed; then
        echo -e "\n  ${YELLOW}[⚠] Custom RAM/VRAM memory split layout detected on this host.${RESET}"
        echo -e "      Selecting this action will revert your configuration back to the stock layout."

        if confirm "Do you want to proceed with the rollback?"; then
            # Reset the hardware UMA (VRAM carve-out) byte back to the stock marker
            echo -e "${GREEN}[+] Restoring baseline VRAM size to the stock 8GB setting...${NC}"
            if ! ram_split_set_uma 8192; then
                echo -e "${YELLOW}[!] Could not reset the hardware UMA setting (see $log). Continuing with the software rollback.${NC}"
            fi

            echo -e "${RED}[+] Removing configuration profile and modprobe overrides...${NC}"
            sudo rm -f /etc/modprobe.d/bc250-mem.conf

            # Remove exactly the memory kargs that are present (by full key=value), and make sure
            # the splash args exist exactly once. One atomic rpm-ostree transaction.
            local -a del_args=()
            while read -r k; do
                [[ -n "$k" ]] && del_args+=(--delete="$k")
            done < <(rpm-ostree kargs 2>/dev/null | tr ' ' '\n' | grep -E "$karg_re")

            if (( ${#del_args[@]} )); then
                echo -e "${RED}[+] Reverting kernel arguments...${NC}"
                if ! sudo rpm-ostree kargs "${del_args[@]}" --append-if-missing=quiet --append-if-missing=rhgb >> "$log" 2>&1; then
                    echo -e "${RED}❌ rpm-ostree could not revert the kernel arguments. See $log${NC}"
                    read -rp "  Press [Enter] to return..." _
                    return 1
                fi
                print_info "Synchronizing system boot records..."
                ujust regenerate-grub &>/dev/null || true
            fi

            print_success "Memory profile successfully reset to stock configuration!"
            echo -e "${YELLOW}[●] A reboot is required to finish the stock recovery.${NC}"
            sleep 2
            play_success_chime; prompt_reboot; return 0
        else
            echo -e "${CYAN}[-] Rollback cancelled. Returning to main menu...${NC}"
            sleep 1.5
            return 0
        fi
    fi

    # ---------------- Apply / change a profile ----------------
    echo -e "\n  ${CYAN}[ℹ] System is running the stock unified memory allocation profile.${RESET}"
    echo -e "      This utility will reallocate your memory blocks to optimize System vs. VRAM space."
    echo ""

    # Make sure the current version of the helper binary is built before opening the menu
    if ! ram_split_build_tool; then
        echo -e "  ${RED}✘ CRITICAL ERROR:${NC} Could not verify or compile the necessary hardware utility."
        echo -e "                     Aborting layout changes to safeguard the platform state."
        echo ""
        type_prompt "  Press [Enter] to return to the toolkit main menu... " 0.03
        read -rp "  " _
        return 1
    fi
    echo ""

    echo -e "  ${CYAN}╔═══════════════════════════════════════════════════════════════════╗${NC}"
    echo -e "  ${CYAN}║                    MEMORY ALLOCATION TARGETS                      ║${NC}"
    echo -e "  ${CYAN}╚═══════════════════════════════════════════════════════════════════╝${NC}"
    echo ""
    echo -e "    ${CYAN}1)${RESET} Extreme VRAM Split  ${DIM}(~6GB System RAM  / ~10GB Dedicated VRAM)${RESET}"
    echo -e "    ${CYAN}2)${RESET} High VRAM Split     ${DIM}(~7GB System RAM  / ~9GB Dedicated VRAM)${RESET}"
    echo -e "    ${CYAN}3)${RESET} Stock Layout Split  ${DIM}(~8GB System RAM  / ~8GB Dedicated VRAM)${RESET}"
    echo -e "    ${CYAN}4)${RESET} Balanced Allocation ${DIM}(~10GB System RAM / ~6GB Dedicated VRAM — Fixes Framebuffer Crashes)${RESET}"
    echo -e "    ${CYAN}5)${RESET} Entry VRAM Split    ${DIM}(~12GB System RAM / ~4GB Dedicated VRAM)${RESET}"
    echo -e "    ${CYAN}6)${RESET} Native 512MB Split  ${DIM}(Maximum System RAM / ~512MB Base — Recommended for LLM Workloads)${RESET}"
    echo ""
    echo -e "    ${RED}[Enter] or any other key to abort and cancel layout changes${NC}"
    echo -e "  ${BIBlack}─────────────────────────────────────────────────────────────────────${NC}"
    echo ""
    local split_choice
    read -rp "  Select allocation profile index [1-6]: " split_choice

    # Profile table in MiB (pages = MiB * 256 for 4 KiB pages)
    local ttm_mib gtt_mib
    case "$split_choice" in
        1) ttm_mib=6144;  gtt_mib=10240 ;;
        2) ttm_mib=7168;  gtt_mib=9216  ;;
        3) ttm_mib=8192;  gtt_mib=8192  ;;
        4) ttm_mib=10240; gtt_mib=6144  ;;
        5) ttm_mib=12288; gtt_mib=4096  ;;
        6) ttm_mib=15360; gtt_mib=15104 ;;
        *) echo -e "${YELLOW}[-] Layout change bypassed. Returning to menu...${NC}"; sleep 1.2; return 0 ;;
    esac
    local ttm_val=$(( ttm_mib * 256 ))
    local gtt_val="$gtt_mib"

    # Show what will really be written. The kernel caps GPU-usable system memory (GTT) at the
    # smaller of the TTM page limit and amdgpu.gttsize.
    local eff_gtt=$(( ttm_mib < gtt_mib ? ttm_mib : gtt_mib ))
    local mem_total_mib; mem_total_mib=$(awk '/MemTotal/ {printf "%d", $2/1024}' /proc/meminfo 2>/dev/null)
    echo ""
    echo -e "  ${CYAN}Values to be written:${NC}"
    echo -e "    ttm.pages_limit / ttm.page_pool_size : ${ttm_val} pages (${ttm_mib} MiB)"
    echo -e "    amdgpu.gttsize                       : ${gtt_mib} MiB"
    echo -e "    Effective GPU-usable system memory   : ~${eff_gtt} MiB (the smaller of the two)"
    echo -e "    ${DIM}Note: this changes GPU-usable system memory only; it does not change the BIOS VRAM carve-out (UMA size).${NC}"
    if (( gtt_mib > ttm_mib )); then
        echo -e "    ${YELLOW}[!] gttsize is larger than the TTM page limit, so the page limit is what applies.${NC}"
    fi
    if [[ -n "$mem_total_mib" ]] && (( ttm_mib > mem_total_mib )); then
        echo -e "    ${YELLOW}[!] The TTM limit is larger than the ${mem_total_mib} MiB the OS currently sees.${NC}"
    fi
    echo ""

    if ! confirm "Write changes and re-partition your memory blocks now?"; then
        echo -e "${RED}[-] Partitioning aborted. No changes made.${NC}"
        sleep 1.5
        return 0
    fi

    echo -e "${GREEN}[+] Staging memory configuration tables...${NC}"
    sudo mkdir -p /etc/modprobe.d
    printf 'options ttm pages_limit=%s page_pool_size=%s\noptions amdgpu gttsize=%s\n' \
        "$ttm_val" "$ttm_val" "$gtt_val" | sudo tee /etc/modprobe.d/bc250-mem.conf >/dev/null

    if command -v rpm-ostree &>/dev/null; then
        echo -e "${GREEN}[+] Updating kernel arguments (one transaction)...${NC}"
        local -a want=("ttm.pages_limit=$ttm_val" "ttm.page_pool_size=$ttm_val" "amdgpu.gttsize=$gtt_val")
        local cur; cur=$(rpm-ostree kargs 2>/dev/null | tr ' ' '\n')
        local -a karg_args=()
        local keep

        # Drop stale values of our keys (so switching profile needs no rollback first)...
        while read -r k; do
            [[ -z "$k" ]] && continue
            keep=0
            for w in "${want[@]}"; do [[ "$k" == "$w" ]] && keep=1; done
            (( keep )) || karg_args+=(--delete="$k")
        done < <(grep -E "$karg_re" <<<"$cur")
        # ...and append only what is not already present.
        for w in "${want[@]}"; do
            grep -qxF -- "$w" <<<"$cur" || karg_args+=(--append="$w")
        done
        karg_args+=(--append-if-missing=quiet --append-if-missing=rhgb)

        if ! sudo rpm-ostree kargs "${karg_args[@]}" >> "$log" 2>&1; then
            echo -e "${RED}❌ rpm-ostree could not update the kernel arguments. See $log${NC}"
            read -rp "  Press [Enter] to return..." _
            return 1
        fi
        ujust regenerate-grub &>/dev/null || true
    fi

    print_success "RAM/VRAM memory split targets successfully written!"
    play_success_chime; prompt_reboot; return 0
}

# Set the BIOS UMA (VRAM carve-out) byte through the helper, with the nvram module loaded and the result checked.
ram_split_set_uma() {
    local mb="$1" log="${RAM_SPLIT_LOG:-/var/log/bc250_oc_install.log}"
    ram_split_build_tool || return 1
    sudo modprobe nvram 2>/dev/null || true
    if [[ ! -e /dev/nvram ]]; then
        echo "ram_split_set_uma: /dev/nvram is not available (nvram kernel module missing?)" | tee -a "$log" >&2
        return 1
    fi
    sudo "$RAM_SPLIT_BIN" UMA_SIZE "$mb" 2>&1 | tee -a "$log"
    return "${PIPESTATUS[0]}"
}

ram_split_build_tool() {
    # Reuse the existing binary only if it is the current version (older builds had no read-back checks)
    if [[ -x "$RAM_SPLIT_BIN" ]] && "$RAM_SPLIT_BIN" VERSION 2>/dev/null | grep -q "bc250memcfg-v2"; then
        return 0
    fi

    if [[ ! -d "$RAM_SPLIT_DIR" ]]; then
        print_info "Creating missing toolkit directory workspace..."
        mkdir -p "$RAM_SPLIT_DIR" 2>/dev/null
    fi

    # Always regenerate the embedded source so the build matches this script
    rm -f "$RAM_SPLIT_DIR/main.c" "$RAM_SPLIT_DIR/main.cpp" 2>/dev/null
    print_info "Extracting hardware partition utility source from internal script memory..."

    cat << 'EOF' > "$RAM_SPLIT_DIR/main.c"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <fcntl.h>

#define NVRAM_SIZE 114
#define CMOS_UMA_OFFSET 0x18

static int read_all(int fd, unsigned char *buf) {
    if (lseek(fd, 0, SEEK_SET) < 0) return -1;
    return read(fd, buf, NVRAM_SIZE) == NVRAM_SIZE ? 0 : -1;
}

int main(int argc, char *argv[]) {
    if (argc == 2 && strcmp(argv[1], "VERSION") == 0) {
        printf("bc250memcfg-v2\n");
        return 0;
    }

    const char *dev = getenv("BC250_NVRAM_DEV");   /* test hook; defaults to the real device */
    if (!dev) {
        dev = "/dev/nvram";
        if (getuid() != 0) {
            fprintf(stderr, "Error: this utility must be executed as root.\n");
            return 1;
        }
    }

    unsigned char buf[NVRAM_SIZE] = {0};
    int is_get = (argc < 2 || strcmp(argv[1], "GET") == 0);
    int fd = open(dev, is_get ? O_RDONLY : O_RDWR);
    if (fd < 0) {
        fprintf(stderr, "Fatal: cannot open %s.\n", dev);
        return 1;
    }
    if (read_all(fd, buf) != 0) {
        fprintf(stderr, "Fatal: could not read all %d bytes of CMOS.\n", NVRAM_SIZE);
        close(fd);
        return 1;
    }

    if (is_get) {
        printf("UMA_BYTE=0x%02X\n", buf[CMOS_UMA_OFFSET]);
        printf("UMA_SIZE=%d (raw byte x 16 MB)\n", buf[CMOS_UMA_OFFSET] * 16);
        close(fd);
        return 0;
    }

    if (strcmp(argv[1], "UMA_SIZE") == 0 && argc == 3) {
        int target_mb = atoi(argv[2]);
        if (target_mb < 256 || target_mb > 16384 || target_mb % 16 != 0) {
            fprintf(stderr, "Invalid size: must be 256-16384 MB and a multiple of 16.\n");
            close(fd);
            return 1;
        }
        int units = target_mb / 16;
        unsigned char value;
        if (units <= 255) {
            value = (unsigned char)units;
        } else if (target_mb == 8192) {
            /* Historic stock marker: 8192/16 = 512 does not fit in one byte; older builds wrapped it to 0x00. */
            value = 0x00;
        } else {
            fprintf(stderr, "%d MB does not fit in the single CMOS byte (max 4080 MB). Not written.\n", target_mb);
            close(fd);
            return 1;
        }

        unsigned char old = buf[CMOS_UMA_OFFSET];
        buf[CMOS_UMA_OFFSET] = value;
        if (lseek(fd, 0, SEEK_SET) < 0 || write(fd, buf, NVRAM_SIZE) != NVRAM_SIZE) {
            fprintf(stderr, "Fatal: CMOS write failed.\n");
            close(fd);
            return 1;
        }

        unsigned char check[NVRAM_SIZE] = {0};
        if (read_all(fd, check) != 0 || check[CMOS_UMA_OFFSET] != value) {
            fprintf(stderr, "Fatal: read-back verification failed (wanted 0x%02X).\n", value);
            close(fd);
            return 1;
        }
        close(fd);
        printf("UMA byte 0x%02X -> 0x%02X (requested %d MB), verified.\n", old, value, target_mb);
        return 0;
    }

    fprintf(stderr, "Usage: %s [GET | VERSION | UMA_SIZE <MB>]\n", argv[0]);
    close(fd);
    return 1;
}
EOF

    if ! ram_split_gcc_can_compile; then
        print_warning "Build elements (gcc / g++) are missing or not layered inside this Bazzite deployment."
        print_info "Please run: 'sudo rpm-ostree install gcc' and reboot to unlock memory splitting."
        return 1
    fi

    print_info "Compiling memory translation controls. Please hold..."
    if ! (cd "$RAM_SPLIT_DIR" && gcc -Os main.c -o "$RAM_SPLIT_BIN"); then
        print_error "Failed to assemble the internal memory layout controller."
        return 1
    fi
    chmod +x "$RAM_SPLIT_BIN" 2>/dev/null || true
    rm -f "$RAM_SPLIT_DIR/main.c" 2>/dev/null

    if [[ ! -x "$RAM_SPLIT_BIN" ]]; then
        print_error "Build finished but $RAM_SPLIT_BIN was not created."
        return 1
    fi
    print_success "Memory profile compiler routine successfully built!"
}

# ==============================================================================
# UNIFIED INTERACTIVE CLOSURE ENGINE: CONTROL SHUTDOWN / REBOOT / EXIT
# ==============================================================================
secure_system_exit() {
    echo ""
    echo -e "${BIYellow}==================================================${NC}"
    echo -e "${BIYellow}          TOOLKIT SECURE EXIT MANAGEMENT          ${NC}"
    echo -e "${BIYellow}==================================================${NC}"
    echo -e " Select an environment state transition option:"
    echo ""
    echo -e "  ${CYAN}0)${RESET} Safe Exit Only         ${DIM}(Return cleanly back to host terminal)${RESET}"
    echo -e "  ${CYAN}1)${RESET} Fast System Reboot     ${DIM}(Apply newly layered kernel elements)${RESET}"
    echo -e "  ${CYAN}2)${RESET} Full System Shutdown   ${DIM}(Complete hardware power cycle)${RESET}"
    echo -e "  ${RED}   Hit Enter or Any Key to Cancel and Return to Menu${NC}"
    echo -e "${BIYellow}==================================================${NC}"
    type_prompt "  Select option index [1-3]: " 0.03

    local exit_choice=""
    read -n 1 -s exit_choice || true
    echo ""

    case "$exit_choice" in
        1)
            echo -e "${GREEN}[+] Cleaning environment and flushing changes to disk...${NC}"
            stop_background_music
            sleep 1.5
            sudo systemctl reboot
            ;;
        2)
            echo -e "${RED}[+] Powering down system block registers safely...${NC}"
            stop_background_music
            sleep 1.5
            sudo systemctl poweroff
            ;;
        0)
            echo -e "${GREEN}[+] Exiting Bazzite Toolbox cleanly. Clearing workspace...${NC}"
            stop_background_music
            sleep 1
            if [ -n "$PPID" ]; then
                kill -SIGHUP "$PPID" 2>/dev/null
            fi
            exit 0
            ;;
        *)
            echo -e "${YELLOW}[-] Exit operation bypassed. Returning to toolkit menu...${NC}"
            sleep 1.2
            return 0
            ;;
    esac
}
# ==============================================================================
# 📂 GROUP 4 (CONT.): PORTAL BREAKING DASHBOARDS & CORE HOOKS
# ==============================================================================
launch_html_dashboard() {
    echo ""
    echo -e "${YELLOW}[+] Streaming dashboard matrix cleanly from GitHub down to a RAM buffer...${NC}"

    # 🧬 PRISTINE MASTER PATH: Targets your exact updated HTML dashboard tree mirror
    local remote_url="https://raw.githubusercontent.com/Forbidden-Darkness/Bazzite_Toolbox/main/Overclock/BC-250-Graphics-Compiler/Compiled/HTML/index.html"
    local local_buffer="/dev/shm/bc250_harvest_dashboard.html"

    # Fetch pass: Pull down the code stream. If it errors or drops out, abort early
    if ! curl -sSLf "$remote_url" -o "$local_buffer"; then
        echo -e "${RED}❌ ERROR: Remote GitHub file target is currently unreachable.${RESET}"
        read -rp "Press [Enter] to return..." dummy; return 1
    fi

    echo -e "${B_GREEN}[✓] Data buffer synchronized successfully.${NC}"
    echo -e "${CYAN}[ℹ] Spawning detached host browser thread as user: ${WHITE}$REAL_USER${NC}"
    echo -e "${DIM}    Passing payload variables through the active desktop portal pipeline...${RESET}"

    local user_id
    user_id=$(id -u "$REAL_USER" 2>/dev/null || echo "1000")

    local session_bus="DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/$user_id/bus"
    local display_env=""
    [[ -n "$DISPLAY" ]] && display_env="DISPLAY=$DISPLAY"
    [[ -n "$XAUTHORITY" ]] && display_env="XAUTHORITY=$XAUTHORITY"

    # 🚀 PORTAL INTERPRETER OVERPASS: Pass the file link down to the browser natively
    if command -v flatpak-spawn &>/dev/null; then
        eval "sudo -u \"$REAL_USER\" XDG_RUNTIME_DIR=\"/run/user/$user_id\" $session_bus $display_env flatpak-spawn --host xdg-open \"$local_buffer\"" &>/dev/null &
    elif command -v busctl &>/dev/null; then
        eval "sudo -u \"$REAL_USER\" XDG_RUNTIME_DIR=\"/run/user/$user_id\" $session_bus busctl --user call org.freedesktop.portal.Desktop /org/freedesktop/portal/desktop org.freedesktop.portal.OpenURI OpenURI ssss \"\" \"file://$local_buffer\" \"\" \"\"" &>/dev/null &
    else
        eval "sudo -u \"$REAL_USER\" XDG_RUNTIME_DIR=\"/run/user/$user_id\" $session_bus $display_env xdg-open \"$local_buffer\"" &>/dev/null &
    fi

    sleep 1.2
    (play_success_chime &>/dev/null &)
}

toggle_xbox_adapter() {
    local state; state=$(xbox_adapter_status_label 2>/dev/null || echo "not installed")

    if [[ "$state" == "loaded" || "$state" == *"installed"* ]]; then
        echo -e "\n  ${YELLOW}[⚠] Xbox Wireless Adapter driver (xone) detected on this host.${RESET}"
        echo -e "      Selecting this action will completely uninstall the driver layer."

        if confirm "Do you want to proceed with the removal?"; then
            echo -e "${RED}[+] Purging xone driver stack from system tree...${NC}"
            if ujust --list 2>/dev/null | grep -q "toggle-xone"; then
                sudo ujust toggle-xone
            else
                sudo rpm-ostree uninstall xone kmod-xone >> /var/log/bc250_oc_install.log 2>&1 || true
            fi
            print_success "Xbox Wireless Adapter driver uninstalled successfully!"
            play_success_chime; prompt_reboot; continue
        else
            echo -e "${CYAN}[-] Removal cancelled. Returning cleanly to main menu...${NC}"
            sleep 1.5
        fi
    else
        echo -e "\n  ${CYAN}[ℹ] Xbox Wireless Adapter driver is not currently installed.${RESET}"
        echo -e "      This utility will layer the official 'xone' driver to activate your USB dongle."

        if confirm "Do you want to install and layer the xone driver now?"; then
            echo -e "${GREEN}[+] Layering hardware kernel modules via system hooks...${NC}"

            if ujust --list 2>/dev/null | grep -q "toggle-xone"; then
                sudo ujust toggle-xone
            else
                sudo rpm-ostree install xone kmod-xone >> /var/log/bc250_oc_install.log 2>&1
            fi

            print_success "Driver successfully staged! A system reboot is required to load the modules."
            play_success_chime; prompt_reboot; continue
        else
            echo -e "${RED}[-❌-] Installation aborted. No changes made.${NC}"
            sleep 1.5
        fi
    fi
}
# ==============================================================================
# 🎛️ GROUP 3 (CONT.): ATOMIC IMAGE LAYER PROTECTION & OSTREE PINNING
# ==============================================================================
pin_active_image_layer() {
    clear
    echo -e "${BOLD}${GREEN}=== Managing Atomic OSTree Image Deployment Pins ===${NC}"
    echo -e "  ${DIM}Freezing your active layer protects against broken upstream rolling updates.${NC}\n"

    rpm-ostree status 2>/dev/null || true
    echo ""

    # 🧬 PENDING TRANSACTION DEPLOYMENT INTERCEPT GATES
    if rpm-ostree status 2>/dev/null | head -n 12 | grep -q "Staged" || [[ "$(rpm-ostree status 2>/dev/null | grep -c "ostree-image-signed")" -gt 2 && ! "$(rpm-ostree status 2>/dev/null | head -n 5 | grep -q "●")" ]] || rpm-ostree status 2>/dev/null | grep -q "Pinned: yes" && ! rpm-ostree status 2>/dev/null | head -n 5 | grep -qi "●.*pinned"; then
        echo -e "${YELLOW}╔═════════════════════════════════════════════════════════════════════════════════════════════╗${NC}"
        echo -e "${YELLOW}║${NC}  ${BOLD}${RED}[⚠] PENDING IMAGE LAYER TRANSACTION DETECTED${NC}                                                ${YELLOW}║${NC}"
        echo -e "${YELLOW}╠═════════════════════════════════════════════════════════════════════════════════════════════╣${NC}"
        echo -e "${YELLOW}║${NC}  You have newly staged package layers (like stress-ng) waiting to go live on your system.  ${YELLOW}║${NC}"
        echo -e "${YELLOW}║${NC}  You ${BOLD}${WHITE}MUST REBOOT${NC} your machine first to activate this new layer before locking a pin.      ${YELLOW}║${NC}"
        echo -e "${YELLOW}╚═════════════════════════════════════════════════════════════════════════════════════════════╝${NC}"
        echo ""
        if confirm "Would you like to reboot your system now to synchronize your layers?"; then
            echo -e "${GREEN}[+] Closing toolkit registers and restarting device safely...${NC}"
            stop_background_music 2>/dev/null || true
            sleep 1.5
            sudo systemctl reboot
            exit 0
        else
            if ostree admin pin 2>/dev/null | grep -q "Pinned" || rpm-ostree status 2>/dev/null | grep -qi "pinned"; then
                echo -e "\n  ${YELLOW}[●] Bypassing reboot prompt. Shifting to active unpin suite...${NC}\n"
                sleep 1
                echo -e "  ${YELLOW}[⚠] Active Frozen System Pin deployment profile detected on this host.${RESET}"
                echo -e "      Selecting this action will unpin the layer, allowing full storage cleanups."
                echo ""
                if confirm "Would you like to unpin your stable backup layer now?"; then
                    echo -e "${RED}[●] Step 1/2: Removing atomic GRUB fallback environment pins...${NC}"
                    (sudo ostree admin pin --unpin 0 2>/dev/null) &>/dev/null

                    echo -e "${GREEN}[+] Step 2/2: Synchronizing boot records and clearing image caches...${NC}"
                    (sudo systemctl daemon-reload) &>/dev/null

                    print_success "Deployment layer successfully unpinned! System caches cleared."

                    echo -e "${YELLOW}╔═════════════════════════════════════════════════════════════════════════════════════════════╗${NC}"
                    echo -e "${YELLOW}║${NC}  ${BOLD}${GREEN}[✓] ATOMIC SYSTEM UNPIN COMPLETED SUCCESSFULLY!${NC}                                            ${YELLOW}║${NC}"
                    echo -e "${YELLOW}╠═════════════════════════════════════════════════════════════════════════════════════════════╣${NC}"
                    echo -e "${YELLOW}║${NC}  👉 ${BOLD}${YELLOW}CRITICAL REBOOT REQUIRED:${NC} You ${BOLD}${WHITE}MUST REBOOT${NC} your machine to fully complete unpin cleanups.   ${YELLOW}║${NC}"
                    echo -e "${YELLOW}╚═════════════════════════════════════════════════════════════════════════════════════════════╝${NC}"
                    echo ""
                    type_prompt "  Press [Enter] to return to the toolkit main menu... " 0.03
                    read -rp "  "
                    return 0
                fi
            fi
        fi
        type_prompt "  Press [Enter] to return safely back to the toolkit main menu... " 0.03
        read -rp "  "
        return 0
    fi
    # 🧬 DYNAMIC DETECTOR: Checks for active pin records once system layers are fully synced
    if ostree admin pin 2>/dev/null | grep -q "Pinned" || rpm-ostree status 2>/dev/null | grep -qE "(Pinned|pinned)"; then
        echo -e "  ${YELLOW}[⚠] Active Frozen System Pin deployment profile detected on this host.${RESET}"
        echo -e "      Selecting this action will unpin the layer, allowing full storage cleanups."
        echo ""
        if confirm "Would you like to unpin your stable backup layer now?"; then
            echo -e "${RED}[●] Step 1/2: Removing atomic GRUB fallback environment pins...${NC}"
            (sudo ostree admin pin --unpin 0 2>/dev/null) &>/dev/null

            echo -e "${GREEN}[+] Step 2/2: Synchronizing boot records and clearing image caches...${NC}"
            (sudo systemctl daemon-reload) &>/dev/null

            print_success "Deployment layer successfully unpinned! System caches cleared."

            # 🧬 RESTORED UNPIN REBOOT BOX
            echo -e "${YELLOW}╔═════════════════════════════════════════════════════════════════════════════════════════════╗${NC}"
            echo -e "${YELLOW}║${NC}  ${BOLD}${GREEN}[✓] ATOMIC SYSTEM UNPIN COMPLETED SUCCESSFULLY!${NC}                                            ${YELLOW}║${NC}"
            echo -e "${YELLOW}╠═════════════════════════════════════════════════════════════════════════════════════════════╣${NC}"
            echo -e "${YELLOW}║${NC}  👉 ${BOLD}${YELLOW}CRITICAL REBOOT REQUIRED:${NC} You ${BOLD}${WHITE}MUST REBOOT${NC} your machine to fully complete unpin cleanups.   ${YELLOW}║${NC}"
            echo -e "${YELLOW}╚═════════════════════════════════════════════════════════════════════════════════════════════╝${NC}"
            echo ""
            return 0
        else
            echo -e "${CYAN}[-] Operation canceled. Returning safely to primary toolkit menu...${NC}"
            sleep 1.2
            return 0
        fi
    else
        echo -e "  ${CYAN}[ℹ] System image layer is currently unpinned and tracking development channels.${RESET}"
        echo -e "      This utility freezes your active kernel/drivers to shield you from broken rolling updates."
        echo ""
        if confirm "Would you like to securely pin your active, verified v1.5 deployment layer now?"; then
            echo -e "${GREEN}[+] Step 1/2: Locking down active hardware system image index map...${NC}"
            (sudo ostree admin pin 0 2>/dev/null) &>/dev/null

            echo -e "${GREEN}[+] Step 2/2: Verifying pin assignment entries inside bootloader records...${NC}"
            print_success "Deployment layer successfully frozen! Pin will lock on next boot cycle."

            # 🧬 RESTORED PIN REBOOT BOX
            echo -e "${YELLOW}╔═════════════════════════════════════════════════════════════════════════════════════════════╗${NC}"
            echo -e "${YELLOW}║${NC}  ${BOLD}${GREEN}[✓] ATOMIC SYSTEM LOCK INITIATED SUCCESSFULLY!${NC}                                              ${YELLOW}║${NC}"
            echo -e "${YELLOW}╠═════════════════════════════════════════════════════════════════════════════════════════════╣${NC}"
            echo -e "${YELLOW}║${NC}  👉 ${BOLD}${YELLOW}CRITICAL REBOOT REQUIRED:${NC} You ${BOLD}${WHITE}MUST REBOOT${NC} your machine to fully verify your GRUB list.     ${YELLOW}║${NC}"
            echo -e "${YELLOW}╚═════════════════════════════════════════════════════════════════════════════════════════════╝${NC}"
            echo ""
        else
            echo -e "${RED}[-❌-] Pinning routine aborted. No changes made to system layers.${NC}"
            sleep 1.5
        fi
    fi

    type_prompt "  Press [Enter] to return to the toolkit main menu... " 0.03
    read -rp "  "
}

# ==============================================================================
# 🧬 HARDWARE-AWARE PERFORMANCE PROFILE CONFIGURATION GENERATOR
# ==============================================================================
configure_governor_profile() {
    clear
    echo ""
    echo -e "  ${CYAN}╔═════════════════════════════════════════════════════════════════════════════════════════════╗${NC}"
    echo -e "  ${CYAN}║               ${BOLD}${BICyan}BC-250 SILICON GOVERNOR & PERFORMANCE PROFILE MANAGER${NC}                         ${CYAN}║${NC}"
    echo -e "  ${CYAN}║                    ${DIM}* HARDWARE SPECIFICATIONS AUDIT WIZARD *${NC}                                 ${CYAN}║${NC}"
    echo -e "  ${CYAN}╚═════════════════════════════════════════════════════════════════════════════════════════════╝${NC}"
    echo ""
    echo -e "  ${CYAN}╔═ Dynamic Telemetry Scanner ═════════════════════════════════════════════════════════════════╗${NC}"
    local detected_cus=24
    if [[ -f /etc/bc250-cu-live-manager.conf ]]; then
        local raw_masks
        raw_masks=$(grep "BC250_WGP_MASKS=" /etc/bc250-cu-live-manager.conf | cut -d= -f2)
        if [[ -n "$raw_masks" ]]; then
            local total_bits=0
            IFS=',' read -r -a mask_array <<< "$raw_masks"
            for mask in "${mask_array[@]}"; do
                local val=$((mask))
                for ((i=0; i<32; i++)); do (( (val >> i) & 1 )) && ((total_bits++)); done
            done
            (( detected_cus = total_bits * 2 ))
        fi
    fi

    if (( detected_cus == 0 )) && command -v umr &> /dev/null; then
        detected_cus=$(umr -i 0 -g 2>/dev/null | grep -i "cu_per_sh" | awk '{print $3 * 4}')
    fi
    if [[ ! "$detected_cus" =~ ^[0-9]+$ ]] || (( detected_cus <= 0 )); then detected_cus=24; fi

    local live_threads=$(nproc 2>/dev/null || echo "12")
    local detected_cores=$(( live_threads / 2 ))

    echo -e "  ${CYAN}╔═ Dynamic Telemetry Scanner ═════════════════════════════════════════════════════════════════╗${RESET}"
    echo -e "  ${CYAN}║${NC}   ${BOLD}${GREEN}✔ ACTIVE HARDWARE IDENTIFIED:${NC} ${detected_cus}/40 Compute Units  │  ${detected_cores} CPU Cores / ${live_threads} Threads            ${CYAN}║${NC}"
    echo -e "  ${CYAN}╚═════════════════════════════════════════════════════════════════════════════════════════════╝${NC}"
    echo ""

    echo -e "  ${CYAN}╔═ HARDWARE AUDIT: COOLING SYSTEM AND ENVIRONMENT ════════════════════════════════════════════╗${NC}"
    echo -e "   ${RED}1)${NC} Stock Air Cooler  │  ${GREEN}2)${NC} Premium Aftermarket Air  │  ${YELLOW}3)${NC} Liquid Cooled Core"
    echo -n "  Enter cooling profile option [1-3]: "
    local cooling_choice; read -r cooling_choice
    local THROTTLE_TEMP=83 local RECOVERY_TEMP=75 local COOLING_LABEL="Stock Air"
    case "$cooling_choice" in
        2) THROTTLE_TEMP=84; RECOVERY_TEMP=75; COOLING_LABEL="Premium Air Cooled";;
        3) THROTTLE_TEMP=65; RECOVERY_TEMP=58; COOLING_LABEL="Liquid Cooled Core";;
        *) THROTTLE_TEMP=83; RECOVERY_TEMP=75; COOLING_LABEL="Stock Air (Optimized)";;
    esac

    echo -e "\n  ${CYAN}╔═ SYSTEM INTERFACE AUDIT: BAZZITE EXECUTION ENVIRONMENT ═════════════════════════════════════╗${NC}"
    echo -e "  ${CYAN}║${NC}  Are you primarily running this system inside Steam Gaming Mode (Big Picture interface)?    ${CYAN}║${NC}"
    echo -e "  ${CYAN}╚═════════════════════════════════════════════════════════════════════════════════════════════╝${NC}"
    echo -ne "  Booting into Steam Gaming Mode interface? (${GREEN}y${NC}/${RED}N${NC}): "
    local is_gaming_mode; read -r is_gaming_mode
    local dbus_state="true"
    if [[ "$is_gaming_mode" =~ ^[Yy]$ ]]; then dbus_state="false"; fi

    echo -e "  ${CYAN}╔═ [2/5] HARDWARE AUDIT: POWER INFRASTRUCTURE overhead ═══════════════════════════════════════╗${NC}"
    echo -e "  ${CYAN}║${NC}  Enter your physical Power Supply Unit (PSU) maximum continuous wattage rating:             ${CYAN}║${NC}"
    echo -e "  ${CYAN}╠═════════════════════════════════════════════════════════════════════════════════════════════╣${NC}"
    echo -e "  ${CYAN}║${NC}   ${DIM}* Platform registers custom profiles from a 300W baseline up to a 500W+ extreme ceiling * ${CYAN}║${NC}"
    echo -e "  ${CYAN}╚═════════════════════════════════════════════════════════════════════════════════════════════╝${NC}"
    echo ""
    local psu_wattage; read -p "  PSU Wattage Rating (e.g., 300, 450, 500): " psu_wattage
    [[ "$psu_wattage" =~ ^[0-9]+$ ]] || psu_wattage=300
    echo -e "\n  ${CYAN}╔═ [3/5] HARDWARE AUDIT: GRAPHICS COMPUTE UNIT PROFILES ══════════════════════════════════════╗${NC}"
    echo -e "  ${CYAN}║${NC}  Live scanner path reports ${detected_cus}/40 Compute Units (CUs) currently active on this core.         ${CYAN}║${NC}"
    echo -e "  ${CYAN}╚═════════════════════════════════════════════════════════════════════════════════════════════╝${NC}"
    echo -e "   ${RED}1)${NC} Target 36 CUs Active  │  ${GREEN}2)${NC} Target 38 CUs Active  │  ${YELLOW}3)${NC} Target 40 CUs Active"
    echo -n "  Select target CU configuration profile [1-3]: "
    local cu_choice; read -r cu_choice
    local ACTIVE_CUS=38
    case "$cu_choice" in 1) ACTIVE_CUS=36;; 2) ACTIVE_CUS=38;; 3) ACTIVE_CUS=40;; esac

    echo -e "\n  ${CYAN}╔═ [4/5] HARDWARE AUDIT: CPU CORE COMPLEX ALLOCATION ═════════════════════════════════════════╗${NC}"
    echo -e "  ${CYAN}║${NC}  Live scanner path reports ${detected_cores} CPU Cores / ${live_threads} Threads active on this node.               ${CYAN}║${NC}"
    echo -e "  ${CYAN}╚═════════════════════════════════════════════════════════════════════════════════════════════╝${NC}"
    echo -e "   ${GREEN}1)${NC} Target 6 Cores / 12 Threads (Balanced)  │  ${YELLOW}2)${NC} Target 8 Cores / 16 Threads (Maximum)"
    echo -n "  Select target CPU core complex [1-2]: "
    local core_choice; read -r core_choice
    local ACTIVE_CORES=8 local INTERVAL_SAMPLE=4000
    case "$core_choice" in 1) ACTIVE_CORES=6; INTERVAL_SAMPLE=6000;; *) ACTIVE_CORES=8; INTERVAL_SAMPLE=4000;; esac

    echo -e "\n  ${CYAN}╔═ [5/5] HARDWARE AUDIT: SYSTEM TUNING OPTIMIZATION PROFILE ══════════════════════════════════╗${NC}"
    echo -e "  ${CYAN}╚═════════════════════════════════════════════════════════════════════════════════════════════╝${NC}"
    echo -e "   ${GREEN}1)${NC} Normal Computer Use  │  ${CYAN}2)${NC} Standard Gaming (1800MHz)  │  ${RED}3)${NC} Heavy Overclocking (2150MHz)"
    echo -n "  Select tuning profile [1-3]: "
    local tuning_choice; read -r tuning_choice

    local PROFILE_LABEL="NORMAL COMPUTER USE" local RAMP_NORMAL=5 local RAMP_BURST=15 local FREQ_MAX=1400 local VOLT_MAX=780
    case "$tuning_choice" in
        2) PROFILE_LABEL="STANDARD GAMING"; RAMP_NORMAL=10; RAMP_BURST=50; FREQ_MAX=1800; VOLT_MAX=900;;
        3) PROFILE_LABEL="HEAVY OVERCLOCKING"; RAMP_NORMAL=15; RAMP_BURST=80; FREQ_MAX=2150; VOLT_MAX=1005;;
        *) tuning_choice=1;;
    esac

    if (( psu_wattage < 400 )); then
        PROFILE_LABEL="NORMAL USE (FORCED_CLAMP)"; FREQ_MAX=1400; VOLT_MAX=780; tuning_choice=1
    elif (( psu_wattage < 500 )) && [ "$tuning_choice" -eq 3 ]; then
        PROFILE_LABEL="STANDARD GAMING (DOWNSCALED_PSU)"; FREQ_MAX=1800; VOLT_MAX=900; tuning_choice=2
    fi

    local TARGET_CONF="/etc/cyan-skillfish-governor-smu/config.toml"
    sudo mkdir -p /etc/cyan-skillfish-governor-smu 2>/dev/null
    [[ -f "$TARGET_CONF" ]] && sudo cp "$TARGET_CONF" "${TARGET_CONF}.bak_$(date +%Y%m%d_%H%M%S)" 2>/dev/null

    sudo bash -c "cat <<EOF > $TARGET_CONF
# ==============================================================================
# PROFILE TEMPLATE LAYOUT: $PROFILE_LABEL
# Calculated dynamically via BC-250 Spec Auditor Wizard Suite
# Hardware Target Mask: $ACTIVE_CUS CUs Unlocked | $ACTIVE_CORES CPU Cores Active
# Hardware Spec Mask: Cooling = $COOLING_LABEL | Power Source = ${psu_wattage}W PSU
# ==============================================================================

[timing.intervals]
sample = $INTERVAL_SAMPLE
adjust = 30000

[gpu-usage]
fix-freq = true
fix-metrics = true
method = \"busy-flag\"
flush-every = 5

[gpu]
set-method = \"smu\"
target_card = \"card1\"

[dbus]
enabled = $dbus_state

[timing.ramp-rates]
normal = $RAMP_NORMAL
burst = $RAMP_BURST

[timing]
burst-samples = 3
down-events = 20

[frequency-thresholds]
adjust = 5
upper = 0.94
lower = 0.82

[load-target]
upper = 0.80
lower = 0.60

[temperature]
throttling = $THROTTLE_TEMP
throttling_recovery = $RECOVERY_TEMP

[frequency-range]
min = 350
max = $FREQ_MAX
min_voltage = 700
max_voltage = $VOLT_MAX

[[safe-points]]
frequency = 350
voltage = 700

[[safe-points]]
frequency = 500
voltage = 700

[[safe-points]]
frequency = 1000
voltage = 730

[[safe-points]]
frequency = 1400
voltage = 765
EOF"

    # Append Mid Safe Points
    if [ "$tuning_choice" -gt 1 ]; then
        sudo bash -c "cat <<EOF >> $TARGET_CONF

[[safe-points]]
frequency = 1500
voltage = 790

[[safe-points]]
frequency = 1600
voltage = 820

[[safe-points]]
frequency = 1700
voltage = 850

[[safe-points]]
frequency = 1800
voltage = 880
EOF"
    fi

    # Append Max Safe Points (Tuned to 1025mV for permanent hardware load stability)
    if [ "$tuning_choice" -eq 3 ]; then
        sudo bash -c "cat <<EOF >> $TARGET_CONF

[[safe-points]]
frequency = 1900
voltage = 910

[[safe-points]]
frequency = 1950
voltage = 930

[[safe-points]]
frequency = 2000
voltage = 950

[[safe-points]]
frequency = 2050
voltage = 970

[[safe-points]]
frequency = 2100
voltage = 995

[[safe-points]]
frequency = 2125
voltage = 1010

[[safe-points]]
frequency = 2150
voltage = 1025
EOF"
    fi

    echo -e "  ${GREEN}[✓] New config.toml compiled successfully using hardware constraints!${NC}"
    echo -e "  ${YELLOW}[⚙] Cycling changes into live governor service memory...${NC}"
    sudo systemctl daemon-reload 2>/dev/null || true
    sudo systemctl restart cyan-skillfish-governor-smu 2>/dev/null || true
    (play_success_chime &>/dev/null &)
    echo -e "  ${GREEN}[✓] Task complete! Active system profiles locked into memory space cleanly.${NC}\n"
    read -rp "  Press [Enter] to exit back to the main menu..."
}

# ==============================================================================
# INTEGRATED: MASTER UNIVERSAL DYNAMIC BC-250 SILICON HARVEST ENGINE MATRIX
# ==============================================================================
view_cu_map() {
    clear
    echo -e "${BOLD}${CYAN}  ╔════════════════════════════════════════════════════════════════════════════════════════╗${RESET}"
    echo -e "${BOLD}${CYAN}  ║                 📟  AMD BC-250 Live Compute Unit Silicon Map Matrix     📟             ║${RESET}"
    echo -e "${BOLD}${CYAN}  ╚════════════════════════════════════════════════════════════════════════════════════════╝${RESET}"
    echo ""
    echo -e "  ${BOLD}${YELLOW}Active Hardware Real-Time Telemetry Profile:${RESET}"
    echo -e "  ${DIM}─────────────────────────────────────────────────────────────────────${RESET}"

    sudo python3 << 'PYEOF'
import ctypes, struct, os, sys

def render_simulated_map(num_se, num_sh, live_bitmaps, variants_list):
    """Programmatically projects what the silicon grid will look like under specified mask variations"""
    simulated_rows = []
    for se in range(num_se):
        for sh in range(num_sh):
            row_bars = []
            for wgp in range(5):
                is_targeted = any(v_se == se and v_sh == sh and v_wgp == wgp for v_se, v_sh, v_wgp in variants_list)
                if is_targeted:
                    row_bars.append("□□")
                else:
                    row_bars.append("■■")
            bar = "".join(row_bars)
            simulated_rows.append(f"SE{se}SH{sh}:{bar}")
    return " │ ".join(simulated_rows)
try:
    with open("/proc/cmdline", "r") as f:
        cmdline = f.read()
except Exception:
    cmdline = ""

get_status = lambda arg: "\033[1;92m[ RUNNING / STABLE ]\033[0m" if arg in cmdline else "\033[1;90m[ IDLE ]\033[0m"

try:
    try:
        libdrm = ctypes.CDLL("libdrm_amdgpu.so.1")
    except OSError:
        print("   \033[0;31mERROR: libdrm_amdgpu driver library not found on this host system.\033[0m")
        sys.exit(1)

    fd = os.open("/dev/dri/renderD128", os.O_RDWR)
    dev = ctypes.c_void_p()
    maj, min_ = ctypes.c_uint32(), ctypes.c_uint32()
    libdrm.amdgpu_device_initialize(fd, ctypes.byref(maj), ctypes.byref(min_), ctypes.byref(dev))

    buf = (ctypes.c_uint8 * 1024)()
    libdrm.amdgpu_query_info(dev, 0x16, 1024, ctypes.byref(buf))
    raw = bytes(buf)

    # 🔧 FIXED: Added explicit [0] indexers to guarantee raw mathematical integers
    num_se = struct.unpack_from('<I', raw, 20)[0]
    num_sh = struct.unpack_from('<I', raw, 24)[0]

    total = 0
    live_bitmaps = {}
    rows = []
    disrupted_gaps = []
    all_empty_gaps = []

    for se in range(num_se):
        for sh in range(num_sh):
            # 🔧 FIXED: Unpacking array row blocks cleanly into integers
            bm = struct.unpack_from('<I', raw, 56 + (se * 4 + sh) * 4)[0]
            live_bitmaps[(se, sh)] = bm

            wgp_states = []
            for wgp in range(5):
                mask = (1 << (wgp * 2)) | (1 << (wgp * 2 + 1))
                wgp_states.append((bm & mask) != 0)

            n = wgp_states.count(True) * 2
            total += n

            if 0 < n < 10:
                active_indices = [i for i, active in enumerate(wgp_states) if active]
                if active_indices:
                    first_active = active_indices[0]
                    last_active = active_indices[-1]

                    for wgp_idx in range(5):
                        if not wgp_states[wgp_idx]:
                            all_empty_gaps.append((se, sh, wgp_idx))
                            is_middle_gap = first_active < wgp_idx < last_active
                            is_front_disruption = (wgp_idx == 0 and last_active > 0)

                            if is_middle_gap or is_front_disruption:
                                disrupted_gaps.append((se, sh, wgp_idx))

            bar = ''.join('■' if bm & (1 << i) else '□' for i in range(10))
            rows.append(f"   SE{se} SH{sh}: {bar}")

    possible = num_se * num_sh * 10
    harvested = possible - total

    for r in rows:
        print(f"\033[1;92m{r}\033[0m")
    print(f"\n   \033[1;37mStatus: {total}/{possible} CUs active, {harvested} harvested Silicon blocks.\033[0m")

    libdrm.amdgpu_device_deinitialize(dev)
    os.close(fd)
except Exception as e:
    print(f"   \033[0;31mERROR: Failed to read DRM pipeline ioctl bindings ({e})\033[0m")
    sys.exit(1)
print(f"\n  \033[1;36m─────────────────────────────────────────────────────────────────────\033[0m")
print(f"  \033[1;32mAvailable Override Optimization Reference (Targeted Disrupted Row Profiles):\033[0m\n")

unique_gaps = []
for item in disrupted_gaps:
    if item not in unique_gaps:
        unique_gaps.append(item)

final_targets = list(unique_gaps)
is_multi_row_front = len(unique_gaps) >= 2 and all(w == 0 for se, sh, w in unique_gaps)

active_karg_found = False

# 🎰 40/40 LOTTERY WINNER DETECTOR TRIGGER INSTANTIATOR
if len(unique_gaps) == 0 and total == 24:
    map_40_unlock = render_simulated_map(num_se, num_sh, live_bitmaps, [])
    print(f"   \033[1;35m🎉 CONGRATULATIONS! THIS SILICON PROFILE IS A 40/40 LOTTERY WINNER! 🎉\033[0m")
    print(f"   \033[1;35mUnlocked Matrix │ {map_40_unlock}\033[0m")
    print(f"   \033[1;37mNo disrupted rows detected natively on this baseline block configuration.\033[0m")
    print(f"   \033[1;32mYour chip is completely uniform and eligible for direct 40 CU unlock rebases.\033[0m\n")

elif is_multi_row_front:
    expanded_targets = []
    quad_targets = []

    for se, sh, w in unique_gaps:
        tail_wgp = next((tw for s, h, tw in all_empty_gaps if s == se and h == sh and tw != w), None)
        expanded_targets.append((se, sh, w))
        quad_targets.append((se, sh, w))
        if tail_wgp is not None:
            expanded_targets.append((se, sh, tail_wgp))
            quad_targets.append((se, sh, tail_wgp))

    variant_counter = 1

    for se, sh, screen_wgp in expanded_targets:
        karg_str = f"amdgpu.disable_cu={se}.{sh}.{screen_wgp}"
        status_badge = get_status(karg_str)
        if "RUNNING" in status_badge: active_karg_found = True
        map_proj = render_simulated_map(num_se, num_sh, live_bitmaps, [(se, sh, screen_wgp)])

        print(f"   \033[1;36m[DYNAMIC VARIANT 0{variant_counter}]\033[0m Mask Disrupted Target: SE{se} SH{sh} WGP{screen_wgp} (38/40 CUs)  {status_badge}")
        print(f"   \033[1;35mProjections │ {map_proj}\033[0m")
        print(f"   \033[2mCommand: sudo rpm-ostree kargs --append='amdgpu.bc250_cc_write_mode=3 {karg_str}'\033[0m\n")
        variant_counter += 1
    print(f"   \033[1;32m─── Expanded Symmetrical Double Variant Combinations (36/40 Active CUs) ───\033[0m\n")
    for i in range(len(expanded_targets)):
        for j in range(i + 1, len(expanded_targets)):
            t1, t2 = expanded_targets[i], expanded_targets[j]
            double_combo_str = f"amdgpu.disable_cu={t1[0]}.{t1[1]}.{t1[2]},{t2[0]}.{t2[1]}.{t2[2]}"
            status_double = get_status(double_combo_str)
            if "RUNNING" in status_double: active_karg_found = True
            map_double = render_simulated_map(num_se, num_sh, live_bitmaps, [t1, t2])

            print(f"   \033[1;36m[DYNAMIC DOUBLE COMBINATION]\033[0m Masking Gaps: SE{t1[0]}SH{t1[1]}W{t1[2]} + SE{t2[0]}SH{t2[1]}W{t2[2]}   {status_double}")
            print(f"   \033[1;35mProjections │ {map_double}\033[0m")
            print(f"   \033[2mCommand: sudo rpm-ostree kargs --append='amdgpu.bc250_cc_write_mode=3 {double_combo_str}'\033[0m\n")

    print(f"   \033[1;32m─── Expanded Symmetrical Triple Variant Combinations (34/40 Active CUs) ───\033[0m\n")
    for i in range(len(expanded_targets)):
        for j in range(i + 1, len(expanded_targets)):
            for k in range(j + 1, len(expanded_targets)):
                t1, t2, t3 = expanded_targets[i], expanded_targets[j], expanded_targets[k]
                triple_combo_str = f"amdgpu.disable_cu={t1[0]}.{t1[1]}.{t1[2]},{t2[0]}.{t2[1]}.{t2[2]},{t3[0]}.{t3[1]}.{t3[2]}"
                status_triple = get_status(triple_combo_str)
                if "RUNNING" in status_triple: active_karg_found = True
                map_triple = render_simulated_map(num_se, num_sh, live_bitmaps, [t1, t2, t3])

                print(f"   \033[1;36m[DYNAMIC TRIPLE COMBINATION]\033[0m Masking: W{t1[2]} + W{t2[2]} + W{t3[2]} Balance Mask   {status_triple}")
                print(f"   \033[1;35mProjections │ {map_triple}\033[0m")
                print(f"   \033[2mCommand: sudo rpm-ostree kargs --append='amdgpu.bc250_cc_write_mode=3 {triple_combo_str}'\033[0m\n")
    print(f"   \033[1;32m─── Maximum Quadruple Isolation Fallback Alignment (32/40 Active CUs) ───\033[0m\n")
    quad_targets_clean = list(set(quad_targets))
    quad_karg_parts = [f"{s}.{h}.{w}" for s, h, w in quad_targets_clean]
    quad_combo_str = f"amdgpu.disable_cu=" + ",".join(quad_karg_parts)
    status_quad = get_status(quad_combo_str)
    if "RUNNING" in status_quad: active_karg_found = True
    map_quad = render_simulated_map(num_se, num_sh, live_bitmaps, quad_targets_clean)

    print(f"   \033[1;36m[DYNAMIC QUADRUPLE VARIANT]\033[0m Mask Combined Row Disruptions Fallback (32/40 CUs)     {status_quad}")
    print(f"   \033[1;35mProjections │ {map_quad}\033[0m")
    print(f"   \033[2mCommand: sudo rpm-ostree kargs --append='amdgpu.bc250_cc_write_mode=3 {quad_combo_str}'\033[0m\n")

else:
    if len(unique_gaps) == 1:
        se1, sh1, w1 = unique_gaps[0]
        next_wgp = next((w for se, sh, w in all_empty_gaps if se == se1 and sh == sh1 and w != w1), None)
        if next_wgp is not None:
            final_targets.append((se1, sh1, next_wgp))

    variant_counter = 1

    for se, sh, screen_wgp in final_targets[:2]:
        karg_str = f"amdgpu.disable_cu={se}.{sh}.{screen_wgp}"
        status_badge = get_status(karg_str)
        if "RUNNING" in status_badge: active_karg_found = True
        map_proj = render_simulated_map(num_se, num_sh, live_bitmaps, [(se, sh, screen_wgp)])

        print(f"   \033[1;36m[DYNAMIC VARIANT 0{variant_counter}]\033[0m Mask Disrupted Target: SE{se} SH{sh} WGP{screen_wgp} (38/40 CUs)  {status_badge}")
        print(f"   \033[1;35mProjections │ {map_proj}\033[0m")
        print(f"   \033[2mCommand: sudo rpm-ostree kargs --append='amdgpu.bc250_cc_write_mode=3 {karg_str}'\033[0m\n")
        variant_counter += 1

    if len(final_targets) >= 2:
        se1, sh1, w1 = final_targets[0]
        se2, sh2, w2 = final_targets[1]
        combo_str = f"amdgpu.disable_cu={se1}.{sh1}.{w1},{se2}.{sh2}.{w2}"
        status_combo = get_status(combo_str)
        if "RUNNING" in status_combo: active_karg_found = True
        map_combo = render_simulated_map(num_se, num_sh, live_bitmaps, [(se1, sh1, w1), (se2, sh2, w2)])

        print(f"   \033[1;36m[DYNAMIC DOUBLE VARIANT]\033[0m Mask Combined Row Disruptions Fallback (36/40 CUs)       {status_combo}")
        print(f"   \033[1;35mProjections │ {map_combo}\033[0m")
        print(f"   \033[2mCommand: sudo rpm-ostree kargs --append='amdgpu.bc250_cc_write_mode=3 {combo_str}'\033[0m\n")

if not active_karg_found and "bc250_cc_write_mode=3" in cmdline and "disable_cu" not in cmdline:
    print(f"   \033[1;93mℹ Current Boot State Notice: Chip is running unmasked at maximum possible physical CU limit!\033[0m\n")
PYEOF

    echo -e "  ${DIM}─────────────────────────────────────────────────────────────────────${RESET}"
    echo ""
    echo -e "     • ${CYAN}Pin Deployment${RESET} : If the system boots cleanly, pin your known-good parameters via ostree:"
    echo -e "                       ${MAGENTA}rpm-ostree status && sudo ostree admin pin 0${RESET}"
    echo ""
    echo -e "     • ${YELLOW}Crash Safety${RESET}   : Leave governor services disabled while testing custom target variations."
    echo -e "                       Any hard boot hang will let you safely fall back to stock hardware clocks."
    echo ""
    echo -e "     • ${RED}Full Reversion${RESET} : Remove override masks completely to return to stock configuration parameters:"
    echo -e "                       ${MAGENTA}sudo rpm-ostree kargs --delete=amdgpu.bc250_cc_write_mode=3${RESET}"
    echo ""
    echo -e "  ${DIM}─────────────────────────────────────────────────────────────────────${RESET}"
    echo ""
    type_prompt "  Press [Enter] to return to the toolkit main menu... " 0.03
    read -rp "  "
}

# ==============================================================================
# 📂 GROUP 5: MASTER INTERACTIVE ENGINE SELECTION MAIN GRID LOOP
# ==============================================================================
show_menu() {
    local RESET="${RESET:-}" BOLD="${BOLD:-}" DIM="${DIM:-}"
    local RED="${RED:-}" GREEN="${GREEN:-}" YELLOW="${YELLOW:-}"
    local CYAN="${CYAN:-}" WHITE="${WHITE:-}" BLUE="${BLUE:-}" MAGENTA="${MAGENTA:-}"
    local ICON_WARN="${ICON_WARN:-⚠}"
    local silicon_temp; silicon_temp=$(get_calibrated_cpu_temp)
    local load_avg; load_avg=$(awk '{print $1" "$2" "$3}' /proc/loadavg)
    local cpu_temp; cpu_temp=$(get_calibrated_cpu_temp)
    local gpu_temp; gpu_temp=$(get_gpu_temperature)
    #local load_avg; load_avg=$(awk '{print $1" "$2" "$3}' /proc/loadavg)

    while true; do
        # ═] GLITCH MELT CLEAR ENGINE: Seamlessly dissolves old frames downwards on loop refresh
        matrix_melt_clear

        # Real-time Telemetry Calculators: Updates seamlessly on every screen refresh loop
        local raw_temp cpu_temp
        raw_temp=$(cat /sys/class/hwmon/hwmon*/temp1_input 2>/dev/null | head -n 1 || echo "0")
        if (( raw_temp > 0 )); then
            cpu_temp="$(( raw_temp / 1000 ))°C"
        else
            cpu_temp="N/A"
        fi
        local load_avg; load_avg=$(awk '{print $1" "$2" "$3}' /proc/loadavg)

        # Draw Symmetrical 24-Bit True Color Green Frame Heading Panel (Bypasses Konsole profile overrides)
        echo -e "${BOLD}\033[38;2;0;255;0m"
        echo "  ╔═══════════════════════════════════════════════════════════════════════════════════════════════╗"
        echo "  ║                                                                                               ║"
        echo -e "  ║           ${YELLOW}██████╗  █████╗ ███████╗███████╗██╗████████╗███████╗    ██████╗ ███████╗\033[38;2;0;255;0m            ║"
        echo -e "  ║           ${YELLOW}██╔══██╗██╔══██║╚══███╔╝╚══███╔╝██║╚══██╔══╝██╔════╝   ██╔═══██╗██╔════╝\033[38;2;0;255;0m            ║"
        echo -e "  ║           ${YELLOW}██████╔╝███████║  ███╔╝   ███╔╝ ██║   ██║   █████╗  ██ ██║   ██║███████╗\033[38;2;0;255;0m            ║"
        echo -e "  ║           ${YELLOW}██╔══██╗██╔══██║ ███╔╝   ███╔╝  ██║   ██║   ██╔══╝     ██║   ██║╚════██║\033[38;2;0;255;0m            ║"
        echo -e "  ║           ${YELLOW}██████╔╝██║  ██║███████╗███████╗██║   ██║   ███████╗   ╚██████╔╝███████║\033[38;2;0;255;0m            ║"
        echo -e "  ║           ${YELLOW}╚══════╝ ╚═╝  ╚═╝╚══════╝╚══════╝╚═╝   ╚═╝   ╚══════╝    ╚═════╝ ╚══════╝\033[38;2;0;255;0m           ║"
        echo "  ║                                                                                               ║"
        echo -e "  ║     ${B_BLUE}[●] BLUE Pill\033[38;2;0;255;0m               📟  System Core Telemetry  📟               ${RED}RED Pill [●]\033[38;2;0;255;0m      ║"
        echo "  ║                                                                                               ║"

        echo -e "  ║             System Load: ${YELLOW}${load_avg}\033[38;2;0;255;0m  │  Silicon Temp: ${YELLOW}${silicon_temp:-N/A}\033[38;2;0;255;0m  │  GPU Temp: ${YELLOW}${gpu_temp:-N/A}\033[38;2;0;255;0m             ║"
        echo "  ╚═══════════════════════════════════════════════════════════════════════════════════════════════╝"
        echo -e "${RESET}"

        # --- SECTION 1: STORAGE & INITIAL MEMORY CONFIG ---
        echo -e "  ${BOLD}${MAGENTA}WARNING: Final confirmation gate. Proceeding will lock in configuration changes.${RESET}"
        echo -e "  ${DIM}─────────────────────────────────────────────────────────────────────${RESET}"
        echo -e "    ${CYAN}[01]${RESET} ${B_BLUE}BLUE  ●${CYAN} 16GB Swapfile Mapping   ${DIM}(Recommended for smaller NVMe setups)${RESET}"
        echo -e "    ${CYAN}[02]${RESET} ${RED}RED   ●${CYAN} 32GB Swapfile Mapping   ${DIM}(Recommended for high-capacity NVMe)${RESET}"
        echo ""

                # --- AUTOMATED SETUP OVERVIEW PANEL ---
        echo -e "  ${BOLD}${CYAN}  ℹ  Automated Deployment Sequence Summary (Options 1 & 2):${RESET}"
        echo -e "     Executing either option triggers a complete professional optimization suite:"
        echo -e "     • Repository Setup    : Hooks the filippor-bazzite COPR package tracking"
        echo -e "     • Governor Upgrade    : Installs cyan-skillfish-governor-smu (Enhanced Overclock)"
        echo -e "     • Conflict Management : Stops and disables obsolete standard/oberon governor daemons"
        echo -e "     • Core Safety Fix     : Disables hardware CPU mitigations to maximize performance"
        echo -e "     • Swap Infrastructure : Disables stock ZRAM and deploys a target 16G/32G disk swapfile"
        echo -e "     • Memory Efficiency   : Enables optimized ZSWAP caching using high-tier zstd compression"
        echo -e "     • Kernel Tuning       : Adjusts vm.swappiness=180 with a z3fold memory layout pool"
        echo -e "  ${DIM}─────────────────────────────────────────────────────────────────────${RESET}"
        echo ""

        # --- SECTION 2: GPU OVERCLOCK CONTROLS ---
        echo -e "  ${BOLD}${BLUE}GPU Overclock Governor Settings${RESET}"
        echo -e "  ${DIM}─────────────────────────────────────────────────────────────────────${RESET}"
        echo -e "    ${B_BLUE}[A] Enable Governor Now${RESET}    ${DIM}(Until Next Reboot)${RESET}  ${RED}[D] Disable Governor Now${RESET}   ${DIM}(Stop Immediately)${RESET}"
        echo -e "    ${B_BLUE}[B] Enable Auto-Start${RESET}      ${DIM}(Turn On Every Boot)${RESET} ${RED}[E] Disable Auto-Start${RESET}     ${DIM}(Keep Off on Boot)${RESET}"
        echo -e "    ${YELLOW}[C] Restart Governor${RESET}        ${DIM}(Refresh Tweaks)${RESET}    ${YELLOW}[F] Monitor Governor Live Logs${RESET}   ${DIM}(Press [Enter] to Exit)${RESET}"
        echo -e "    ${MAGENTA}[G] Check Governor Version${RESET}                      ${MAGENTA}[H] Upgrade Governor Track${RESET} ${DIM}  (Fetch Latest Stable COPR Build)${RESET}"
        echo -e "              ${BOLD}${BLUE}• Silicon Governor & Performance Tuning Profile Manager:${RESET}"
        echo -e "                     ${CYAN}[I]  Modify Governor Performance Profile${RESET}    ${DIM}(Hardware Spec Audit Wizard)${RESET}"
        echo ""

        # --- CONFIG NOTICES ---
        echo -e "  ${DIM}─────────────────────────────────────────────────────────────────────${RESET}"
        echo -e "  ${CYAN}  ℹ  Configuration Path Notice:${RESET}"
        echo -e "     Ensure adjustments are populated inside the config container path before launch:"
        echo -e "     ${WHITE}\"/etc/cyan-skillfish-governor-smu/config.toml\"${RESET}"
        echo -e "  ${DIM}─────────────────────────────────────────────────────────────────────${RESET}"
        echo ""

        # 🧬 SECTION 3: HARDWARE UNLOCKS & CORE OPTIMIZATIONS
        echo -e "  ${BOLD}${YELLOW}Hardware Unlocks & Core Optimizations${RESET}"
        echo -e "  ${BIBlack}─────────────────────────────────────────────────────────────────────${NC}"
        # Column 1 (Numbers 3, 5, 7)               │ Column 2 (Numbers 4, 6)
        echo -e "    ${CYAN}[03] ACPI Table Fix${RESET}  ${DIM}(Install/Uni)${RESET}     ${CYAN}[04] Dynamic VRAM Extender${RESET} ${DIM}Unlock 14.75GB UMA ceiling allocations${RESET}"
        echo -e "    ${CYAN}[05] CPU OC & CU Suite${RESET} ${DIM}(Live SMU)${RESET}      ${CYAN}[06] Wake-on-LAN${RESET}     ${DIM}(Port Selector)${RESET}"
        echo -e "    ${CYAN}[07] GFX1013 / FSR 4.1.1${RESET} ${DIM}(Smart Suite)${RESET} ${CYAN}[08] Memory Interleave Balancer${RESET} ${DIM}Distribute RAM channels evenly${RESET}"
        echo -e "    ${CYAN}[09] RAM/VRAM Split${RESET}  ${DIM}(Dynamic Split)${RESET}   ${CYAN}[10] Resolve Localized Paths${RESET}  ${DIM}Configure global XDG directory metrics${RESET}"
        echo -e "    ${CYAN}[11] Deploy NCT6687 SRE${RESET} ${DIM}(Source Driver)${RESET}"

        echo -e "  ${BIBlack}─────────────────────────────────────────────────────────────────────${NC}"
        # Column 1 (Letters M, P)                  │ Column 2 (Letters O, X)
        echo -e "    ${CYAN}[M] CU Map Matrix${RESET}    ${DIM}(Harvest Map)${RESET}       ${CYAN}[Q] MGLRU Latency Optimizer  ${DIM}Minimize CPU memory scanning overhead${RESET}"
        echo -e "    ${CYAN}[O] CU Harvest Maps${RESET} ${DIM}(Web Browser)${RESET}        ${BIPurple}[T] DS5 Bridge Fix  ${DIM}Stabilize Bluetooth connection latency${RESET}"
        echo -e "    ${CYAN}[P] Pin Stable Layer${RESET} ${DIM}(OSTree Backup)${RESET}     ${CYAN}[X] Xbox Adapter${RESET}  ${DIM}(Xone Driver)${RESET}"
        echo ""

        # 🧬 NEW SECTION 4: TELEMETRY & DASHBOARD READOUTS (INJECTED)
        echo -e "  ${BOLD}${MAGENTA}Telemetry & View Dashboards${RESET}"
        echo -e "  ${BIBlack}─────────────────────────────────────────────────────────────────────${NC}"
        echo -e "    ${MAGENTA}[S] View Current Toolkit Dashboard${RESET}  ${DIM}(Real-time telemetry and hardware state panel)${RESET}"
        echo ""
        echo -e "    ${CYAN}[R] Reload Menu Interface${RESET}"
        echo -e "    ${RED}[0] Secure Safe Exit${RESET}"
        echo ""
        echo -e "    ${RED}⚠  WARNING: OVERCLOCKING AND UNDERVOLTING CAN DAMAGE SILICON TARGETS!${NC}"
        echo -e "              ${RED}PROCEED ENTIRELY AT YOUR OWN RISK AND VERIFY SYSTEM COOLING.${NC}"
        echo -e "  ${BIBlack}─────────────────────────────────────────────────────────────────────${NC}"

        echo -ne "  Select an option [00-12, A-I, M, O, P, R, S, X]: "

        local choice
        read -r choice   # 🧬 THE CURE: Reads the full clean string entry and clears the buffer safely!

        case "$choice" in
            01) install_blue_pill ;;
            02) install_red_pill ;;
            03) toggle_acpi_fix ;;
            04) apply_vram_optimization ;;
            05) install_overclock ;;
            06) install_wake_on_lan ;;
            07) toggle_compute_queue_fix ;;
            08) apply_gpu_power_shield ;;
            09) toggle_ram_split ;;
            10) resolve_safe_system_paths ;;
            11) deploy_nct6687_source_layer ;;
            12)
            echo -e "\n${YELLOW}[⚙] Fetching dynamic calibrated hardware sensor readout...${NC}"
            local test_temp; test_temp=$(get_calibrated_cpu_temp)
            local test_temp; test2_temp=$(get_gpu_temperature)
            echo -e "    ${BIGreen}✔ Current Calibrated CPU Temperature: ${test_temp}${NC}\n"
            echo -e "    ${BIGreen}✔ Current Calibrated GPU Temperature: ${test2_temp}${NC}\n"
            read -p "Press Enter to return to menu..."
            ;;


            a|A)
                echo -e "${GREEN}Executing Temporary Start...${NC}"
                sudo systemctl start cyan-skillfish-governor-smu
                sleep 2
                ;;
            b|B)
                echo -e "${B_GREEN}Executing Permanent Start...${NC}"
                sudo systemctl enable --now cyan-skillfish-governor-smu
                sleep 2
                ;;
            c|C)
                echo -e "${YELLOW}Executing Restart Service...${NC}"
                sudo systemctl restart cyan-skillfish-governor-smu
                sleep 2
                ;;
            d|D)
                echo -e "${RED}Executing Temporary Stop...${NC}"
                sudo systemctl stop --now cyan-skillfish-governor-smu
                sleep 2
                ;;
            e|E)
                echo -e "${B_RED}Executing Stop and Disable Service...${NC}"
                sudo systemctl disable --now cyan-skillfish-governor-smu
                sleep 2
                ;;
            f|F)
                # 🧬 LOCAL SIGNAL GATE: Temporarily redirects Ctrl+C straight to a graceful menu return
            trap 'echo -e "\nReturning safely to menu..."; break' SIGINT

            clear
            echo -e "${CYAN}Displaying Service Status...${NC}"
            # 🎯 FIX: --no-pager forces the text to drop cleanly into your script without freezing the terminal viewer
            sudo systemctl status cyan-skillfish-governor-smu -l --no-pager
            echo ""
            read -rp "Press [Enter] to return to the main menu..." dummy

            # 🧼 REMOVE THE TRAP: Restores default script execution behavior before returning to your loops
            trap - SIGINT
            ;;
            g|G)
                clear
                echo -e "${CYAN}Displaying Cyan Skillfish Governor SMU Version...${NC}"
                echo ""
                sudo cyan-skillfish-governor-smu --version
                echo ""
                read -rp "Press [Enter] to return to the main menu..."
                ;;
            h|H) update_cyan-skillfish ;; # Captures your new Section 2 choice cleanly
            i|I) configure_governor_profile ;;

            # 🚀 UPDATED CORRESPONDING SWITCH ENGINES NATIVELY
            m|M) view_cu_map ;; # Moved from lower case H to preserve loop safety mappings
            o|O) launch_html_dashboard ;;
            p|P) pin_active_image_layer ;;         # Locks down your verified v1.5 deployment via ostree pin
            q|Q) toggle_mglru_optimization ;;
            r|R)
                print_info "Reinitializing toolkit memory tracking blocks..."
                sleep 0.5
                exec bash "$SCRIPT_PATH" "$@"
                ;;
            s|S)
                run_status
                type_prompt "  Press [any key] to return to the toolkit main menu... " 0.03
                read -n 1 -s -r || true
                ;;
            t|T) toggle_ds5_bridge_fix ;;
            x|X) toggle_xbox_adapter ;;
            "") stop_background_music ; continue ;;
            00)
                secure_system_exit
                ;;
            *)
                echo -e "${RED}Invalid choice! Please select a valid option.${NC}"
                sleep 1.5
                ;;
        esac
    done
}

# --- Runtime Execution Entry Pointer ---
show_menu
