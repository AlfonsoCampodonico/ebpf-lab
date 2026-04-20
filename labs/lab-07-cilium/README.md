# Lab 07 — Cilium: eBPF CNI at Work

**Concepts:** CNI, kube-proxy replacement, identity-based NetworkPolicy,
Cilium's map layout.
**Estimated time:** 4 hours.
**Prereq:** [docs/08-ebpf-in-kubernetes.md](../../docs/08-ebpf-in-kubernetes.md).

## Goals

1. Recreate the cluster with Cilium as the CNI *and* as the kube-proxy
   replacement.
2. Deploy a three-service microservice (frontend → API → db).
3. Write a `CiliumNetworkPolicy` that allows only `frontend → API` and
   `API → db`.
4. Inspect the eBPF maps Cilium compiles your policy into.

## Step 1 — Recreate the cluster

```bash
make cluster-down
kind create cluster --config ../../cluster/kind-config-cilium.yaml
kubectl create namespace ebpf-lab
```

## Step 2 — Install Cilium

```bash
helm repo add cilium https://helm.cilium.io/
helm repo update
helm install cilium cilium/cilium \
  --version 1.15.9 \
  --namespace kube-system \
  --values manifests/cilium-values.yaml

# Wait for agents
kubectl -n kube-system rollout status daemonset/cilium --timeout=5m
kubectl -n kube-system rollout status deployment/cilium-operator --timeout=5m
```

Install the CLI (optional but recommended):

```bash
brew install cilium-cli       # macOS
cilium status
cilium connectivity test --test pod-to-pod
```

## Step 3 — Deploy the demo app

```bash
kubectl apply -f manifests/app.yaml
kubectl -n ebpf-lab wait --for=condition=Ready pod -l app --all --timeout=120s
```

Test baseline connectivity (with **no policy**, everything talks to
everything):

```bash
kubectl -n ebpf-lab exec frontend -- curl -s api:8080/hello
kubectl -n ebpf-lab exec frontend -- curl -s db:5432    # this SHOULD succeed, ugh
```

## Step 4 — Write the policy

Edit `challenge/policy.yaml`:

1. Default-deny everything in namespace `ebpf-lab` (`CiliumNetworkPolicy`
   with empty ingress/egress and a label selector of `{}`).
2. Allow `frontend → api` on port 8080.
3. Allow `api → db` on port 5432.
4. Allow DNS egress to kube-dns for everyone.

Apply:

```bash
kubectl apply -f challenge/policy.yaml
```

Verify manually:

```bash
# Should succeed
kubectl -n ebpf-lab exec frontend -- curl -sS --max-time 3 api:8080/hello
# Should fail (timeout)
kubectl -n ebpf-lab exec frontend -- curl -sS --max-time 3 db:5432
```

## Step 5 — Look inside Cilium

```bash
# Per-node agent pod
CILIUM_POD=$(kubectl -n kube-system get pod -l k8s-app=cilium -o name | head -1)

# The BPF maps Cilium loaded
kubectl -n kube-system exec $CILIUM_POD -- cilium bpf policy get
kubectl -n kube-system exec $CILIUM_POD -- cilium bpf endpoint list
kubectl -n kube-system exec $CILIUM_POD -- cilium bpf ct list global
kubectl -n kube-system exec $CILIUM_POD -- cilium bpf lb list
```

Write in [`REFLECTION.md`](./REFLECTION.md): *how does Cilium compile
your YAML into the maps you just saw?* You should talk about **security
identities** (numeric IDs per label set) and the `cilium_policy_*` BPF
map layout.

## Verify

```bash
make verify LAB=07
```

## Next

[`../lab-08-tetragon/README.md`](../lab-08-tetragon/README.md)
