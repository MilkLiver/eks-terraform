#!/usr/bin/env bash
set -euo pipefail

kubectl delete pod parameter-store-reader-smoke -n parameter-store-smoke-test --ignore-not-found=true
