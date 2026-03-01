# 🏗️ Architecture Documentation

## Overview

This project provisions a **3-node Kubernetes cluster** (1 Master + 2 Workers) using **Ansible** from a dedicated **Control Node**, all running inside **Multipass VMs** on Ubuntu 22.04 LTS.

---

## Node Roles

| Node | Role | CPU | RAM | Disk |
|------|------|-----|-----|------|
| `ansible-node` | Ansible Control Node | 2 | 2 GB | 20 GB |
| `k8s-master` | Kubernetes Control Plane | 2 | 2 GB | 30 GB |
| `k8s-worker1` | Kubernetes Data Plane | 2 | 2 GB | 30 GB |
| `k8s-worker2` | Kubernetes Data Plane | 2 | 2 GB | 30 GB |

---

## Network Architecture

```
Host Machine
└── Multipass Bridge Network (192.168.64.0/24)
    ├── ansible-node   192.168.64.10  (Ansible Control)
    ├── k8s-master     192.168.64.11  (K8s Control Plane)
    ├── k8s-worker1    192.168.64.12  (K8s Worker)
    └── k8s-worker2    192.168.64.13  (K8s Worker)

Kubernetes Pod Network (Flannel)
└── 10.244.0.0/16
    ├── k8s-master     10.244.0.0/24
    ├── k8s-worker1    10.244.1.0/24
    └── k8s-worker2    10.244.2.0/24
```

---

## Kubernetes Control Plane Components (Master)

- **kube-apiserver** — REST API endpoint for all cluster operations
- **etcd** — Distributed key-value store for cluster state
- **kube-scheduler** — Assigns pods to nodes based on resources
- **kube-controller-manager** — Maintains desired cluster state
- **cloud-controller-manager** — Not used (bare metal setup)

## Kubernetes Worker Components (Worker1, Worker2)

- **kubelet** — Manages pod lifecycle on each node
- **kube-proxy** — Handles service networking and iptables rules
- **containerd** — Container runtime (CRI)
- **flannel** — CNI plugin for pod-to-pod networking

---

## Ansible Playbook Flow

```
site.yml
├── 00_ping_test.yml         → Verify SSH to all nodes
├── 01_common_setup.yml      → apt update, swap off, sysctl, modules
├── 02_install_containerd.yml→ Docker repo, containerd install & config
├── 03_install_kubernetes.yml→ kubeadm, kubelet, kubectl (v1.29)
├── 04_init_master.yml       → kubeadm init, kubeconfig, Flannel CNI
├── 05_join_workers.yml      → kubeadm join on worker1 & worker2
└── 06_verify_cluster.yml    → Nodes ready, pods running, test pod
```

---

## Security Notes

- SSH key-based auth only (no passwords)
- `host_key_checking = False` for lab use only (enable in production)
- kubeconfig stored only on master and ansible-node
- All nodes use Ubuntu 22.04 LTS with latest security patches
