#!/bin/sh
# Script name: alpine-init-merged.sh
# Purpose: Merged & Optimized Alpine Linux Initialization (Vim only)

set -e

# Require root privileges
if [ "$(id -u)" -ne 0 ]; then
    echo "Error: Please run this script as root (e.g., doas/sudo or root shell)."
    exit 1
fi

# 1. Set Timezone
set_timezone() {
    printf "Enter timezone [default: Asia/Hong_Kong]: "
    read -r tz
    tz="${tz:-Asia/Hong_Kong}"
    apk add --no-cache tzdata >/dev/null 2>&1 || true
    setup-timezone -z "$tz"
    echo "Timezone set to: $tz"
    date
}

# 2. Setup Dynamic MOTD
setup_motd() {
    echo "=== Setting up dynamic MOTD ==="
    rc-service crond start || true
    rc-update add crond default

    cat > /etc/periodic/15min/motd << 'EOF'
#!/bin/sh
PRETTY_NAME=$(awk -F= '$1=="PRETTY_NAME" { print $2 }' /etc/os-release | tr -d '"')
VERSION_ID=$(awk -F= '$1=="VERSION_ID" { print $2 }' /etc/os-release)
UPTIME_SEC=$(cut -d '.' -f1 /proc/uptime)
UPTIME_DAYS=$((UPTIME_SEC % 31556926 / 86400))
UPTIME_HOURS=$((UPTIME_SEC % 31556926 % 86400 / 3600))
UPTIME_MINUTES=$((UPTIME_SEC % 31556926 % 86400 % 3600 / 60))
IP_ADDR=$(ip -4 addr show eth0 2>/dev/null | awk '/inet / {print $2}' | cut -d/ -f1 || echo "N/A")

cat > /etc/motd << INNER_EOF
%+++++++++++++++++++++++++++++++ SERVER INFO ++++++++++++++++++++++++++++++++%
%
% Name: $(hostname)
Uptime: $UPTIME_DAYS days, $UPTIME_HOURS hours, $UPTIME_MINUTES minutes
CPU: $(grep -m1 'model name' /proc/cpuinfo | cut -d':' -f2 | sed 's/^ *//')
Memory: $(free -m | awk 'NR==2 {print $2}')M (Free: $(free -m | awk 'NR==2 {print $4}')M)
Swap: $(free -m | awk 'NR==3 {print $2}')M (Free: $(free -m | awk 'NR==3 {print $4}')M)
Disk (/): $(df -h / | awk 'NR==2 {print $2}') (Free: $(df -h / | awk 'NR==2 {print $4}'))
Kernel: $(uname -r)
Distro: $PRETTY_NAME Version $VERSION_ID
CPU Load: $(awk '{print $1 ", " $2 ", " $3}' /proc/loadavg)
eth0 Address: $IP_ADDR
%
%
++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++%
INNER_EOF
EOF

    chmod a+x /etc/periodic/15min/motd
    run-parts --test /etc/periodic/15min
    /etc/periodic/15min/motd
    echo "Dynamic MOTD configured!"
}

# 3. Install Base Packages
install_packages() {
    echo "=== Installing base packages ==="
    apk update
    apk add --no-cache git wget curl tree iperf3 vim tmux sudo openssh
    echo "Packages installed successfully!"
}

# 4. Install & Switch to Bash + Tab Completion
setup_bash() {
    echo "=== Installing and configuring Bash ==="
    apk add --no-cache bash bash-doc bash-completion

    # Change root's default shell from ash to bash
    sed -i 's|^root:\(.*\):/bin/ash$|root:\1:/bin/bash|' /etc/passwd

    # Configure ~/.bash_profile (idempotent)
    touch ~/.bash_profile
    if ! grep -q "alias update='apk update && apk upgrade'" ~/.bash_profile; then
        cat >> ~/.bash_profile << 'EOF'

# Custom Alpine Bash Settings
alias update='apk update && apk upgrade'
export HISTTIMEFORMAT="%d/%m/%y %T "
alias l='ls -CF'
alias la='ls -A'
alias ll='ls -alhF'
alias ls='ls --color=auto'
[ -f /etc/profile.d/bash_completion.sh ] && . /etc/profile.d/bash_completion.sh
export PS1="\[\e[31m\][\[\e[m\]\[\e[38;5;172m\]\u\[\e[m\]@\[\e[38;5;153m\]\h\[\e[m\] \[\e[38;5;214m\]\W\[\e[m\]\[\e[31m\]]\[\e[m\]\\$ "
EOF
    fi

    # Enable case-insensitive tab completion
    touch ~/.inputrc
    if ! grep -q "completion-ignore-case" ~/.inputrc; then
        echo "set completion-ignore-case on" >> ~/.inputrc
    fi

    echo "Bash and case-insensitive tab completion configured!"
}

