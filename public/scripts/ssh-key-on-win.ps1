# Script name: ssh-key-on-win.ps1
# Author: King Tam
# Website: https://kingtam.eu.org
# Date: March 29, 2025
# Purpose: Deploy a SSH Public key on Windows.
#

# Check if OpenSSH Server is installed
$sshCapability = Get-WindowsCapability -Online | Where-Object { $_.Name -eq "OpenSSH.Server~~~~0.0.1.0" }

if ($sshCapability.State -eq "Installed") {
    Write-Output "OpenSSH Server is already installed. Skipping installation."
} else {
    # Install OpenSSH Server
    Add-WindowsCapability -Online -Name OpenSSH.Server~~~~0.0.1.0
    Write-Output "OpenSSH Server has been installed."
}

# Check if SSH service is running
$sshService = Get-Service -Name "sshd" -ErrorAction SilentlyContinue

if ($sshService.Status -eq "Running") {
    Write-Output "SSH service is already running. Skipping service start."
} else {
    # Configure SSH service to start automatically and start it
    Set-Service -Name sshd -StartupType 'Automatic'
    Start-Service -Name sshd
    Write-Output "SSH service has been started."
}

# Fetch the SSH public key using curl
(Invoke-WebRequest -Uri "https://github.com/sillydanny.keys").Content | Out-File -Append -Encoding utf8 "$HOME\administrators_authorized_keys"

# Create target directory if missing
if (!(Test-Path "$env:ProgramData\ssh")) {
    New-Item -ItemType Directory -Path "$env:ProgramData\ssh" -Force
}

# Move the file (adjust source path if needed)
Move-Item -Path "$HOME\administrators_authorized_keys" -Destination "$env:ProgramData\ssh\" -Force

# Change to the SSH directory
Set-Location -Path "$env:ProgramData\ssh"

# Optional: Modify file permissions (uncomment if needed)
# icacls administrators_authorized_keys /inheritance:r /grant "Administrators:F" /grant "SYSTEM:F"

# Display network configuration details
ipconfig /all