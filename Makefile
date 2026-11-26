SHELL := /usr/bin/env bash
.DEFAULT_GOAL := help

AWS_STATE_BUCKET ?= vetcore-aws-prod-sec-cmn-s3-tfstate
GCP_STATE_BUCKET ?= vetcore-gcp-prod-sec-cmn-gcs-tfstate

# 4 roots: bootstrap (per cloud) + one env root per cloud calling modules/<cloud>/*
ROOT_DIRS := bootstrap/aws bootstrap/gcp envs/aws-prod envs/gcp-prod

# Every file holding the shared common variables (roots + child modules)
COMMON_VAR_FILES := $(wildcard bootstrap/*/common_variables.tf envs/*/common_variables.tf modules/aws/*/common_variables.tf modules/gcp/*/common_variables.tf)

# PHASE=1 -> enable_cluster_resources=false (before EKS/GKE), PHASE=2 -> true (after manual cluster creation)
PHASE ?= 1
CLUSTER_FLAG = -var=enable_cluster_resources=$(if $(filter 2,$(PHASE)),true,false)

.PHONY: help check fmt fmt-check check-common-vars validate validate-all tflint clean \
	plan plan-bootstrap-aws plan-bootstrap-gcp plan-aws plan-gcp \
	plan-aws-phase1 plan-aws-phase2 plan-gcp-phase1 plan-gcp-phase2

help:
	@echo "VetCore Infra Makefile (4 roots: bootstrap/aws, bootstrap/gcp, envs/aws-prod, envs/gcp-prod)"
	@echo "  make check                  - fmt-check, check-common-vars, validate, tflint"
	@echo "  make fmt | fmt-check        - terraform fmt (-check) -recursive"
	@echo "  make check-common-vars      - verify identical common_variables.tf across roots and child modules"
	@echo "  make validate               - terraform init -backend=false && validate for the 4 roots"
	@echo "  make plan-aws [PHASE=1|2]   - read-only plan for envs/aws-prod (PHASE=2 -> enable_cluster_resources=true)"
	@echo "  make plan-gcp [PHASE=1|2]   - read-only plan for envs/gcp-prod"
	@echo "  make plan-aws-phase1|plan-aws-phase2|plan-gcp-phase1|plan-gcp-phase2"
	@echo "  make plan-bootstrap-aws|plan-bootstrap-gcp"
	@echo "  make plan DIR=<root> [OUT=] - generic read-only plan (apply is always manual, never via make)"
	@echo "  make clean                  - remove .terraform/ working dirs"

fmt:
	terraform fmt -recursive

fmt-check:
	terraform fmt -check -recursive

check-common-vars:
	@set -euo pipefail; \
	hashes=$$(sha256sum $(COMMON_VAR_FILES) | awk '{print $$1}' | sort -u); \
	if [ "$$(echo "$$hashes" | wc -l)" -ne 1 ]; then \
		echo "ERROR: common_variables.tf differs!"; sha256sum $(COMMON_VAR_FILES); exit 1; \
	fi; \
	echo "OK: $(words $(COMMON_VAR_FILES)) common_variables.tf files identical ($$hashes)"

validate:
	@set -euo pipefail; \
	for dir in $(ROOT_DIRS); do \
		echo "==> Validating $$dir"; \
		terraform -chdir="$$dir" init -backend=false -input=false >/dev/null; \
		terraform -chdir="$$dir" validate; \
	done

validate-all: validate

tflint:
	@if command -v tflint >/dev/null 2>&1; then \
		for dir in $(ROOT_DIRS); do echo "==> tflint $$dir"; tflint --chdir="$$dir" --call-module-type=local; done; \
	else \
		echo "SKIP: tflint is not installed in this environment."; \
	fi

check: fmt-check check-common-vars validate tflint

clean:
	find . -type d -name .terraform -prune -exec rm -rf {} +

# tfvars layout in state buckets: tfvars/common.tfvars + tfvars/<root-name>/terraform.tfvars
# (root-name: bootstrap-aws, bootstrap-gcp, aws-prod, gcp-prod)
plan:
	@set -euo pipefail; \
	case "$(DIR)" in \
		bootstrap/aws) cloud=aws; key=bootstrap-aws ;; \
		bootstrap/gcp) cloud=gcp; key=bootstrap-gcp ;; \
		envs/aws-prod) cloud=aws; key=aws-prod ;; \
		envs/gcp-prod) cloud=gcp; key=gcp-prod ;; \
		*) echo "Usage: make plan DIR=<bootstrap/aws|bootstrap/gcp|envs/aws-prod|envs/gcp-prod> [OUT=plan.tfplan] [EXTRA=...]"; exit 1 ;; \
	esac; \
	if [ "$${SKIP_FETCH:-0}" != "1" ]; then \
		if [ "$$cloud" = "aws" ]; then \
			aws s3 cp "s3://$(AWS_STATE_BUCKET)/tfvars/common.tfvars" "$(DIR)/common.tfvars"; \
			aws s3 cp "s3://$(AWS_STATE_BUCKET)/tfvars/$$key/terraform.tfvars" "$(DIR)/terraform.tfvars"; \
		else \
			gcloud storage cp "gs://$(GCP_STATE_BUCKET)/tfvars/common.tfvars" "$(DIR)/common.tfvars"; \
			gcloud storage cp "gs://$(GCP_STATE_BUCKET)/tfvars/$$key/terraform.tfvars" "$(DIR)/terraform.tfvars"; \
		fi; \
	fi; \
	test -f "$(DIR)/common.tfvars" || (echo "ERROR: $(DIR)/common.tfvars missing"; exit 1); \
	test -f "$(DIR)/terraform.tfvars" || (echo "ERROR: $(DIR)/terraform.tfvars missing"; exit 1); \
	out_flag=""; if [ -n "$(OUT)" ]; then out_flag="-out=$(OUT)"; fi; \
	terraform -chdir="$(DIR)" init -input=false >/dev/null; \
	terraform -chdir="$(DIR)" plan -lock=false -var-file=common.tfvars -var-file=terraform.tfvars $(EXTRA) $$out_flag

plan-bootstrap-aws:
	$(MAKE) plan DIR=bootstrap/aws

plan-bootstrap-gcp:
	$(MAKE) plan DIR=bootstrap/gcp

plan-aws:
	$(MAKE) plan DIR=envs/aws-prod EXTRA="$(CLUSTER_FLAG)"

plan-gcp:
	$(MAKE) plan DIR=envs/gcp-prod EXTRA="$(CLUSTER_FLAG)"

plan-aws-phase1:
	$(MAKE) plan-aws PHASE=1

plan-aws-phase2:
	$(MAKE) plan-aws PHASE=2

plan-gcp-phase1:
	$(MAKE) plan-gcp PHASE=1

plan-gcp-phase2:
	$(MAKE) plan-gcp PHASE=2
