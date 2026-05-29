param(
  [string]$ManifestPath = "$PSScriptRoot\..\manifests\nginx-ingress.yaml"
)

kubectl apply -f $ManifestPath
kubectl rollout status deployment/nginx -n nginx-smoke-test --timeout=180s
kubectl get pods,service,ingress -n nginx-smoke-test -o wide
