#!/bin/bash
# Script name: pve-vm.sh
# Author: King Tam
# Website: https://kingtam.eu.org
# Date: Mar 24, 2025
# Purpose: Deploy a ROS vm on PVE 
# MikroTik 7.18.2 (stable)
# Login: admin
# Password: nil

set -e  # Exit immediately if a command exits with a non-zero status

# Function to prompt for a valid numeric VMID
get_valid_vmid() {
    while true; do
        read -p "Enter a VMID (digits only): " VMID
        
        # Check if VMID is numeric
        if [[ ! "$VMID" =~ ^[0-9]+$ ]]; then
            echo "Invalid VMID. Please enter digits only."
            continue
        fi
        
        # Check if VMID already exists
        if qm status "$VMID" &> /dev/null; then
            echo "VMID $VMID already exists. Please choose another one."
        else
            # Return the valid VMID
            echo "$VMID"
            return
        fi
    done
}

# Get a valid VMID
VMID=$(get_valid_vmid)

# Download the RouterOS image to the specified path
IMG_URL="https://apps.kingtam.eu.org/apps/ROS_7.18.2.zip"
DESTINATION_PATH="/var/lib/vz/dump/ROS_7.18.2.zip"

echo "Downloading RouterOS image from $IMG_URL..."
wget -O "$DESTINATION_PATH" "$IMG_URL"

# Unzip the RouterOS image
if ! command -v unzip &> /dev/null
then
    echo "Installing unzip"
    apt-get update
    apt-get install unzip -y
fi
echo "Unzipping the downloaded file..."
unzip "$DESTINATION_PATH" -d "/var/lib/vz/dump/" || { echo "Failed to unzip the file."; exit 1; }

# Restore the VM from the backup image
echo "Restoring VM from backup..."
qmrestore local:backup/vzdump-qemu-ROS-7.18.2.vma.zst "$VMID"

# Set network configurations
echo "Configuring VM network interfaces..."
qm set "$VMID" --net0 virtio,bridge=vmbr0

# Check if vmbr1 exists
if grep -q "vmbr1" /etc/network/interfaces; then
    qm set "$VMID" --net1 virtio,bridge=vmbr1
    echo "Configured net1 with vmbr1 for VM $VMID."
else
    echo "vmbr1 not found. Skipping net1 configuration."
fi

# Remove the downloaded zip file
if [ -f "$DESTINATION_PATH" ]; then
    echo "Removing downloaded file: $DESTINATION_PATH"
    rm -f "$DESTINATION_PATH"
else
    echo "Downloaded file not found. Skipping removal."
fi

echo "VM $VMID has been successfully deployed and configured with RouterOS!"

# Start the VM
echo "Starting VM $VMID..."
qm start "$VMID"

# Display login credentials
echo "===================================="
echo "VM $VMID has been successfully deployed and started!"
echo "Login Credentials:"
echo "Username: admin"
echo "Password: NIL"
echo "Address: 192.168.88.1"
echo "===================================="
