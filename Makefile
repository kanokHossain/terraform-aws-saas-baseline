# Usage: make plan ENV=dev | make plan ENV=prod
ENV ?= dev
DIR := envs/$(ENV)

.PHONY: init plan apply destroy fmt validate lint

init:
	terraform -chdir=$(DIR) init

plan:
	terraform -chdir=$(DIR) plan -out=tfplan

apply:
	terraform -chdir=$(DIR) apply tfplan

destroy:
	terraform -chdir=$(DIR) destroy

fmt:
	terraform fmt -recursive

validate:
	@for d in modules/* $(DIR); do \
		echo "== $$d"; \
		terraform -chdir=$$d init -backend=false -input=false >/dev/null && terraform -chdir=$$d validate || exit 1; \
	done

lint:
	tflint --init && tflint --recursive --config "$(CURDIR)/.tflint.hcl"
	checkov -d . --config-file .checkov.yaml --compact
