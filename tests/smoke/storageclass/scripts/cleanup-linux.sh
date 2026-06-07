#!/usr/bin/env bash
set -euo pipefail

kubectl delete namespace storageclass-smoke-test --ignore-not-found=true
