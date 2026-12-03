# Deployment runbook

Run commands from the repository root unless stated.

## Cost

While the stack exists you pay for the EKS control plane, one `t3.small` node, two load balancers, public IPv4 addresses and a little ECR storage: roughly **US$0.20 per hour (about US$5 per day)**. This is an estimate; check current AWS pricing and your lab budget. Do the whole section in one lab session and tear down afterwards.

## 1. Preconditions

- All local checks pass (see the README).
- Enough lab session time and budget remain (allow two hours).

## 2. Provision infrastructure in AWS CloudShell

CloudShell uses the console session, so no administrator access keys are needed. This is the route used on 2026-12-03. A local terminal with equivalent permissions also works.

```bash
mkdir -p /tmp/tfbin && cd /tmp/tfbin && curl -sSfO https://releases.hashicorp.com/terraform/1.9.8/terraform_1.9.8_linux_amd64.zip && curl -sSfO https://releases.hashicorp.com/terraform/1.9.8/terraform_1.9.8_SHA256SUMS && grep linux_amd64 terraform_1.9.8_SHA256SUMS | sha256sum -c && unzip -oq terraform_1.9.8_linux_amd64.zip && cd ~
```

```bash
git clone https://github.com/adebowalep/movie-picture-pipeline.git ~/mpp
```

```bash
export TF_DATA_DIR=/tmp/tfdata PATH=/tmp/tfbin:$PATH && cd ~/mpp/setup/terraform
```

```bash
terraform init
```

```bash
terraform plan -out=tfplan
```

```bash
terraform apply tfplan
```

The state file `~/mpp/setup/terraform/terraform.tfstate` stays in CloudShell's persistent home directory. Keep it until teardown. Files under `/tmp` disappear when the session ends; repeat the first, third and fourth commands in a new session.

You do **not** need `setup/init.sh`: Terraform grants the CI user access through an EKS access entry.

## 3. Add the secrets

Create an access key for `github-action-user` (IAM console → Users → Security credentials). Each command below prompts for the value.

```bash
gh secret set AWS_ACCESS_KEY_ID --repo adebowalep/movie-picture-pipeline
```

```bash
gh secret set AWS_SECRET_ACCESS_KEY --repo adebowalep/movie-picture-pipeline
```

## 4. Deploy

A merge to `main` that changes an application deploys it. To deploy on demand:

```bash
gh workflow run "Backend Continuous Deployment"
```

```bash
gh workflow run "Frontend Continuous Deployment"
```

Deploy the backend first on a new cluster: the frontend build waits for the backend load balancer.

## 5. Capture evidence

Save genuine screenshots into `evidence/` with the browser URL bar or run title visible.

| Folder | Capture |
|---|---|
| `frontend-ci/`, `backend-ci/` | Successful run graph showing lint and test side by side, then build |
| `frontend-cd/`, `backend-cd/` | Successful run graph and summary; the build-and-push log with the ECR table |
| `aws-ecr/` | Both repositories with the commit SHA tags |
| `aws-eks/` | EKS cluster `cluster` and its node group, both active |
| `kubernetes/` | Terminal output of the commands below |
| `application/` | `http://<backend-lb>/movies` in a browser; the frontend listing the movies with its URL visible |

```bash
aws eks update-kubeconfig --name cluster --region us-east-1
```

```bash
kubectl get nodes
```

```bash
kubectl get deployments,pods,svc -n default -o wide
```

```bash
kubectl rollout status deployment/backend -n default
```

```bash
kubectl rollout status deployment/frontend -n default
```

```bash
aws ecr describe-images --repository-name backend --region us-east-1
```

```bash
aws ecr describe-images --repository-name frontend --region us-east-1
```

The Frontend CD run also uploads a `frontend-screenshot` artifact. It proves rendering but has no URL bar, so take the browser screenshot too.

Before committing screenshots, check that no access keys are visible. Commit them on `main`: changes under `evidence/` trigger no workflow.

## 6. Submission checklist

- [ ] Public repository URL
- [ ] Latest run of all four workflows is green
- [ ] Working URLs, or screenshots of the frontend list and `/movies`
- [ ] ECR, EKS and Kubernetes screenshots
- [ ] `docs/RUBRIC-COMPLIANCE.md` updated with run links
- [ ] No credentials in the repository or screenshots

## Teardown

Run in AWS CloudShell. Prepare the shell as in step 2 (reinstall Terraform and run `terraform init` if `/tmp` was cleared). Confirm the account and cluster first.

```bash
aws sts get-caller-identity && aws eks update-kubeconfig --name cluster --region us-east-1 && terraform state list
```

1. Delete the services so AWS removes their load balancers:

```bash
kubectl delete svc frontend backend -n default
```

2. After a few minutes this should return an empty list:

```bash
aws elb describe-load-balancers --region us-east-1 --query 'LoadBalancerDescriptions[].LoadBalancerName'
```

3. Delete the hand-made `github-action-user` access key; Terraform cannot delete a user that still has one.

```bash
for k in $(aws iam list-access-keys --user-name github-action-user --query 'AccessKeyMetadata[].AccessKeyId' --output text); do aws iam delete-access-key --user-name github-action-user --access-key-id "$k"; done
```

4. Destroy the Terraform resources, including both ECR repositories and their images. Review the list before typing `yes`.

```bash
terraform destroy
```

5. Verify nothing remains:

```bash
aws eks list-clusters --region us-east-1; aws ecr describe-repositories --region us-east-1 --query 'repositories[].repositoryName'; aws ec2 describe-vpcs --region us-east-1 --filters Name=tag:Name,Values=udacity --query 'Vpcs[].VpcId'; aws ec2 describe-instances --region us-east-1 --filters Name=instance-state-name,Values=pending,running,stopping,stopped --query 'Reservations[].Instances[].InstanceId'; aws ec2 describe-security-groups --region us-east-1 --filters 'Name=group-name,Values=k8s-elb-*' --query 'SecurityGroups[].GroupId'
```

6. Remove the GitHub secrets (from your own terminal):

```bash
gh secret delete AWS_ACCESS_KEY_ID --repo adebowalep/movie-picture-pipeline
```

```bash
gh secret delete AWS_SECRET_ACCESS_KEY --repo adebowalep/movie-picture-pipeline
```

Delete only resources belonging to this project.

## Resource record

| Resource | Identifier | Created | Deleted |
|---|---|---|---|
| EKS cluster and node group | `cluster`, `udacity` | 2026-12-03 | 2026-12-03 |
| VPC | tag `Name=udacity` | 2026-12-03 | 2026-12-03 |
| ECR repositories | `frontend`, `backend` | 2026-12-03 | 2026-12-03 |
| IAM user, policy, roles | `github-action-user`, `github-action-user-permission`, `eks_cluster_role`, `udacity-node-group` | 2026-12-03 | 2026-12-03 |
| Load balancers (created by Kubernetes) | services `frontend`, `backend` | 2026-12-03 | 2026-12-03 |
| `github-action-user` access key | created by hand | 2026-12-03 | 2026-12-03 |
| GitHub secrets | `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY` | 2026-12-03 | 2026-12-03 |

`terraform apply` of the destroy plan reported 24 destroyed and the state was then empty. Follow-up checks in `us-east-1` found no EKS clusters, ECR repositories, load balancers, project VPC, instances, `k8s-elb-*` security groups, volumes, Elastic IPs or cluster log groups; the IAM user, policy and roles no longer exist.

Without the secrets and the infrastructure, any new run of a deployment workflow will fail. To redeploy, repeat steps 2 to 4.
