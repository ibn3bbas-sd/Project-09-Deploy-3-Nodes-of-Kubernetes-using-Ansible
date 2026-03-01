#!/usr/bin/env bash
# =============================================================
# setup_ssh.sh
# Generates SSH key on ansible-node and distributes to k8s nodes
# Also installs Ansible on ansible-node
# =============================================================

set -euo pipefail

GREEN='\033[0;32m'; BLUE='\033[0;34m'; NC='\033[0m'
log() { echo -e "${GREEN}[+]${NC} $*"; }

log "Generating SSH key on ansible-node..."
multipass exec ansible-node -- bash -c '
  if [ ! -f ~/.ssh/id_rsa ]; then
    mkdir -p ~/.ssh && chmod 700 ~/.ssh
    ssh-keygen -t rsa -b 4096 -C "ansible@ansible-node" -f ~/.ssh/id_rsa -N ""
    echo "SSH key generated ✅"
  else
    echo "SSH key already exists ✅"
  fi
'

log "Retrieving public key..."
PUB_KEY=$(multipass exec ansible-node -- cat /home/ubuntu/.ssh/id_rsa.pub)
echo -e "${BLUE}Public Key:${NC} ${PUB_KEY:0:60}..."

for NODE in "k8s-master" "k8s-worker1" "k8s-worker2"; do
  log "Copying SSH key to $NODE..."
  multipass exec "$NODE" -- bash -c "
    mkdir -p ~/.ssh && chmod 700 ~/.ssh
    echo '$PUB_KEY' >> ~/.ssh/authorized_keys
    chmod 600 ~/.ssh/authorized_keys
    echo 'Key added to $NODE ✅'
  "
done

log "Installing Ansible on ansible-node..."
multipass exec ansible-node -- bash -c '
  sudo apt-get update -qq
  sudo apt-get install -y -qq software-properties-common
  sudo add-apt-repository --yes --update ppa:ansible/ansible
  sudo apt-get install -y -qq ansible python3-pip git
  ansible --version | head -1
'

log "Cloning project repository on ansible-node..."
multipass exec ansible-node -- bash -c '
  if [ ! -d ~/deploy-k8s-ansible ]; then
    git clone https://github.com/YOUR_USERNAME/deploy-k8s-ansible.git ~/deploy-k8s-ansible
    echo "Repo cloned ✅"
  else
    echo "Repo already exists ✅"
  fi
'

log "Updating inventory file with real IPs..."
MASTER_IP=$(multipass info k8s-master  | grep IPv4 | awk '{print $2}')
WORKER1_IP=$(multipass info k8s-worker1 | grep IPv4 | awk '{print $2}')
WORKER2_IP=$(multipass info k8s-worker2 | grep IPv4 | awk '{print $2}')

multipass exec ansible-node -- bash -c "
  sed -i 's/192.168.64.11/${MASTER_IP}/g'  ~/deploy-k8s-ansible/ansible/inventory/hosts.ini
  sed -i 's/192.168.64.12/${WORKER1_IP}/g' ~/deploy-k8s-ansible/ansible/inventory/hosts.ini
  sed -i 's/192.168.64.13/${WORKER2_IP}/g' ~/deploy-k8s-ansible/ansible/inventory/hosts.ini
  echo 'Inventory updated ✅'
"

echo ""
echo -e "${GREEN}✅ SSH Setup Complete!${NC}"
echo "Next: multipass shell ansible-node"
echo "      cd ~/deploy-k8s-ansible/ansible"
echo "      ansible-playbook playbooks/site.yml"