# 5. Add a New User with Sudo
add_user() {
    apk add --no-cache sudo bash >/dev/null 2>&1 || true
    printf "Enter the username [default: user]: "
    read -r username
    username="${username:-user}"

    if id "$username" >/dev/null 2>&1; then
        echo "User $username already exists."
    else
        adduser -g "$username" -s /bin/bash "$username"
        echo "User $username added successfully!"
    fi

    printf "Configure passwordless sudo for %s? (y/n): " "$username"
    read -r choice
    case "$choice" in
        [Yy]*)
            echo "$username ALL=(ALL) NOPASSWD: ALL" > "/etc/sudoers.d/$username"
            echo "Passwordless sudo configured for $username"
            ;;
        *)
            echo "$username ALL=(ALL) ALL" > "/etc/sudoers.d/$username"
            echo "Password-required sudo configured for $username"
            ;;
    esac
    chmod 0440 "/etc/sudoers.d/$username"
}

# 6. Setup OpenSSH & Retrieve GitHub Public Key
setup_ssh() {
    echo "=== Setting up OpenSSH ==="
    apk add --no-cache openssh curl
    rc-update add sshd default
    rc-service sshd start || true

    printf "Enter target user for GitHub SSH key [default: root]: "
    read -r target_user
    target_user="${target_user:-root}"

    printf "Enter GitHub username [default: sillydanny]: "
    read -r gh_user
    gh_user="${gh_user:-sillydanny}"

    target_home=$(awk -F: -v u="$target_user" '$1==u {print $6}' /etc/passwd)
    if [ -n "$target_home" ]; then
        mkdir -p "$target_home/.ssh"
        chmod 700 "$target_home/.ssh"
        curl -fsSL "https://github.com/${gh_user}.keys" >> "$target_home/.ssh/authorized_keys"
        chmod 600 "$target_home/.ssh/authorized_keys"
        chown -R "$target_user:$target_user" "$target_home/.ssh"
        echo "Public key(s) from GitHub ($gh_user) added to $target_home/.ssh/authorized_keys"
    else
        echo "Warning: Could not find home directory for $target_user"
    fi

    printf "Disable SSH password authentication? (Ensure key login works first!) (y/n): "
    read -r disable_pw
    case "$disable_pw" in
        [Yy]*)
            if grep -q "^#\?PasswordAuthentication" /etc/ssh/sshd_config; then
                sed -i 's/^#\?PasswordAuthentication.*/PasswordAuthentication no/' /etc/ssh/sshd_config
            else
                echo "PasswordAuthentication no" >> /etc/ssh/sshd_config
            fi
            rc-service sshd restart
            echo "Password authentication disabled!"
            ;;
    esac
}

# 7. Install Vim-Plug & Plugins (Vim only)
install_vim_plug() {
    echo "=== Installing Vim-Plug for Vim ==="
    apk add --no-cache vim curl git

    curl -fLo ~/.vim/autoload/plug.vim --create-dirs \
        https://raw.githubusercontent.com/junegunn/vim-plug/master/plug.vim

    cat > ~/.vimrc << 'EOF'
call plug#begin('~/.vim/plugged')
Plug 'vim-airline/vim-airline'
Plug 'vim-airline/vim-airline-themes'
Plug 'tpope/vim-commentary'
Plug 'scrooloose/nerdtree'
Plug 'joshdick/onedark.vim'
Plug 'octol/vim-cpp-enhanced-highlight'
call plug#end()
nnoremap <F5> :NERDTreeToggle<CR>
syntax enable
set background=dark
set encoding=utf8
set ffs=unix,dos,mac
set t_Co=256
let g:airline_powerline_fonts=1
let g:airline#extensions#tabline#enabled=1
let g:cpp_class_scope_highlight=1
let g:cpp_member_variable_highlight=1
let g:cpp_experimental_simple_template_highlight=1
let g:cpp_concepts_highlight=1
autocmd FileType toml,txt,c,cpp,cs,java,kotlin,yaml,apache setlocal commentstring=#\ %s
EOF

    echo "Installing plugins headlessly..."
    vim +PlugInstall +qall >/dev/null 2>&1 || true
    echo "Vim plugins installed!"
}

