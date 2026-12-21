#!/bin/bash
# Script name: linux-int.sh
# Author: King Tam
# Website: https://kingtam.eu.org
# Date: March 14, 2025
# Update: Oct 10, 2025
# Purpose: Linux Initialization for Manjaro

# Function to configure Manjaro mirrors
configure_manjaro_mirrors() {
    sudo pacman-mirrors --fasttrack 20 && sudo pacman -Syyu --noconfirm
    echo "Manjaro mirrors updated successfully!"
}

# Function to install packages
install_packages() {
    sudo pacman -Syu --noconfirm git wget curl tree iperf3 vim tmux
    echo "Packages installed successfully!"
}

# Function to configure passwordless sudo for current user
configure_passwordless_sudo() {
    current_user=$(whoami)
    echo "$current_user ALL=(ALL) NOPASSWD: ALL" | sudo tee /etc/sudoers.d/"$current_user"
    sudo chmod 440 /etc/sudoers.d/"$current_user"
    echo "Passwordless sudo access configured for $current_user"
}

# Function to enable tab completion
enable_tab_completion() {
    echo "set completion-ignore-case on" >> ~/.inputrc
    echo "Tab completion enabled!"
}

# Function to retrieve public key from Github
get_public_key() {
    bash <(curl -fsSL git.io/key.sh) -g sillydanny
    echo "https://github.com/settings/keys"
    echo "Retrieve public key successfully!"
}

# Function to install VIM-PLUG
install_vim_plug() {
    curl -fLo ~/.vim/autoload/plug.vim --create-dirs \
        https://raw.githubusercontent.com/junegunn/vim-plug/master/plug.vim
    cat >> ~/.vimrc << 'EOF'
call plug#begin()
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
    echo "VIM-PLUG installed successfully!"
    echo "Please open VIM and run :PlugInstall to install the plugins."
}

# Function to configure tmux
configure_tmux() {
    cat << 'EOF' > ~/.tmux.conf
set -g mouse on
set-option -g status-position top
set -g status-bg colour235
set -g status-fg white
set -g status-left-length 50
set -g status-right-length 50
bind r source-file ~/.tmux.conf \; display "Reloaded ~/.tmux.conf"
set -g base-index 1
setw -g pane-base-index 1
setw -g mode-keys vi
bind-key h select-pane -L
bind-key j select-pane -D
bind-key k select-pane -U
bind-key l select-pane -R
bind-key -r H resize-pane -L 5
bind-key -r J resize-pane -D 5
bind-key -r K resize-pane -U 5
bind-key -r L resize-pane -R 5
set-option -g renumber-windows on
set -g history-limit 10000
set -g default-terminal "screen-256color"
set-option -ga terminal-overrides ",xterm-256color:Tc"
EOF
    echo "tmux configuration has been written to ~/.tmux.conf"
}

# Function to install Fcitx5 input method
install_fcitx() {
    sudo pacman -S --noconfirm fcitx5-im fcitx5-configtool fcitx5-chinese-addons manjaro-asian-input-support-fcitx5 fcitx5-table-extra
    echo "Fcitx5 input method installed successfully!"
}

# Function to install Google Chrome
install_google_chrome() {
    pamac build google-chrome
    echo "Google Chrome installed successfully!"
}

# Function to install Docker
install_docker() {
    curl -fsSL https://get.docker.com -o get-docker.sh
    sh get-docker.sh
    echo "Docker installed successfully!"
}

# Main Menu
while true; do
    clear
    echo "=== Linux Initialization Settings ==="
    echo "1. Configure Manjaro Mirrors"
    echo "2. Install Packages (git wget curl tree iperf3 vim tmux)"
    echo "3. Configure Passwordless Sudo for Current User"
    echo "4. Enable Tab Completion"
    echo "5. Get Public Key from Github"
    echo "6. Install VIM-PLUG"
    echo "7. Configure tmux"
    echo "8. Install Fcitx5 Input Method"
    echo "9. Install Google Chrome"
    echo "10. Install Docker"
    echo "0. Exit"
    echo "====================================="

    read -p "Enter your choice: " choice

    case $choice in
        1) configure_manjaro_mirrors ;;
        2) install_packages ;;
        3) configure_passwordless_sudo ;;
        4) enable_tab_completion ;;
        5) get_public_key ;;
        6) install_vim_plug ;;
        7) configure_tmux ;;
        8) install_fcitx ;;
        9) install_google_chrome ;;
        10) install_docker ;;
        0) echo "Goodbye!"; exit ;;
        *) echo "Invalid choice. Please try again." ;;
    esac

    read -p "Press Enter to continue..."
done
