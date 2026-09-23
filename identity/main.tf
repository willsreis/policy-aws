locals {
  account_id   = "248385580901"
  cluster_name = "eks-lab-dev"
  bucket_arn   = "arn:aws:s3:::terraform-state-248385580901-us-east-1"
  state_arn    = "${local.bucket_arn}/eks-lab/dev/policies/*"
  cluster_arn  = "arn:aws:eks:us-east-1:${local.account_id}:cluster/${local.cluster_name}"
  entry_arn    = "arn:aws:eks:us-east-1:${local.account_id}:access-entry/${local.cluster_name}/*"
  target_role  = "arn:aws:iam::${local.account_id}:role/terraform-github-deploy"
  oidc_arn     = "arn:aws:iam::${local.account_id}:oidc-provider/token.actions.githubusercontent.com"
  repo_subject = "repo:willsreis@104872744/policy-aws@1384207699"
}

data "aws_iam_policy_document" "assume_plan" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRoleWithWebIdentity"]
    principals {
      type        = "Federated"
      identifiers = [local.oidc_arn]
    }
    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }
    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:sub"
      values   = ["${local.repo_subject}:ref:refs/heads/main"]
    }
  }
}

data "aws_iam_policy_document" "assume_apply" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRoleWithWebIdentity"]
    principals {
      type        = "Federated"
      identifiers = [local.oidc_arn]
    }
    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }
    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:sub"
      values   = ["${local.repo_subject}:environment:aws-policy-apply"]
    }
  }
}

resource "aws_iam_role" "plan" {
  name               = "policy-aws-plan"
  assume_role_policy = data.aws_iam_policy_document.assume_plan.json
}

resource "aws_iam_role" "apply" {
  name               = "policy-aws-apply"
  assume_role_policy = data.aws_iam_policy_document.assume_apply.json
}

data "aws_iam_policy_document" "state_read" {
  statement {
    sid       = "StateBucketLocation"
    actions   = ["s3:GetBucketLocation"]
    resources = [local.bucket_arn]
  }
  statement {
    sid       = "StateBucketList"
    actions   = ["s3:ListBucket"]
    resources = [local.bucket_arn]
    condition {
      test     = "StringLike"
      variable = "s3:prefix"
      values   = ["eks-lab/dev/policies/*"]
    }
  }
  statement {
    sid       = "StateRead"
    actions   = ["s3:GetObject"]
    resources = [local.state_arn]
  }
  statement {
    sid       = "ReadManagedPolicy"
    actions   = ["iam:GetRolePolicy", "iam:GetRole", "iam:ListRolePolicies"]
    resources = [local.target_role]
  }
  statement {
    sid = "ReadEksAccess"
    actions = [
      "eks:DescribeCluster",
      "eks:DescribeAccessEntry",
      "eks:ListAssociatedAccessPolicies"
    ]
    resources = [local.cluster_arn, local.entry_arn]
  }
}

resource "aws_iam_role_policy" "plan" {
  name   = "policy-aws-plan"
  role   = aws_iam_role.plan.name
  policy = data.aws_iam_policy_document.state_read.json
}

data "aws_iam_policy_document" "apply" {
  source_policy_documents = [data.aws_iam_policy_document.state_read.json]

  statement {
    sid       = "StateWrite"
    actions   = ["s3:PutObject"]
    resources = [local.state_arn]
  }
  statement {
    sid       = "LockDeletion"
    actions   = ["s3:DeleteObject"]
    resources = ["${local.state_arn}.tflock"]
  }
  statement {
    sid       = "ManageTargetInlinePolicy"
    actions   = ["iam:PutRolePolicy", "iam:DeleteRolePolicy"]
    resources = [local.target_role]
  }
  statement {
    sid       = "CreateEksAccessEntry"
    actions   = ["eks:CreateAccessEntry"]
    resources = [local.cluster_arn]
  }
  statement {
    sid = "ManageEksAccessEntry"
    actions = [
      "eks:DeleteAccessEntry",
      "eks:AssociateAccessPolicy",
      "eks:DisassociateAccessPolicy"
    ]
    resources = [local.entry_arn]
  }
}

resource "aws_iam_role_policy" "apply" {
  name   = "policy-aws-apply"
  role   = aws_iam_role.apply.name
  policy = data.aws_iam_policy_document.apply.json
}
