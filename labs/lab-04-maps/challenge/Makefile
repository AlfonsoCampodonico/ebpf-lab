# Builds execlog in a throw-away container, so macOS students don't need
# Clang/libbpf locally.

BUILDER := ghcr.io/cilium/ebpf-builder:latest
HERE    := $(abspath .)

.PHONY: build gen run logs clean

gen: ## Run go generate (bpf2go) in the builder container
	docker run --rm -v $(HERE):/src -w /src $(BUILDER) bash -lc "\
	  go mod tidy && \
	  go generate ./... \
	"

build: gen ## Build the execlog binary
	docker run --rm -v $(HERE):/src -w /src $(BUILDER) bash -lc "\
	  CGO_ENABLED=0 go build -o execlog . \
	"

run:   ## Deploy as a DaemonSet
	kubectl apply -f ../manifests/daemonset.yaml

logs:  ## Tail logs from the DaemonSet
	kubectl -n ebpf-lab logs -l app=execlog --tail=200 -f

clean:
	rm -f execlog bpf/execlog_bpfe*.go bpf/execlog_bpfe*.o
