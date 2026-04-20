# Reflection — Lab 07

1. **Inspect `cilium bpf policy get --all` on the node where `api` runs.
   Describe the entries you see and map them to lines in your
   `policy.yaml`.**

   > _Your answer._

2. **Run `cilium bpf ipcache list`. How does Cilium translate a pod IP
   into the identity it uses for policy lookups? Why is this
   indirection essential when pod IPs churn?**

   > _Your answer._

3. **What would happen to your policy if you renamed the label
   `app=api` to `service=api` on the api pod only? Explain in terms of
   identities.**

   > _Your answer._
