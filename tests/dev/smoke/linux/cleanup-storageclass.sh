#!/usr/bin/env bash
set -euo pipefail

kubectl delete namespace storage-smoke-test --ignore-not-found=true
