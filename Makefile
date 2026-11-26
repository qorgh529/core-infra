SHELL := /usr/bin/env bash
.DEFAULT_GOAL := help

AWS_STATE_BUCKET ?= vetcore-aws-prod-sec-cmn-s3-tfstate
GCP_STATE_BUCKET ?= vetcore-gcp-prod-sec-cmn-gcs-tfstate

ROOT_DIRS := \
	aws/bootstrap \
	aws/registry \
	aws/vpc \
	aws/vpn \
	aws/edge \
	aws/iam \
	aws/pod-identity \
	aws/db \
	aws/cache \
	aws/traffic \
	gcp/bootstrap \
	gcp/registry \
	gcp/vpc \
	gcp/vpn \
	gcp/iam \
	gcp/db \
	gcp/traffic

.PHONY: help check fmt fmt-check check-common-vars validate-all tflint plan plan-downstream

help:
	@echo "VetCore Infra Makefile (17 roots: AWS 10 + GCP 7)"
	@echo "  make check                    - fmt-check, common_variables.tf hash check, validate-all, tflint"
	@echo "  make fmt                      - terraform fmt -recursive"
	@echo "  make fmt-check                - terraform fmt -check -recursive"
	@echo "  make check-common-vars        - verify all 17 roots share identical common_variables.tf"
	@echo "  make validate-all             - terraform init -backend=false && validate across all 17 roots"
	@echo "  make tflint                   - run tflint if installed"
	@echo "  make plan DIR=aws/vpc [OUT=]  - fetch tfvars from state bucket and run terraform plan (no apply)"
	@echo "  make plan-downstream DIR=...  - run read-only plan on downstream dependent roots"

fmt:
	terraform fmt -recursive

fmt-check:
	terraform fmt -check -recursive

check-common-vars:
	@set -euo pipefail; \
	hashes=$$(sha256sum $(addsuffix /common_variables.tf,$(ROOT_DIRS)) | awk '{print $$1}' | sort -u); \
	count=$$(echo "$$hashes" | wc -l); \
	if [ "$$count" -ne 1 ]; then \
		echo "ERROR: common_variables.tf differs across roots!"; \
		sha256sum $(addsuffix /common_variables.tf,$(ROOT_DIRS)); \
		exit 1; \
	fi; \
	echo "OK: All 17 roots share identical common_variables.tf ($$hashes)"

validate-all:
	@set -euo pipefail; \
	for dir in $(ROOT_DIRS); do \
		echo "==> Validating $$dir"; \
		terraform -chdir="$$dir" init -backend=false -input=false >/dev/null; \
		terraform -chdir="$$dir" validate; \
	done

tflint:
	@if command -v tflint >/dev/null 2>&1; then \
		for dir in $(ROOT_DIRS); do \
			echo "==> tflint $$dir"; \
			tflint --chdir="$$dir"; \
		done; \
	else \
		echo "SKIP: tflint is not installed in this environment."; \
	fi

check: fmt-check check-common-vars validate-all tflint

plan:
	@set -euo pipefail; \
	if [ -z "$(DIR)" ]; then \
		echo "Usage: make plan DIR=<cloud>/<area> [OUT=plan.tfplan]"; \
		exit 1; \
	fi; \
	cloud=$$(echo "$(DIR)" | cut -d'/' -f1); \
	area=$$(echo "$(DIR)" | cut -d'/' -f2); \
	if [ "$${SKIP_FETCH:-0}" != "1" ]; then \
		if [ "$$cloud" = "aws" ]; then \
			aws s3 cp "s3://$(AWS_STATE_BUCKET)/tfvars/common.tfvars" "$(DIR)/common.tfvars"; \
			aws s3 cp "s3://$(AWS_STATE_BUCKET)/tfvars/$$area/terraform.tfvars" "$(DIR)/terraform.tfvars"; \
		elif [ "$$cloud" = "gcp" ]; then \
			gcloud storage cp "gs://$(GCP_STATE_BUCKET)/tfvars/common.tfvars" "$(DIR)/common.tfvars"; \
			gcloud storage cp "gs://$(GCP_STATE_BUCKET)/tfvars/$$area/terraform.tfvars" "$(DIR)/terraform.tfvars"; \
		else \
			echo "ERROR: Unsupported cloud prefix '$$cloud' in DIR=$(DIR)"; \
			exit 1; \
		fi; \
	fi; \
	test -f "$(DIR)/common.tfvars" || (echo "ERROR: $(DIR)/common.tfvars missing"; exit 1); \
	test -f "$(DIR)/terraform.tfvars" || (echo "ERROR: $(DIR)/terraform.tfvars missing"; exit 1); \
	out_flag=""; \
	if [ -n "$(OUT)" ]; then out_flag="-out=$(OUT)"; fi; \
	terraform -chdir="$(DIR)" plan -lock=false -var-file=common.tfvars -var-file=terraform.tfvars $$out_flag

plan-downstream:
	@set -euo pipefail; \
	case "$(DIR)" in \
		aws/vpc) deps="aws/vpn aws/edge aws/db aws/cache aws/traffic" ;; \
		aws/edge) deps="aws/traffic" ;; \
		aws/iam) deps="aws/pod-identity" ;; \
		gcp/vpc) deps="gcp/vpn gcp/db gcp/traffic" ;; \
		gcp/traffic) deps="aws/traffic" ;; \
		*) deps="" ;; \
	esac; \
	if [ -z "$$deps" ]; then \
		echo "No downstream roots registered for $(DIR)"; \
		exit 0; \
	fi; \
	for d in $$deps; do \
		echo "==> Downstream plan: $$d"; \
		$(MAKE) plan DIR="$$d"; \
	done
