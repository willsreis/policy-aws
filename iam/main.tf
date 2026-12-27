data "aws_iam_policy_document" "terraform_github_deploy" {
  statement {
    sid       = "TerraformInfrastructure"
    effect    = "Allow"
    actions   = ["ec2:*", "eks:*", "iam:*", "logs:*", "ecr:*"]
    resources = ["*"]
  }

  statement {
    sid    = "TerraformPlatformWebACL"
    effect = "Allow"
    actions = [
      "wafv2:CreateWebACL",
      "wafv2:GetWebACL",
      "wafv2:UpdateWebACL",
      "wafv2:DeleteWebACL",
      "wafv2:ListTagsForResource",
      "wafv2:TagResource",
      "wafv2:UntagResource",
    ]
    resources = ["arn:aws:wafv2:us-east-1:248385580901:regional/webacl/eks-lab-dev-platform-waf/*"]
  }

  # WAF also authorizes the managed rule sets referenced by the Web ACL.
  statement {
    sid       = "TerraformPlatformWebACLManagedRules"
    effect    = "Allow"
    actions   = ["wafv2:CreateWebACL", "wafv2:UpdateWebACL"]
    resources = ["arn:aws:wafv2:us-east-1:248385580901:regional/managedruleset/*/*"]
  }

  statement {
    sid       = "TerraformStateBucketLocation"
    effect    = "Allow"
    actions   = ["s3:GetBucketLocation"]
    resources = ["arn:aws:s3:::terraform-state-248385580901-us-east-1"]
  }

  statement {
    sid       = "TerraformStateBucketList"
    effect    = "Allow"
    actions   = ["s3:ListBucket"]
    resources = ["arn:aws:s3:::terraform-state-248385580901-us-east-1"]

    condition {
      test     = "StringLike"
      variable = "s3:prefix"
      values   = ["eks-lab/dev/*"]
    }
  }

  statement {
    sid       = "TerraformStateObjects"
    effect    = "Allow"
    actions   = ["s3:GetObject", "s3:PutObject"]
    resources = ["arn:aws:s3:::terraform-state-248385580901-us-east-1/eks-lab/dev/*"]
  }

  statement {
    sid       = "TerraformStateLockDeletion"
    effect    = "Allow"
    actions   = ["s3:DeleteObject"]
    resources = ["arn:aws:s3:::terraform-state-248385580901-us-east-1/eks-lab/dev/*.tflock"]
  }

  statement {
    sid       = "ApplicationBucket"
    effect    = "Allow"
    actions   = ["s3:*"]
    resources = ["arn:aws:s3:::eks-lab-dev-app-248385580901-us-east-1"]
  }
}

resource "aws_iam_role_policy" "terraform_github_deploy" {
  name   = "terraform-github-deploy-policy"
  role   = "terraform-github-deploy"
  policy = data.aws_iam_policy_document.terraform_github_deploy.json
}

import {
  to = aws_iam_role_policy.terraform_github_deploy
  id = "terraform-github-deploy:terraform-github-deploy-policy"
}
