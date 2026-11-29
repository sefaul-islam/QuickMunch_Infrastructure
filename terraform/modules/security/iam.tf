data "aws_caller_identity" "current" {}

data "aws_iam_policy_document" "ec2_assume_role" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "k3s_ec2" {
  name               = "${var.project_name}-${var.environment}-k3s-ec2-role"
  assume_role_policy = data.aws_iam_policy_document.ec2_assume_role.json
}

# Enables AWS SSM Session Manager (shell access without opening SSH port 22)
resource "aws_iam_role_policy_attachment" "k3s_ssm_core" {
  role       = aws_iam_role.k3s_ec2.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# Scoped permissions for ESO (SSM Parameter Store) + restaurant-service (Media S3)
data "aws_iam_policy_document" "k3s_ec2_permissions" {
  statement {
    sid = "ReadQuickMunchSSMParameters"
    actions = [
      "ssm:GetParameter",
      "ssm:GetParameters",
      "ssm:GetParametersByPath",
    ]
    resources = [
      "arn:aws:ssm:${var.aws_region}:${data.aws_caller_identity.current.account_id}:parameter/${var.project_name}/${var.environment}/*",
    ]
  }

  statement {
    sid = "MediaS3PresignedUploads"
    actions = [
      "s3:PutObject",
      "s3:GetObject",
      "s3:DeleteObject",
    ]
    resources = [
      "${var.media_bucket_arn}/restaurants/*",
      "${var.media_bucket_arn}/restaurant-applications/*",
    ]
  }
}

resource "aws_iam_role_policy" "k3s_ec2_permissions" {
  name   = "${var.project_name}-${var.environment}-k3s-ec2-policy"
  role   = aws_iam_role.k3s_ec2.id
  policy = data.aws_iam_policy_document.k3s_ec2_permissions.json
}

resource "aws_iam_instance_profile" "k3s_ec2" {
  name = "${var.project_name}-${var.environment}-k3s-ec2-profile"
  role = aws_iam_role.k3s_ec2.name
}