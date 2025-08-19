# Ansible Learning Environment with Docker

A complete, ready-to-use Ansible learning environment with Docker, including all configuration files and proper structure. This environment provides an Ansible master node and two slave nodes for practicing Ansible automation. This project creates a self-contained Ansible learning lab using Docker. It consists of:

* 1 Master Node: An Ubuntu container with Ansible installed, configured to control the slaves.
* 2 Slave Nodes: Basic Ubuntu containers that will be managed by the master.
* A dedicated network: To allow the containers to communicate with each other using static IPs.
The goal is to simulate a real-world control node (master) managing multiple remote servers (slaves) without needing physical or cloud machines.

## Project Structure Explanation
The structure is logical and follows best practices for organizing Ansible projects.
```
ansible_learning/
├── ansible                           # All Ansible-specific configuration
│   ├── config                        # Core Ansible configuration files
│   │   ├── ansible.cfg               # ansible_configuration file to check the records in the hosts_entry file
│   │   └── hosts_entry               # Hosts entry file of ansible
│   ├── playbooks                     # Where you write your automation tasks (YAML files)
│   │   └── ping_slaves.yml           # ansible playbook to check the hostname on slave nodes
│   └── scripts                       # Helper shell scripts for setup
│       └── ansible_configuration.sh  # ansible script to configure the slave nodes to interact with master node
├── doc
│   └── Notes.md
├── docker                            # Docker definitions to build the images
│   ├── dockerFile.ansible_master     # DockerFile to create Master_Node
│   └── dockerFile.ansible_slave.     # DockerFile to create Multiple Slave_nodes
├── docker-compose.yml                # Orchestrates the building and running of the entire lab
├── Notes.txt                         # Your personal notes
└── ReadME.md                         # Project documentation
```

## Prerequisites
- Docker Engine installed
- Docker Compose installed
- Basic understanding of Ansible concepts

## Getting Started
### 1. Clone the Repository
```bash
git clone https://github.com/Aravind-Murugan/ansible_learning.git
cd ansible_learning
```

### 2. Build and Start the Environment
```bash
docker-compose build --no-cache
docker-compose up -d
```

#### This will create:
  1. Ansible master node (with Ansible installed)
  2. Ansible slave nodes (target machines)
  3. Set Up SSH Keys
      ```bash
      docker exec ansible_master_node /bin/bash -c "chmod +x /home/ansible/scripts/ansible_configuration.sh"
      docker exec ansible_master_node /bin/bash -c "sh /home/ansible/scripts/ansible_configuration.sh"
      ```

## Configuration Details
### Docker Containers
* Master Node (ansible_master_node): 
  * IP: 172.30.0.10
  * Has Ansible installed
  * Pre-configured SSH keys
  * Contains all Ansible configuration files
* Slave Nodes (ansible_slave_node_1, ansible_slave_node_2):
  * Ps: 172.30.0.11, 172.30.0.12
  * Python installed (required for Ansible)
  * SSH server configured

### Ansible Configuration
* Inventory file (ansible/hosts_entry) defines:
  * Master node group
  * Slave nodes group
  * Common variables (Python interpreter path)
* Ansible config (ansible/ansible.cfg) sets:
  * Inventory file location
  * Disabled host key checking (for learning environment)
  * Python interpreter path

### Sample Playbook
The included ping_slaves.yml playbook demonstrates basic Ansible functionality:
```bash
docker exec ansible_master_node /bin/bash -c "ansible-playbook /home/ansible/playbooks/ping_slaves.yml"
```
This playbook:
1. Gathers facts from slave nodes
2. Displays each slave's hostname
3. Collects all slave hostnames into a list
4. Displays the collected hostnames

### Management Commands
#### Start the Environment
```bash
docker-compose up -d
```
#### Access Containers
```bash
# Master node
docker exec -it ansible_master_node /bin/bash
#
# Slave nodes
docker exec -it ansible_slave_node_1 /bin/bash
docker exec -it ansible_slave_node_2 /bin/bash
```
#### Stop the Environment
```bash
docker-compose stop
```
#### Remove Specific Container
```bash
docker-compose rm -fsv ansible_slave_node_1
```
#### Destroy the Environment and container
```bash
docker-compose down
```

### Customization
You can easily modify this environment:
1. Add more slave nodes by:
    * Adding new services in docker-compose.yml
    * Updating the hosts_entry file
2. Change network settings in docker-compose.yml
3. Add more playbooks in the ansible/playbooks/ directory


### Best Practices for Learning
1. Start with simple ad-hoc commands:
```bash
ansible slave_nodes -m command -a "hostname"
```
2. Create new playbooks in the playbooks directory
3. Experiment with different Ansible modules
4. Practice inventory management by modifying hosts_entry


## Files Explaination
### 1. Ansible Configuration Files 

#### ansible/config/ansible.cfg
This file configures the Ansible engine itself on the master node.
* inventory = /etc/ansible/hosts_entry: Tells Ansible where to find the list of hosts it can manage.
* host_key_checking = False: Critical for labs. Disables the SSH prompt asking to confirm the identity of new hosts. In production, this should be True for security.
* interpreter_python = /usr/bin/python3: Explicitly tells Ansible to use Python 3, as Python 2 is deprecated.

