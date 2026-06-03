locals {
  name = "${var.project}-${var.environment}"

  tags = merge(
    {
      Project     = var.project
      Environment = var.environment
      ManagedBy   = "terraform"
    },
    var.project_id == null ? {} : {
      ProjectId = var.project_id
    },
    var.tags
  )
}
