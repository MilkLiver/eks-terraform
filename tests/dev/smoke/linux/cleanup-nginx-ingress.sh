#!/usr/bin/env bash
set -euo pipefail

kubectl delete namespace nginx-smoke-test --ignore-not-found=true
