locals {
  tags = merge(
    {
      Project   = var.project
      ManagedBy = "terraform"
      Purpose   = "terraform-state"
    },
    var.tags
  )
}
