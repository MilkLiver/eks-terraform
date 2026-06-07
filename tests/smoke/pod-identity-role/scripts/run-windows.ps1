param(
  [string]$ManifestPath = "$PSScriptRoot\..\manifests\pod-identity-role-smoke.yaml"
)

kubectl apply -f $ManifestPath
kubectl wait --for=jsonpath='{.status.phase}'=Succeeded pod/aws-service-role-smoke-caller -n pod-identity-smoke-test --timeout=180s
kubectl logs aws-service-role-smoke-caller -n pod-identity-smoke-test