# 8. Configure tmux
configure_tmux() {
    echo "=== Configuring tmux ==="
    apk add --no-cache tmux
    cat > ~/.tmux.conf << 'EOF'
## Change the prefix key to Ctrl + a (optional)
# unbind C-b
# set-option -g prefix C-a
# bind C-a send-prefix

# Enable mouse support
set -g mouse on

# Set the status bar to the top
set-option -g status-position top

# Status bar appearance
set -g status-bg colour235
set -g status-fg white
set -g status-left-length 50
set -g status-right-length 50

# Reload config with prefix + r
bind r source-file ~/.tmux.conf \; display "Reloaded ~/.tmux.conf"

# Start window and pane numbering at 1
set -g base-index 1
setw -g pane-base-index 1

# Use vi mode for copy-paste
setw -g mode-keys vi

# Easier window navigation
bind-key h select-pane -L
bind-key j select-pane -D
bind-key k select-pane -U
bind-key l select-pane -R

# Resize panes more easily
bind-key -r H resize-pane -L 5
bind-key -r J resize-pane -D 5
bind-key -r K resize-pane -U 5
bind-key -r L resize-pane -R 5

# Automatically renumber windows
set-option -g renumber-windows on

# Increase scrollback buffer size
set -g history-limit 10000

# Enable true color support
set -g default-terminal "screen-256color"
set-option -ga terminal-overrides ",xterm-256color:Tc"
EOF
    echo "tmux configuration written to ~/.tmux.conf"
}

# 9. Install Docker (Alpine native)
install_docker() {
    echo "=== Installing Docker ==="
    apk update
    apk add --no-cache docker docker-cli-compose
    rc-update add docker default
    service docker start || true

    printf "Add a user to the docker group? (leave blank to skip): "
    read -r docker_user
    if [ -n "$docker_user" ]; then
        addgroup "$docker_user" docker
        echo "Added $docker_user to docker group. Re-log in for it to take effect."
    fi
    echo "Docker installed and started!"
}

# 10. Enable Unprivileged ICMP (Ping)
enable_ping() {
    echo "=== Enabling unprivileged ICMP (Ping) ==="
    echo 'net.ipv4.ping_group_range = 0 65534' > /etc/sysctl.d/99-allow-ping.conf
    sysctl -p /etc/sysctl.d/99-allow-ping.conf
    echo "Unprivileged ping enabled!"
}

# Run all non-destructive steps
run_all() {
    set_timezone
    setup_motd
    install_packages
    setup_bash
    install_vim_plug
    configure_tmux
    enable_ping
    echo "=== Core setup complete! Run options 5, 6, and 9 manually for user, SSH, and Docker. ==="
}

# Main Menu
while true; do
    clear
    echo "=== Alpine Linux Initialization Settings ==="
    echo " 1. Set Timezone"
    echo " 2. Setup Dynamic MOTD"
    echo " 3. Install Base Packages (git wget curl tree iperf3 vim tmux sudo openssh)"
    echo " 4. Install & Switch to Bash + Tab Completion"
    echo " 5. Add a User with Sudo"
    echo " 6. Setup OpenSSH & Fetch GitHub Public Key"
    echo " 7. Install Vim-Plug & Plugins (Vim)"
    echo " 8. Configure tmux"
    echo " 9. Install Docker (Alpine Native + Compose)"
    echo "10. Enable Unprivileged Ping (ICMP)"
    echo "11. Run All Core Steps (1, 2, 3, 4, 7, 8, 10)"
    echo " 0. Exit"
    echo "============================================"

    printf "Enter your choice: "
    read -r choice

    case "$choice" in
        1) set_timezone ;;
        2) setup_motd ;;
        3) install_packages ;;
        4) setup_bash ;;
        5) add_user ;;
        6) setup_ssh ;;
        7) install_vim_plug ;;
        8) configure_tmux ;;
        9) install_docker ;;
        10) enable_ping ;;
        11) run_all ;;
        0) echo "Goodbye!"; exit 0 ;;
        *) echo "Invalid choice. Please try again." ;;
    esac

    printf "Press Enter to continue..."
    read -r _
done