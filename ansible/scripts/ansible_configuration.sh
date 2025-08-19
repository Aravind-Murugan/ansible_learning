#!/bin/bash
# 
# Ansible Configuration Script
# This script sets up passwordless SSH between master and slave nodes
# and tests the Ansible connectivity
# 
# Define variables
PASSWORD="ansible"
MASTER_NODE="ansible@ansible_master_node"
SLAVE_NODE_1="ansible@ansible_slave_node_1"
SLAVE_NODE_2="ansible@ansible_slave_node_2"
# 
# Function to execute command with error handling
execute_command() {
    echo "Executing: $1"
    if ! eval "$1"; then
        echo "Error executing: $1"
        exit 1
    fi
    echo ""
}
# 
# Copy SSH keys to all nodes
echo "Setting up passwordless SSH..."
execute_command "sshpass -p \"$PASSWORD\" ssh-copy-id -o StrictHostKeyChecking=no $MASTER_NODE"
execute_command "sshpass -p \"$PASSWORD\" ssh-copy-id -o StrictHostKeyChecking=no $SLAVE_NODE_1"
execute_command "sshpass -p \"$PASSWORD\" ssh-copy-id -o StrictHostKeyChecking=no $SLAVE_NODE_2"
# 
# Test SSH connections
echo "Testing SSH connections..."
execute_command "ssh -o StrictHostKeyChecking=no $SLAVE_NODE_1 'echo Connected to slave node 1'"
execute_command "ssh -o StrictHostKeyChecking=no $SLAVE_NODE_2 'echo Connected to slave node 2'"
# 
# Test Ansible connectivity
echo "Testing Ansible connectivity..."
execute_command "ansible all -m ping"
execute_command "ansible master -m ping"
execute_command "ansible slave_nodes -m ping"
# 
echo ""
echo "Ansible configuration completed successfully!"