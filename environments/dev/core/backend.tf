# This root module uses Terraform local state by default.
#
# To switch to S3 remote state:
# 1. Create the state bucket/KMS key with environments/state-backend or another approved process.
# 2. Copy backend.s3.tf.example to backend.tf.
# 3. Copy backend.hcl.example to backend.hcl and fill account-specific values.
# 4. Run terraform init -backend-config=backend.hcl.
