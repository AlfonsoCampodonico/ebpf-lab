SHELL := /usr/bin/env bash
ROOT  := $(abspath .)

# Run every shell recipe with strict mode.
.SHELLFLAGS := -euo pipefail -c

LAB ?= 01

.PHONY: help check cluster-up cluster-down verify clean lab-list

help: ## Show this help
	@awk 'BEGIN {FS = ":.*##"; printf "Targets:\n"} /^[a-zA-Z_-]+:.*##/ { printf "  \033[36m%-18s\033[0m %s\n", $$1, $$2 }' $(MAKEFILE_LIST)

check: ## Verify host prerequisites (docker, kind, kubectl, bpftool, ...)
	@bash $(ROOT)/cluster/probe.sh
	@command -v docker  >/dev/null || { echo "missing: docker";  exit 1; }
	@command -v kind    >/dev/null || { echo "missing: kind";    exit 1; }
	@command -v kubectl >/dev/null || { echo "missing: kubectl"; exit 1; }
	@echo "OK"

cluster-up: ## Bring up the Kind cluster for labs 01-06
	@bash $(ROOT)/cluster/setup.sh

cluster-down: ## Tear down the Kind cluster
	@bash $(ROOT)/cluster/teardown.sh

cluster-recreate: cluster-down cluster-up ## Recreate a fresh cluster

verify: ## Run `verify.sh` for a single lab: make verify LAB=03
	@bash $(ROOT)/tools/verify.sh $(LAB)

verify-all: ## Run every lab verifier in order (stops on first failure)
	@for d in $(ROOT)/labs/lab-*; do \
	  echo "::: $$(basename $$d)"; \
	  bash $$d/verify.sh || exit $$?; \
	done

lab-list: ## List labs
	@ls -1 $(ROOT)/labs | grep '^lab-'

clean: ## Remove per-lab build artifacts
	@find $(ROOT)/labs -type d -name build -exec rm -rf {} + 2>/dev/null || true
