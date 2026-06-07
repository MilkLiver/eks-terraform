#!/usr/bin/env bash
set -euo pipefail

kubectl delete pod aws-service-role-smoke-caller -n pod-identity-smoke-test --ignore-not-found=true
