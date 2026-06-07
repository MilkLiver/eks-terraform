param(
  [string]$ManifestPath = "$PSScriptRoot\..\manifests\parameter-store-pod-identity-smoke.yaml"
)

kubectl apply -f $ManifestPath
kubectl wait --for=jsonpath='{.status.phase}'=Succeeded pod/parameter-store-reader-smoke -n parameter-store-smoke-test --timeout=180s
kubectl logs parameter-store-reader-smoke -n parameter-store-smoke-test
