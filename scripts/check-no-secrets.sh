#!/usr/bin/env bash
# Pre-push safety check. Fails if anything that looks like a credential is in the
# working tree OR anywhere in the git history. Run it before every push.
# Usage: ./scripts/check-no-secrets.sh
set -u
cd "$(git rev-parse --show-toplevel 2>/dev/null || pwd)"

PATTERNS='tskey-(auth|api|client|scim)-[A-Za-z0-9]+|AKIA[0-9A-Z]{16}|ASIA[0-9A-Z]{16}|-----BEGIN ([A-Z]+ )?PRIVATE KEY-----|aws_secret_access_key|(ghp|gho|ghu|ghs|github_pat)_[A-Za-z0-9_]{20,}|xox[abp]-[A-Za-z0-9-]+|(password|passwd|secret|token)[[:space:]]*[:=][[:space:]]*["'"'"'][^"'"'"'$]{6,}["'"'"']'
BAD_FILES='\.tfstate|\.tfvars$|\.tfvars\.json$|\.pem$|\.key$|\.p12$|(^|/)id_(rsa|ed25519)|(^|/)\.env'
SELF='scripts/check-no-secrets.sh'
found=0

echo "== 1. Forbidden file names (tracked or untracked, not ignored) =="
if git rev-parse --git-dir >/dev/null 2>&1; then
  files=$(git ls-files --cached --others --exclude-standard)
else
  files=$(find . -type f -not -path './.git/*' -not -path './.terraform/*' | sed 's|^\./||')
fi
hits=$(echo "$files" | grep -E "$BAD_FILES" | grep -v 'terraform.tfvars.example')
if [ -n "$hits" ]; then echo "$hits"; found=1; else echo "none"; fi

echo "== 2. Credential patterns in files =="
hits=$(echo "$files" | grep -v "^$SELF$" | xargs -r grep -InE "$PATTERNS" 2>/dev/null)
if [ -n "$hits" ]; then echo "$hits"; found=1; else echo "none"; fi

echo "== 3. Credential patterns anywhere in git history =="
if git rev-parse --git-dir >/dev/null 2>&1 && git rev-parse HEAD >/dev/null 2>&1; then
  hits=$(git log --all -p --no-color -- . ":(exclude)$SELF" | grep -E "^[+-]" | grep -E "$PATTERNS")
  if [ -n "$hits" ]; then echo "$hits" | head -20; found=1; else echo "none"; fi
else
  echo "no commits yet"
fi

echo "== 4. Unfinished placeholders =="
hits=$(echo "$files" | grep -v "^$SELF$" | xargs -r grep -In "TODO-FILL" 2>/dev/null)
if [ -n "$hits" ]; then echo "$hits"; echo "(fill these in before submitting)"; else echo "none"; fi

echo
if [ "$found" -eq 0 ]; then echo "CLEAN: safe to push."; exit 0; else echo "STOP: do not push. Remove the items above (and rewrite history if they are in a commit)."; exit 1; fi
