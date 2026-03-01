# 🚀 Deploy 3 Nodes of Kubernetes using Ansible

![Kubernetes](https://img.shields.io/badge/Kubernetes-1.29-blue?logo=kubernetes)
![Ansible](https://img.shields.io/badge/Ansible-2.15+-red?logo=ansible)
![Ubuntu](https://img.shields.io/badge/Ubuntu-22.04_LTS-orange?logo=ubuntu)
![Multipass](https://img.shields.io/badge/Multipass-1.13+-purple)
![License](https://img.shields.io/badge/License-MIT-green)

> **Automated deployment of a production-ready Kubernetes cluster (1 Master + 2 Workers) using Ansible on Multipass VMs running Ubuntu 22.04 LTS**

---

## 📋 Table of Contents

- [Architecture](#-architecture)
- [Prerequisites](#-prerequisites)
- [Multipass Installation](#-multipass-installation)
- [Node Setup](#-node-setup)
- [Project Structure](#-project-structure)
- [Configuration](#-configuration)
- [Deployment](#-deployment)
- [Verification](#-verification)
- [Troubleshooting](#-troubleshooting)

---

## 🏗️ Architecture

```
┌─────────────────────────────────────────────────────────────┐
│            HOST MACHINE (macOS/Linux/Windows)               │
│                                                             │
│  ┌──────────────────────────────────────────────────────┐   │
│  │               Multipass Virtual Network              │   │
│  │                  (192.168.64.0/24)                   │   │
│  │                                                      │   │
│  │  ┌─────────────┐   SSH/Ansible   ┌────────────────┐  │   │
│  │  │             │ ──────────────► │                │  │   │
│  │  │  Ansible    │                 │  Master Node   │  │   │
│  │  │  Control    │                 │  (k8s-master)  │  │   │
│  │  │  Node       │                 │  2 CPU / 4GB   │  │   │
│  │  │  2CPU/2GB   │ ──────────────► │────────────────│  │   │
│  │  │             │                 │  Worker Node 1 │  │   │
│  │  │  Runs all   │                 │  (k8s-worker1) │  │   │
│  │  │  Ansible    │                 │  2 CPU / 4GB   │  │   │
│  │  │  Playbooks  │ ──────────────► │────────────────│  │   │
│  │  │             │                 │  Worker Node 2 │  │   │
│  │  └─────────────┘                 │  (k8s-worker2) │  │   │
│  │                                  │  2 CPU / 4GB   │  │   │
│  │                                  └────────────────┘  │   │
│  └──────────────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────────────┘

Kubernetes Cluster:
  Master:  Control Plane (API Server, etcd, Scheduler, Controller Manager)
  Worker1: Data Plane (Pods, Services, Deployments)
  Worker2: Data Plane (Pods, Services, Deployments)
  CNI:     Flannel (Pod Network: 10.244.0.0/16)
```

---

## ✅ Prerequisites

| Tool | Version | Purpose |
|------|---------|---------|
| Multipass | 1.13+ | VM provisioning |
| Ubuntu | 22.04 LTS | OS for all nodes |
| Ansible | 2.15+ | Automation |
| Python | 3.8+ | Ansible dependency |
| SSH | Any | Node communication |

---

## 🖥️ Multipass Installation

### macOS
```bash
# Using Homebrew
brew install --cask multipass

# Verify installation
multipass version
```

### Windows
```powershell
# Download the installer
# Visit: https://multipass.run/install

# Or using winget
winget install Canonical.Multipass

# Verify installation
multipass version
```

### Linux (Ubuntu/Debian)
```bash
# Using Snap
sudo snap install multipass

# Verify installation
multipass version
```

---

## 🖧 Node Setup

### Step 1 — Launch All 4 Nodes

```bash
# Launch Ansible Control Node
multipass launch --name ansible-node \
  --cpus 2 \
  --memory 2G \
  --disk 20G \
  22.04

# Launch Kubernetes Master Node
multipass launch --name k8s-master \
  --cpus 2 \
  --memory 2G \
  --disk 30G \
  22.04

# Launch Worker Node 1
multipass launch --name k8s-worker1 \
  --cpus 2 \
  --memory 2G \
  --disk 30G \
  22.04

# Launch Worker Node 2
multipass launch --name k8s-worker2 \
  --cpus 2 \
  --memory 2G \
  --disk 30G \
  22.04
```

### Step 2 — Verify All Nodes Are Running

```bash
multipass list
```

Expected output:
```
Name            State    IPv4             Image
ansible-node    Running  192.168.64.10   Ubuntu 22.04 LTS
k8s-master      Running  192.168.64.11   Ubuntu 22.04 LTS
k8s-worker1     Running  192.168.64.12   Ubuntu 22.04 LTS
k8s-worker2     Running  192.168.64.13   Ubuntu 22.04 LTS
```

### Step 3 — Set Up SSH Keys on Ansible Node

```bash
# Enter the Ansible node
multipass shell ansible-node

# Generate SSH key
ssh-keygen -t rsa -b 4096 -C "ansible@ansible-node" -f ~/.ssh/id_rsa -N ""

# Display the public key (copy this!)
cat ~/.ssh/id_rsa.pub
```

### Step 4 — Copy SSH Key to All K8s Nodes

On your **host machine**, run:
```bash
# Get the public key
PUB_KEY=$(multipass exec ansible-node -- cat /home/ubuntu/.ssh/id_rsa.pub)

# Add to master
multipass exec k8s-master -- bash -c "mkdir -p ~/.ssh && echo '$PUB_KEY' >> ~/.ssh/authorized_keys && chmod 600 ~/.ssh/authorized_keys"

# Add to worker1
multipass exec k8s-worker1 -- bash -c "mkdir -p ~/.ssh && echo '$PUB_KEY' >> ~/.ssh/authorized_keys && chmod 600 ~/.ssh/authorized_keys"

# Add to worker2
multipass exec k8s-worker2 -- bash -c "mkdir -p ~/.ssh && echo '$PUB_KEY' >> ~/.ssh/authorized_keys && chmod 600 ~/.ssh/authorized_keys"
```

### Step 5 — Install Ansible on Ansible-Node

```bash
# Enter ansible-node
multipass shell ansible-node

# Update and install Ansible
sudo apt-get update -y
sudo apt-get install -y software-properties-common
sudo add-apt-repository --yes --update ppa:ansible/ansible
sudo apt-get install -y ansible python3-pip

# Verify
ansible --version
```

### Step 6 — Clone This Repository on Ansible-Node

```bash
# Inside ansible-node
sudo apt-get install -y git
git clone https://github.com/YOUR_USERNAME/deploy-k8s-ansible.git
cd deploy-k8s-ansible
```

---

## 📁 Project Structure

```
deploy-k8s-ansible/
├── README.md
├── ansible/
│   ├── ansible.cfg                    # Ansible global configuration
│   ├── inventory/
│   │   └── hosts.ini                  # Node IP addresses & groups
│   ├── playbooks/
│   │   ├── 00_ping_test.yml           # Connectivity test
│   │   ├── 01_common_setup.yml        # OS prep for all nodes
│   │   ├── 02_install_containerd.yml  # Container runtime
│   │   ├── 03_install_kubernetes.yml  # kubeadm, kubelet, kubectl
│   │   ├── 04_init_master.yml         # kubeadm init + CNI
│   │   ├── 05_join_workers.yml        # Join workers to cluster
│   │   ├── 06_verify_cluster.yml      # Cluster health check
│   │   └── site.yml                   # Master playbook (runs all)
│   └── roles/
│       ├── common/                    # Shared setup tasks
│       ├── master/                    # Master-specific tasks
│       └── worker/                    # Worker-specific tasks
├── scripts/
│   ├── setup_multipass.sh             # Create all VMs
│   ├── setup_ssh.sh                   # SSH key distribution
│   ├── teardown.sh                    # Destroy all VMs
│   └── get_ips.sh                     # Fetch node IPs
├── docs/
│   ├── SETUP.md                       # Detailed setup guide
│   ├── TROUBLESHOOTING.md             # Common issues & fixes
│   └── ARCHITECTURE.md               # Detailed architecture
└── architecture/
    └── diagram.png                    # Architecture diagram
```

---

## ⚙️ Configuration

### Update `ansible/inventory/hosts.ini` with your node IPs:

```bash
# Get IPs from multipass
multipass info k8s-master | grep IPv4
multipass info k8s-worker1 | grep IPv4
multipass info k8s-worker2 | grep IPv4
```

Then edit `ansible/inventory/hosts.ini` with the real IPs.

---

## 🚀 Deployment

### Option A — Run All Playbooks at Once (Recommended)

```bash
# From inside ansible-node, in project directory
cd ansible
ansible-playbook playbooks/site.yml
```

### Option B — Run Step by Step

```bash
cd ansible

# 1. Test connectivity
ansible-playbook playbooks/00_ping_test.yml

# 2. Common OS setup
ansible-playbook playbooks/01_common_setup.yml

# 3. Install container runtime
ansible-playbook playbooks/02_install_containerd.yml

# 4. Install Kubernetes tools
ansible-playbook playbooks/03_install_kubernetes.yml

# 5. Initialize master
ansible-playbook playbooks/04_init_master.yml

# 6. Join workers
ansible-playbook playbooks/05_join_workers.yml

# 7. Verify cluster
ansible-playbook playbooks/06_verify_cluster.yml
```

---

## ✅ Verification

```bash
# SSH into master
multipass shell k8s-master

# Check nodes
kubectl get nodes

# Expected output:
# NAME          STATUS   ROLES           AGE   VERSION
# k8s-master    Ready    control-plane   5m    v1.29.x
# k8s-worker1   Ready    <none>          3m    v1.29.x
# k8s-worker2   Ready    <none>          3m    v1.29.x

# Check system pods
kubectl get pods -n kube-system
```

---

## 🔧 Troubleshooting

See [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md) for common issues.

---

## 📄 License

MIT License — see [LICENSE](LICENSE) for details.

---

## 🤝 Contributing

Pull requests are welcome! Please open an issue first to discuss what you would like to change.