#!/usr/bin/env bash
set -euo pipefail

kubectl delete namespace shared-alb-ingress-smoke-a --ignore-not-found=true
kubectl delete namespace shared-alb-ingress-smoke-b --ignore-not-found=true
