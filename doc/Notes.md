Here's the complete, ready-to-use Ansible learning environment with Docker, including all configuration files and proper structure:


1. Project Structure
```
ansible_learning/
├── ansible
│   ├── config
│   │   ├── ansible.cfg
│   │   └── hosts_entry
│   ├── playbooks
│   │   └── ping_slaves.yml
│   └── scripts
│       └── ansible_configuration.sh
├── doc
│   └── Notes.md
├── docker
│   ├── dockerFile.ansible_master
│   └── dockerFile.ansible_slave
├── docker-compose.yml
├── Notes.txt
└── ReadME.md
```


2. ansible configurations files
ansible/config/ansible.cfg
```bash
[defaults]
inventory = /etc/ansible/hosts_entry
host_key_checking = False
interpreter_python = /usr/bin/python3
```

ansible/config/hosts_entry
```bash
[master]
ansible_master_node ansible_host=ansible_master_node ansible_user=ansible
# 
[slave_nodes]
ansible_slave_node_1 ansible_host=ansible_slave_node_1 ansible_user=ansible
ansible_slave_node_2 ansible_host=ansible_slave_node_2 ansible_user=ansible
# 
[all:vars]
ansible_python_interpreter=/usr/bin/python3
```

ansible/playbooks/ping_slaves.yml
```bash
---
- name: Get hostnames from slave nodes
  hosts: slaves  # This should match your inventory group name
  gather_facts: true  # Required to access the ansible_hostname fact
# 
  tasks:
    - name: Display hostname of each slave node
      debug:
        msg: "Hostname of {{ inventory_hostname }} is {{ ansible_hostname }}"
```

ansible/scripts/ansible_configuration.sh
```bash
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
```


3. Docker files
docker/dockerFile.ansible_master
```bash
FROM ubuntu:22.04
# 
# Install basic tools and Ansible
RUN apt-get update && apt-get install -y \
    sudo \
    openssh-server \
    python3 \
    python3-pip \
    sshpass \
    && rm -rf /var/lib/apt/lists/*
# 
# Install Ansible
RUN pip3 install ansible
# 
# Create ansible user
RUN useradd -m -s /bin/bash ansible && \
    echo "ansible:ansible" | chpasswd && \
    echo "ansible ALL=(ALL) NOPASSWD:ALL" >> /etc/sudoers
# 
# Configure SSH
RUN mkdir /var/run/sshd && \
    sed -i 's/#PermitRootLogin prohibit-password/PermitRootLogin yes/' /etc/ssh/sshd_config && \
    sed -i 's/#PasswordAuthentication yes/PasswordAuthentication yes/' /etc/ssh/sshd_config
# 
# Switch to ansible user
USER ansible
WORKDIR /home/ansible
# 
# Generate SSH key
RUN ssh-keygen -t rsa -f /home/ansible/.ssh/id_rsa -q -N ""
# 
# Prepare known_hosts
RUN mkdir -p /home/ansible/.ssh && \
    touch /home/ansible/.ssh/known_hosts && \
    chmod 600 /home/ansible/.ssh/known_hosts
# 
# Copy ansible configuration
COPY --chown=ansible:ansible ansible /etc/ansible
# 
EXPOSE 22
# 
CMD ["sudo", "/usr/sbin/sshd", "-D"]
```

docker/dockerFile.ansible_slave
```bash
FROM ubuntu:22.04
#
# Install basic tools and Python
RUN apt-get update && apt-get install -y \
    sudo \
    openssh-server \
    python3 \
    sshpass \
    && rm -rf /var/lib/apt/lists/*
#
# Create ansible user
RUN useradd -m -s /bin/bash ansible && \
    echo "ansible:ansible" | chpasswd && \
    echo "ansible ALL=(ALL) NOPASSWD:ALL" >> /etc/sudoers
#
# Configure SSH
RUN mkdir /var/run/sshd && \
    sed -i 's/#PermitRootLogin prohibit-password/PermitRootLogin yes/' /etc/ssh/sshd_config && \
    sed -i 's/#PasswordAuthentication yes/PasswordAuthentication yes/' /etc/ssh/sshd_config
#
USER ansible
WORKDIR /home/ansible
#
EXPOSE 22
#
CMD ["sudo", "/usr/sbin/sshd", "-D"]
```


4. Ignore files
.dockerignore
```bash
.git
.gitignore
.temp/
*.md
*.tmp
*.swp
```

.gitignore
```bash
.idea/
.vscode/
.temp/
*.retry
```


docker-compose.yml
```bash

name: ansible_cluster
services:
  ansible_master_node:
    image: ansible_master_node_image:latest
    build:
      context: .
      dockerfile: docker/dockerFile.ansible_master
    container_name: ansible_master_node
    hostname: ansible_master_node
    networks:
      ansible_net:
        ipv4_address: 172.30.0.10
    volumes:
      - ./ansible/config:/etc/ansible
      - ./ansible/scripts:/home/ansible/scripts
      - ./ansible/playbooks:/home/ansible/playbooks
    tty: true
    stdin_open: true
    depends_on:
      - ansible_slave_node_1
      - ansible_slave_node_2
  ansible_slave_node_1:
    image: ansible_slave_node_image:latest
    build:
      context: .
      dockerfile: docker/dockerFile.ansible_slave
    container_name: ansible_slave_node_1
    hostname: ansible_slave_node_1
    networks:
      ansible_net:
        ipv4_address: 172.30.0.11
    tty: true
  ansible_slave_node_2:
    image: ansible_slave_node_image:latest
    container_name: ansible_slave_node_2
    hostname: ansible_slave_node_2
    networks:
      ansible_net:
        ipv4_address: 172.30.0.12
    tty: true
networks:
  ansible_net:
    driver: bridge
    ipam:
      config:
        - subnet: 172.30.0.0/24
          gateway: 172.30.0.1
```


5. Command used
```
docker-compose build --no-cache
docker compose -f './docker-compose.yml' up -d
docker compose -f './docker-compose.yml' up -d ansible_master_node ansible_slave_node_1 ansible_slave_node_2
docker-compose ps
docker ps -a
docker exec -it ansible_master_node /bin/bash
docker exec ansible_master_node /bin/bash -c "chmod +x /home/ansible/scripts/ansible_configuration.sh"
docker exec ansible_master_node /bin/bash -c "sh /home/ansible/scripts/ansible_configuration.sh"
docker exec ansible_master_node /bin/bash -c "sh -x /home/ansible/scripts/ansible_configuration.sh"
docker exec -it ansible_slave_node_1 /bin/bash
docker exec -it ansible_slave_node_2 /bin/bash
docker compose stop ansible_cluster
docker compose -f './docker-compose.yml' down
docker compose down
docker-compose -f './docker-compose.yml' rm -fsv ansible_slave_2
```