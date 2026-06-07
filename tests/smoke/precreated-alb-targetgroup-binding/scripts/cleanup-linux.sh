#!/usr/bin/env bash
set -euo pipefail

kubectl delete namespace precreated-alb-smoke-a --ignore-not-found=true
kubectl delete namespace precreated-alb-smoke-b --ignore-not-found=true
