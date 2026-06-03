locals {
  tags = merge(
    {
      Project   = var.project
      ManagedBy = "terraform"
      Purpose   = "terraform-state"
    },
    var.environment == null ? {} : {
      Environment = var.environment
    },
    var.project_id == null ? {} : {
      ProjectId = var.project_id
    },
    var.tags
  )
}
