resource "aws_iam_openid_connect_provider" "github" {
  url             = "https://token.actions.githubusercontent.com"
  client_id_list  = ["sts.amazonaws.com"]
  thumbprint_list = ["6938fd4d98bab03faadb97b34396831e3780aea1", "1c58a3a8518e8759bf075b76b750d4f2df264fcd"]
}

data "aws_iam_policy_document" "github_frontend_trust" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringLike"
      variable = "token.actions.githubusercontent.com:sub"
      values = [
        "repo:${var.github_frontend_repo}:ref:refs/heads/main",
        "repo:sefaul-islam@179878098/QuickMunch@1370142191:ref:refs/heads/main",
      ]
    }
  }
}

resource "aws_iam_role" "github_frontend_deploy" {
  name               = "${var.project_name}-${var.environment}-github-frontend-deploy"
  assume_role_policy = data.aws_iam_policy_document.github_frontend_trust.json
}

data "aws_iam_policy_document" "github_frontend_permissions" {
  statement {
    sid       = "FrontendS3List"
    actions   = ["s3:ListBucket"]
    resources = [var.frontend_bucket_arn]
  }

  statement {
    sid       = "FrontendS3Sync"
    actions   = ["s3:PutObject", "s3:GetObject", "s3:DeleteObject"]
    resources = ["${var.frontend_bucket_arn}/*"]
  }

  statement {
    sid       = "FrontendCloudFrontInvalidate"
    actions   = ["cloudfront:CreateInvalidation"]
    resources = [var.frontend_distribution_arn]
  }
}

resource "aws_iam_role_policy" "github_frontend_deploy" {
  name   = "${var.project_name}-${var.environment}-github-frontend-deploy-policy"
  role   = aws_iam_role.github_frontend_deploy.id
  policy = data.aws_iam_policy_document.github_frontend_permissions.json
}