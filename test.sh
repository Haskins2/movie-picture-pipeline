#!/usr/bin/env bash
# Checks the tools needed to run the Movie Picture Pipeline project locally.
missing=0

ver_ge() { [ "$(printf '%s\n%s\n' "$2" "$1" | sort -V | head -1)" = "$2" ]; }

row() { printf '%-3s %-10s %s\n' "$1" "$2" "$3"; }

need() {
  local tool=$1 required=$2 v
  if ! command -v "$tool" >/dev/null 2>&1; then
    if [ "$required" = yes ]; then row "❌" "$tool" "not installed"; missing=1
    else row "➖" "$tool" "not installed (optional)"; fi
    return 1
  fi
  return 0
}

echo "== Required =="
need git yes && row "✅" git "$(git --version | awk '{print $3}')"
need curl yes && row "✅" curl "$(curl --version | head -1 | awk '{print $2}')"
need jq yes && row "✅" jq "$(jq --version)"

if need aws yes; then
  v=$(aws --version 2>&1 | sed -E 's#aws-cli/([0-9.]+).*#\1#')
  if [ "${v%%.*}" -ge 2 ]; then row "✅" aws "$v"; else row "❌" aws "$v (need v2)"; missing=1; fi
fi

if need terraform yes; then
  v=$(terraform version | head -1 | sed -E 's/Terraform v//')
  if ver_ge "$v" 1.3.9; then row "✅" terraform "$v"; else row "❌" terraform "$v (need >= 1.3.9)"; missing=1; fi
fi

if need kubectl yes; then
  v=$(kubectl version --client 2>/dev/null | head -1 | sed -E 's/.*v([0-9.]+).*/\1/')
  minor=$(echo "$v" | cut -d. -f2)
  if [ "$minor" -ge 34 ] && [ "$minor" -le 36 ]; then row "✅" kubectl "$v"
  else row "⚠️ " kubectl "$v (cluster is 1.35, use 1.34-1.36)"; fi
fi

echo
echo "== Optional (only to run lint/tests/docker builds on your own machine) =="
need docker no && row "✅" docker "$(docker --version | awk '{print $3}' | tr -d ,)"
need node no && row "✅" node "$(node --version)"
need pipenv no && row "✅" pipenv "$(pipenv --version 2>/dev/null | awk '{print $3}')"

echo
echo "== AWS credentials =="
if command -v aws >/dev/null 2>&1 && id=$(aws sts get-caller-identity --query Arn --output text 2>/dev/null); then
  row "✅" "aws auth" "$id"
else
  row "➖" "aws auth" "no working credentials yet (fine until Step 3)"
fi

echo
if [ "$missing" -eq 0 ]; then echo "All required tools are installed 🚀"; else echo "Some required tools are missing ⬆️"; fi
