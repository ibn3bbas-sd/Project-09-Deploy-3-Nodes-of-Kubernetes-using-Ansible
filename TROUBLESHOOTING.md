# 🔧 Troubleshooting Guide

## Common Issues

### 1. SSH Connection Refused

**Symptom:** `UNREACHABLE! => {"msg": "Failed to connect to the host via ssh"}`

**Fix:**
```bash
# Re-run SSH setup
bash scripts/setup_ssh.sh

# Manual test
multipass exec ansible-node -- ssh -o StrictHostKeyChecking=no ubuntu@<node-ip> echo ok
```

---

### 2. Node Stuck in `NotReady`

**Symptom:** `kubectl get nodes` shows `NotReady`

**Fix:**
```bash
# Check kubelet logs on the node
sudo journalctl -u kubelet -n 50

# Restart kubelet
sudo systemctl restart kubelet

# Check CNI is running
kubectl get pods -n kube-system | grep flannel
```

---

### 3. kubeadm init Fails — Port Already in Use

**Symptom:** `[ERROR Port-6443]: Port 6443 is in use`

**Fix:**
```bash
# Reset kubeadm and retry
sudo kubeadm reset -f
sudo rm -rf /etc/kubernetes /var/lib/etcd ~/.kube
# Then re-run playbook 04
```

---

### 4. Worker Join Token Expired

**Symptom:** Worker join fails with token error

**Fix:**
```bash
# On master — generate a new join command
kubeadm token create --print-join-command

# Copy and run on the worker
```

---

### 5. Flannel Pods CrashLoopBackOff

**Symptom:** `kubectl get pods -n kube-system` shows flannel crashing

**Fix:**
```bash
# Delete and re-apply flannel
kubectl delete -f https://raw.githubusercontent.com/flannel-io/flannel/master/Documentation/kube-flannel.yml
kubectl apply  -f https://raw.githubusercontent.com/flannel-io/flannel/master/Documentation/kube-flannel.yml
```

---

### 6. Multipass VM Not Reachable

**Symptom:** `multipass shell ansible-node` hangs or fails

**Fix:**
```bash
multipass stop ansible-node
multipass start ansible-node
multipass shell ansible-node
```

---

### 7. containerd Not Starting

**Symptom:** `systemctl status containerd` shows failed

**Fix:**
```bash
# Remove and re-install
sudo apt-get remove --purge containerd.io
sudo apt-get install containerd.io

# Regenerate config
sudo rm /etc/containerd/config.toml
sudo containerd config default | sudo tee /etc/containerd/config.toml
sudo sed -i 's/SystemdCgroup = false/SystemdCgroup = true/' /etc/containerd/config.toml
sudo systemctl restart containerd
```
