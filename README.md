# policy-aws

Repositório central de permissões AWS gerenciadas com Terraform. Conta `248385580901`, região `us-east-1`.

## Recursos e state

| Root | Recurso | Chave no bucket `terraform-state-248385580901-us-east-1` |
| --- | --- | --- |
| `identity/` | Papéis OIDC `policy-aws-plan` e `policy-aws-apply` | `eks-lab/dev/policies/identity/terraform.tfstate` |
| `iam/` | Policy inline existente da role `terraform-github-deploy` | `eks-lab/dev/policies/iam/terraform.tfstate` |
| `eks/` | Access entry de `wcurso2` e associação da `AmazonEKSClusterAdminPolicy` | `eks-lab/dev/policies/eks/terraform.tfstate` |

O bucket já existia e tem versionamento. O backend usa `.tflock` no S3. `iam/` importa a policy inline criada anteriormente à mão; o primeiro apply troca o bucket antigo pelo central, limita `ListBucket` ao prefixo `eks-lab/dev/*` e limita `DeleteObject` aos lockfiles. As permissões amplas de EC2, EKS, IAM, Logs e ECR e o acesso ao bucket da aplicação foram preservados da policy original para não interromper o deploy existente; precisam de uma revisão separada para um escopo menor.

Os states do repositório `terraform` foram copiados do bucket antigo para o central nas mesmas chaves `eks-lab/dev/infra/terraform.tfstate` e `eks-lab/dev/addons/terraform.tfstate`. Tamanho e ETag coincidiram com os objetos de origem. Os objetos antigos foram mantidos para recuperação. Os workflows de deploy e destroy do repositório consumidor agora usam o bucket central.

## Pipeline

O pull request e o push em `main` validam os três roots. A execução manual na branch `main` permite escolher `iam` ou `eks` para planejar e aplicar. A role de plano tem leitura do state e recursos alvo; a de aplicação tem escrita no state e apenas as operações de alteração desses recursos. Antes do apply, a pipeline confere que `main` ainda aponta para o mesmo commit, refaz o plano e compara sua impressão digital com a do plano anterior.

Configure no GitHub o environment **`aws-policy-apply`** com branch de deploy restrita a `main` e revisores obrigatórios **antes do primeiro push**. Proteja `main` com revisão de PR e o check `validate`. O provider OIDC do GitHub já existia; `identity/` criou os dois papéis de pipeline uma vez usando Terraform local para resolver a dependência inicial de identidade. O `sub` da trust policy usa os IDs imutáveis atuais de owner/repositório; atualize se o repo for recriado ou transferido.

O cluster `eks-lab-dev` ainda não existe em `us-east-1`, portanto a aplicação de `eks/` deve ser disparada manualmente **após** o deploy do cluster. Sua configuração cria a access entry e associa `AmazonEKSClusterAdminPolicy` com escopo `cluster`. Se uma access entry ou associação já existir fora deste state quando o cluster for criado, importe conforme [`eks/imports.tf.example`](eks/imports.tf.example) antes do apply. Não importe recurso gerenciado por outro state. A configuração do cluster deve usar autenticação `API` ou `API_AND_CONFIG_MAP`.

## Uso local de leitura

```bash
terraform -chdir=iam init -backend-config=../backend.hcl
terraform -chdir=iam plan -lock=false
terraform -chdir=eks init -backend-config=../backend.hcl
terraform -chdir=eks plan -lock=false
```

Alterações de policies IAM deste projeto passam por PR e apply da pipeline. O state nunca deve ser commitado. Para novas policies, adicione recursos em um root apropriado e limite as permissões do papel de aplicação aos recursos necessários.
