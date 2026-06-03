param(
  [string]$ManifestPath = "$PSScriptRoot\..\manifests\nginx-ingress-smoke.yaml"
)

kubectl apply -f $ManifestPath
kubectl rollout status deployment/nginx-ingress-smoke -n ingress-smoke-test --timeout=180s
kubectl get pods,service,ingress -n ingress-smoke-test -o wide
