#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../../../.." && pwd)"
FIXTURE_ROOT="$SCRIPT_DIR/../terraform"
TEMPLATE_PATH="$SCRIPT_DIR/../manifests/precreated-alb-targetgroup-binding-smoke.yaml.tftpl"
RENDERED_PATH="$REPO_ROOT/.tmp/precreated-alb-targetgroup-binding-smoke.yaml"

tf_output() {
  terraform -chdir="$FIXTURE_ROOT" output -raw "$1"
}

wait_for_http_response() {
  local url="$1"

  for _ in $(seq 1 60); do
    if curl -fsS --max-time 5 "$url" | grep -q "Welcome to nginx"; then
      return 0
    fi
    sleep 10
  done

  echo "Timed out waiting for nginx response: ${url}" >&2
  return 1
}

mkdir -p "$REPO_ROOT/.tmp"

alb_dns_name="$(tf_output alb_dns_name)"
alb_security_group_id="$(tf_output alb_security_group_id)"
service_a_target_group_arn="$(tf_output service_a_target_group_arn)"
service_b_target_group_arn="$(tf_output service_b_target_group_arn)"

sed \
  -e "s#__ALB_SECURITY_GROUP_ID__#${alb_security_group_id}#g" \
  -e "s#__SERVICE_A_TARGET_GROUP_ARN__#${service_a_target_group_arn}#g" \
  -e "s#__SERVICE_B_TARGET_GROUP_ARN__#${service_b_target_group_arn}#g" \
  "$TEMPLATE_PATH" > "$RENDERED_PATH"

kubectl apply -f "$RENDERED_PATH"
kubectl rollout status deployment/precreated-alb-service-a -n precreated-alb-smoke-a --timeout=180s
kubectl rollout status deployment/precreated-alb-service-b -n precreated-alb-smoke-b --timeout=180s

kubectl get pods,service,targetgroupbinding -n precreated-alb-smoke-a -o wide
kubectl get pods,service,targetgroupbinding -n precreated-alb-smoke-b -o wide

wait_for_http_response "http://${alb_dns_name}/service-a"
wait_for_http_response "http://${alb_dns_name}/service-b"

echo "precreated-alb-dns=${alb_dns_name}"
echo "service-a-url=http://${alb_dns_name}/service-a"
echo "service-b-url=http://${alb_dns_name}/service-b"
echo "precreated-alb-targetgroup-binding-ok"
