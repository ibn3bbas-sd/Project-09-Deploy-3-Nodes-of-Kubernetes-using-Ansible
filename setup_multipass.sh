#!/usr/bin/env bash
# =============================================================
# setup_multipass.sh
# Creates all 4 Multipass VMs for the K8s Ansible project
# =============================================================

set -euo pipefail

# ─── Colors ───────────────────────────────────────────────────
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

log()    { echo -e "${GREEN}[+]${NC} $*"; }
warn()   { echo -e "${YELLOW}[!]${NC} $*"; }
error()  { echo -e "${RED}[✗]${NC} $*"; exit 1; }

# ─── Check multipass installed ────────────────────────────────
command -v multipass &>/dev/null || error "Multipass is not installed. Visit https://multipass.run/install"

echo ""
echo -e "${BLUE}╔═══════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║   K8s Ansible Lab — VM Setup              ║${NC}"
echo -e "${BLUE}║   4 Nodes: ansible + master + 2 workers   ║${NC}"
echo -e "${BLUE}╚═══════════════════════════════════════════╝${NC}"
echo ""

# ─── Node Definitions ─────────────────────────────────────────
declare -A NODES
NODES["ansible-node"]="--cpus 2 --memory 2G --disk 20G"
NODES["k8s-master"]="--cpus 2 --memory 2G --disk 30G"
NODES["k8s-worker1"]="--cpus 2 --memory 2G --disk 30G"
NODES["k8s-worker2"]="--cpus 2 --memory 2G --disk 30G"

# ─── Launch VMs ───────────────────────────────────────────────
for NODE_NAME in "ansible-node" "k8s-master" "k8s-worker1" "k8s-worker2"; do
  ARGS="${NODES[$NODE_NAME]}"

  if multipass info "$NODE_NAME" &>/dev/null; then
    warn "Node '$NODE_NAME' already exists — skipping"
  else
    log "Launching $NODE_NAME ($ARGS)..."
    multipass launch $ARGS --name "$NODE_NAME" 22.04
    log "$NODE_NAME launched ✅"
  fi
done

# ─── List All Nodes ───────────────────────────────────────────
echo ""
log "All nodes status:"
multipass list

# ─── Get IPs ──────────────────────────────────────────────────
echo ""
log "Node IP addresses:"
for NODE_NAME in "ansible-node" "k8s-master" "k8s-worker1" "k8s-worker2"; do
  IP=$(multipass info "$NODE_NAME" | grep IPv4 | awk '{print $2}')
  echo -e "  ${BLUE}$NODE_NAME${NC}  →  $IP"
done

echo ""
log "✅ All VMs created! Next step: run scripts/setup_ssh.sh"
