.PHONY: init plan apply destroy fmt validate scan test preflight

TF = terraform -chdir=terraform

init:      ## download providers
	$(TF) init
plan:      ## show what will change
	$(TF) plan
apply:     ## build the environment
	$(TF) apply
destroy:   ## remove everything (stops all charges)
	$(TF) destroy
fmt:       ## format the code
	$(TF) fmt -recursive
validate:  ## check the code is valid
	$(TF) init -backend=false -input=false && $(TF) validate
scan:      ## fail if anything looks like a credential
	./scripts/check-no-secrets.sh
test:      ## run the connectivity checks (needs DB_HOST and PGPASSWORD)
	./scripts/validate.sh
preflight: fmt validate scan  ## run before every push
