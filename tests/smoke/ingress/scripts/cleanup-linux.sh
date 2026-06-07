#!/usr/bin/env bash
set -euo pipefail

kubectl delete namespace ingress-smoke-test --ignore-not-found=true
