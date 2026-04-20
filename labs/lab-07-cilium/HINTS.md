# Hints — Lab 07

## Hint 1 — Default deny pattern

```yaml
spec:
  endpointSelector: {}
  ingress: []
  egress: []
```

An empty `ingress` / `egress` **list** (not omitted!) is "no rules
allow" → deny all.

## Hint 2 — DNS

kube-dns runs in `kube-system` with label `k8s-app=kube-dns`. To target
pods in another namespace, use:

```yaml
toEndpoints:
  - matchLabels:
      k8s:io.kubernetes.pod.namespace: kube-system
      k8s-app: kube-dns
```

The `k8s:` prefix is Cilium's source-of-truth label prefix.

## Hint 3 — Egress, too

Unlike upstream NetworkPolicy, CiliumNetworkPolicy defaults to "default
deny if any policy selects the pod, in the matching direction". If your
`frontend` has *no* egress policy but another policy selects it for
ingress, egress is deny-all. Add both directions.

[SOLUTION.md](./SOLUTION.md).
