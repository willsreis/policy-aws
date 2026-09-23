resource "aws_eks_access_entry" "wcurso2" {
  cluster_name  = "eks-lab-dev"
  principal_arn = "arn:aws:iam::248385580901:user/wcurso2"
  type          = "STANDARD"

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_eks_access_policy_association" "wcurso2_cluster_admin" {
  cluster_name  = "eks-lab-dev"
  principal_arn = aws_eks_access_entry.wcurso2.principal_arn
  policy_arn    = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"

  access_scope {
    type = "cluster"
  }
}
