#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage:
  scripts/aws/start-eks-ssm-tunnel.sh --bastion-instance-id i-... --eks-endpoint-host host [options]

Options:
  --bastion-instance-id VALUE
  --eks-endpoint-host VALUE
  --local-port VALUE      Default: 9443
  --remote-port VALUE     Default: 443
  --region VALUE          Default: ap-northeast-1
  --profile VALUE         Optional AWS CLI profile
  --log-directory VALUE   Default: .tmp
EOF
}

bastion_instance_id=""
eks_endpoint_host=""
local_port="9443"
remote_port="443"
region="ap-northeast-1"
profile=""
log_directory=".tmp"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --bastion-instance-id)
      bastion_instance_id="${2:-}"
      shift 2
      ;;
    --eks-endpoint-host)
      eks_endpoint_host="${2:-}"
      shift 2
      ;;
    --local-port)
      local_port="${2:-}"
      shift 2
      ;;
    --remote-port)
      remote_port="${2:-}"
      shift 2
      ;;
    --region)
      region="${2:-}"
      shift 2
      ;;
    --profile)
      profile="${2:-}"
      shift 2
      ;;
    --log-directory)
      log_directory="${2:-}"
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown argument: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

if [[ -z "$bastion_instance_id" || -z "$eks_endpoint_host" ]]; then
  usage >&2
  exit 2
fi

mkdir -p "$log_directory"
parameter_file="$log_directory/ssm-port-forward-parameters.json"
cat > "$parameter_file" <<EOF
{"host":["$eks_endpoint_host"],"portNumber":["$remote_port"],"localPortNumber":["$local_port"]}
EOF

aws_args=(
  ssm start-session
  --region "$region"
  --target "$bastion_instance_id"
  --document-name AWS-StartPortForwardingSessionToRemoteHost
  --parameters "file://$parameter_file"
)

if [[ -n "$profile" ]]; then
  aws_args+=(--profile "$profile")
fi

echo "Starting SSM tunnel: 127.0.0.1:$local_port -> $eks_endpoint_host:$remote_port via $bastion_instance_id"
aws "${aws_args[@]}"
