param(
  [string]$ManifestPath = "$PSScriptRoot\..\manifests\storageclass.yaml"
)

kubectl apply -f $ManifestPath
kubectl wait --for=condition=Ready pod/gp3-smoke-writer -n storage-smoke-test --timeout=300s
kubectl wait --for=condition=Ready pod/efs-smoke-writer -n storage-smoke-test --timeout=300s
kubectl get pvc,pv,pods -n storage-smoke-test -o wide
kubectl logs gp3-smoke-writer -n storage-smoke-test
kubectl logs efs-smoke-writer -n storage-smoke-test
