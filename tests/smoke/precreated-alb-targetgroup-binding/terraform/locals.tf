locals {
  name = "${var.project}-${var.environment}-precreated-alb"
  tags = merge(
    {
      Project     = var.project
      Environment = var.environment
      ManagedBy   = "terraform"
      Purpose     = "smoke-test"
    },
    var.project_id == null ? {} : {
      ProjectId = var.project_id
    },
    var.tags
  )
}
