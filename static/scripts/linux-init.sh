#!/bin/bash
# Script name: linux-int.sh
# Author: King Tam
# Website: https://kingtam.eu.org
# Date: March 14, 2025
# Update: Aug 06, 2025
# Purpose: Linux Initialization

# Function to install packages
install_packages() {
    sudo apt update && sudo apt -y install git wget curl tree iperf3 vim tmux
    echo "Packages installed successfully!"
}

# Function to add a user
add_user() {
    read -p "Enter the username: " username
    sudo useradd -m -s /bin/bash $username
    echo "User $username added successfully!"
    sudo passwd $username
    read -p "Do you want to configure passwordless sudo access for $username? (y/n): " choice
    if [[ $choice == "y" ]]; then
        echo "$username ALL=(ALL) NOPASSWD: ALL" | sudo tee /etc/sudoers.d/$username
        sudo chmod 440 /etc/sudoers.d/$username
        echo "Passwordless sudo access configured for $username"
    fi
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
    cat >> ~/.vimrc << EOF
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
    cat << EOF > ~/.tmux.conf
## Change the prefix key to Ctrl + a (easier to reach than Ctrl + b)
# unbind C-b
# set-option -g prefix C-a
# bind C-a send-prefix

# Enable mouse support (for scrolling, resizing panes, etc.)
set -g mouse on

# Set the status bar to the top
set-option -g status-position top

# Use a more visually appealing status bar
set -g status-bg colour235
set -g status-fg white
set -g status-left-length 50
set -g status-right-length 50

# Reload the config file with Ctrl + a, then r
bind r source-file ~/.tmux.conf \; display "Reloaded ~/.tmux.conf"

# Start window and pane numbering at 1 (easier to switch to)
set -g base-index 1
setw -g pane-base-index 1

# Use vi mode for copy-paste (useful for vim users)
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

# Automatically renumber windows when one is closed
set-option -g renumber-windows on

# Increase scrollback buffer size
set -g history-limit 10000

# Enable true color support (for better colors in terminal)
set -g default-terminal "screen-256color"
set-option -ga terminal-overrides ",xterm-256color:Tc"
EOF
    echo "tmux configuration has been written to ~/.tmux.conf"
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
    echo "1. Install Packages (git wget curl tree iperf3 vim tmux)"
    echo "2. Add a User"
    echo "3. Enable Tab Completion"
    echo "4. Get Public Key from Github"
    echo "5. Install VIM-PLUG"
    echo "6. Configure tmux"
    echo "7. Install Docker"
    echo "0. Exit"
    echo "====================================="

    read -p "Enter your choice: " choice

    case $choice in
        1) install_packages ;;
        2) add_user ;;
        3) enable_tab_completion ;;
        4) get_public_key ;;
        5) install_vim_plug ;;
        6) configure_tmux ;;
        7) install_docker ;;
        0) echo "Goodbye!"; exit ;;
        *) echo "Invalid choice. Please try again." ;;
    esac

    read -p "Press Enter to continue..."
done