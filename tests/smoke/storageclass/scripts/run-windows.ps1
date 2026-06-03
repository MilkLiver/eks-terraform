param(
  [string]$ManifestPath = "$PSScriptRoot\..\manifests\storageclass-pv-smoke.yaml"
)

kubectl apply -f $ManifestPath
kubectl wait --for=condition=Ready pod/gp3-storage-smoke-writer -n storageclass-smoke-test --timeout=300s
kubectl wait --for=condition=Ready pod/efs-storage-smoke-writer -n storageclass-smoke-test --timeout=300s
kubectl get pvc,pv,pods -n storageclass-smoke-test -o wide
kubectl logs gp3-storage-smoke-writer -n storageclass-smoke-test
kubectl logs efs-storage-smoke-writer -n storageclass-smoke-test