#### ansible/config/hosts_entry
This is the inventory file. It's a list of all the servers Ansible knows about.
* [master], [slave_nodes]: These are groups. You can target all hosts in a group with a single command (e.g., ansible slave_nodes -m ping).
* ansible_host=...: Tells Ansible the hostname or IP to connect to.
* ansible_user=...: Specifies the user Ansible should use for SSH connections.
* [all:vars]: Sets variables for every host in the inventory. ansible_python_interpreter ensures all hosts use Python 3.

#### ansible/playbooks/ping_slaves.yml
This is a simple playbook—a blueprint for automation.
* name: A description of the playbook's purpose.
* hosts: slaves: This playbook will run on the group named slaves. (Note: The inventory defines slave_nodes, so this should be changed to slave_nodes to work correctly).
* gather_facts: true: Ansible connects to the hosts and collects useful system information (like the hostname, OS version, IP addresses, etc.).
* tasks: The list of actions to perform.
  * debug: This module prints messages. It uses the gathered ansible_hostname fact to display each node's hostname.

#### ansible/scripts/ansible_configuration.sh
This is a setup script that automates the final configuration steps after the containers are running.
* Variables: Define the password and connection strings for all nodes.
* execute_command function: A safety wrapper to run commands and stop the script if any fail.
* sshpass and ssh-copy-id: These commands automate copying the master's SSH public key to the slaves. This is what enables passwordless SSH, a core requirement for Ansible.
* SSH Tests: Verifies that the master can SSH into each slave without a password.
* Ansible Tests: Runs the ping module on all hosts and specific groups. Ansible's ping isn't ICMP; it's a test that verifies it can connect to the host via SSH and run Python. A pong response means success.

### 2. Dockerfiles
#### docker/dockerFile.ansible_master
A blueprint to build the Master Node image.
* Base Image: Starts from Ubuntu 22.04.
* Installs Packages:
  * openssh-server: For SSH access.
  * python3 & python3-pip: Ansible requires Python.
  * sshpass: Needed to automate SSH password entry during initial setup.
  * sudo: Allows privilege escalation.
* Installs Ansible via pip3.
* Creates the ansible user with password ansible and grants passwordless sudo access.
* Configures SSH to allow password authentication and root login (for simplicity in a lab).
* Generates an SSH Key Pair for the ansible user. This key will be copied to the slaves.
* Copies the Ansible config from your local ./ansible folder into the container's /etc/ansible.

#### docker/dockerFile.ansible_slave
A blueprint to build the Slave Node image. It's simpler than the master.
* Does NOT install Ansible. Slaves only need Python and SSH; the master does all the work.
* Creates the same ansible user with the same password. This is crucial for the SSH key-copying script to work.
* Configures SSH identically to the master.

### 3. Docker Compose File (docker-compose.yml)
This file orchestrates the entire environment. It defines all services (containers), their network, and their build instructions.

* services: Defines the three containers.
  * ansible_master_node:
    * build: Points to its Dockerfile.
    * volumes: This is key. It mounts your local ./ansible directory into the container. This means you can edit your playbooks and configs on your host machine, and the changes are immediately available inside the container.
    * depends_on: Ensures the slaves start before the master.
  * ansible_slave_node_1 & ansible_slave_node_2:
    * Simpler definitions. They use the built image and don't need volumes.
* networks: Creates a custom bridge network (ansible_net) with a defined subnet. Assigning static IPs (172.30.0.10, .11, .12) is excellent for a lab as it makes the hosts predictable, which is perfect for the static inventory file.

### 4. Command Explanation
This is your workflow for using the lab:
1. docker-compose build --no-cache
    * What it does: Builds the Docker images from the Dockerfiles. The --no-cache flag ensures you get a fresh build, ignoring any cached layers from previous builds.
    * When to use: First time setup or after making changes to a Dockerfile.
2. docker compose up -d
    * What it does: Creates and starts all containers in the background (-d for detached mode) based on the docker-compose.yml file.
3. docker-compose ps / docker ps -a
    * What it does: Lists the running containers. docker-compose ps only shows containers from this project. docker ps -a shows all containers on your system.
4. docker exec -it ansible_master_node /bin/bash
    * What it does: Opens an interactive Bash shell (-it) inside the running master container. This is your main window to practice Ansible commands.
5. docker exec ansible_master_node "chmod +x /home/ansible/scripts/ansible_configuration.sh"
    * What it does: Makes the setup script executable. This is needed because file permissions from the host volume might not be preserved correctly.
6. docker exec ansible_master_node "sh /home/ansible/scripts/ansible_configuration.sh"
    * What it does: Runs the crucial setup script. It copies SSH keys and tests connectivity. Your lab is not functional until you run this. The -x flag runs it in debug mode, showing each command as it executes.
7. docker compose down
    * What it does: Stops and removes all containers and the network created by docker-compose up. This is the correct way to clean up. Your data (playbooks) is safe on your host machine in the ./ansible directory.
## Summary of the Workflow
1. Build the images.
2. Start the lab with docker-compose up -d.
3. Log into the master node.
4. Run the configuration script to set up passwordless SSH.
5. Practice Ansible! (e.g., ansible all -m ping, ansible slave_nodes -a "hostname", run your playbooks with ansible-playbook playbooks/ping_slaves.yml).
6. Stop and clean up with docker-compose down when you're done.

This is a professional-grade learning environment that perfectly demonstrates Infrastructure as Code (IaC) principles by defining the entire lab in configuration files. Excellent work putting it together.