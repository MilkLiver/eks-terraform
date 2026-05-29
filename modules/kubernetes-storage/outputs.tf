output "efs_storage_class_name" {
  value = kubernetes_storage_class_v1.efs.metadata[0].name
}

output "gp3_storage_class_name" {
  value = kubernetes_storage_class_v1.gp3.metadata[0].name
}
