# Deployment runbook

Run commands from the repository root unless stated.

## Cost

While the stack exists you pay for the EKS control plane, one `t3.small` node, two load balancers, public IPv4 addresses and a little ECR storage: roughly **US$0.20 per hour (about US$5 per day)**. This is an estimate; check current AWS pricing and your lab budget. Do the whole section in one lab session and tear down afterwards.

## 1. Preconditions

- All local checks pass (see the README).
- Enough lab session time and budget remain.
- You are using an IAM user with administrator access, not the `voclabs` federated role. Export its keys in your own shell; never write them to a file in this repository.

```bash
aws sts get-caller-identity
```

## 2. Provision infrastructure

```bash
terraform -chdir=setup/terraform init
```

```bash
terraform -chdir=setup/terraform validate
```

```bash
terraform -chdir=setup/terraform plan -out=tfplan
```

Review the plan: one VPC, one EKS cluster named `cluster`, one node, two ECR repositories, the CI IAM user and its policy. Then:

```bash
terraform -chdir=setup/terraform apply tfplan
```

Keep `setup/terraform/terraform.tfstate` safe until teardown is complete. It is gitignored. `init` may add one platform checksum to `.terraform.lock.hcl`; that is expected.

You do **not** need `setup/init.sh`: Terraform grants the CI user access through an EKS access entry.

## 3. Add the secrets

Create an access key for `github-action-user` (IAM console → Users → Security credentials). Then add the secrets to the repository. Each command prompts for the value.

```bash
gh secret set AWS_ACCESS_KEY_ID
```

```bash
gh secret set AWS_SECRET_ACCESS_KEY
```

## 4. Merge the deployment pipelines

The CD workflows wait on the `cd/deployment` branch so they cannot run before AWS exists. Merge **only after steps 2 and 3**:

```bash
gh pr create --base main --head cd/deployment --title "Add continuous deployment pipelines" --body "Adds the frontend and backend deployment workflows with post-deployment verification."
```

```bash
gh pr merge cd/deployment --merge
```

The merge starts both CD workflows. The frontend one waits up to about 20 minutes for the backend to be reachable; if it times out, re-run it after Backend CD is green:

```bash
gh workflow run "Frontend Continuous Deployment"
```

To exercise path filters again later, open a pull request that touches only one application.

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

Confirm you are in the right account and cluster first.

```bash
aws sts get-caller-identity
```

```bash
kubectl config current-context
```

```bash
terraform -chdir=setup/terraform state list
```

1. Delete the services so AWS removes their load balancers:

```bash
kubectl delete svc frontend backend -n default
```

2. Wait a few minutes until both lists are empty of this project's load balancers:

```bash
aws elb describe-load-balancers --region us-east-1 --query 'LoadBalancerDescriptions[].LoadBalancerName'
```

```bash
aws elbv2 describe-load-balancers --region us-east-1 --query 'LoadBalancers[].LoadBalancerName'
```

3. Delete the `github-action-user` access key you created by hand. Terraform cannot delete a user that still has one. List the key IDs, then delete each:

```bash
aws iam list-access-keys --user-name github-action-user
```

```bash
aws iam delete-access-key --user-name github-action-user --access-key-id REPLACE_WITH_KEY_ID
```

4. Destroy the Terraform resources. This also deletes both ECR repositories and their images.

```bash
terraform -chdir=setup/terraform destroy
```

5. Verify nothing remains:

```bash
aws eks list-clusters --region us-east-1
```

```bash
aws ecr describe-repositories --region us-east-1 --query 'repositories[].repositoryName'
```

```bash
aws ec2 describe-instances --region us-east-1 --filters Name=instance-state-name,Values=pending,running,stopping,stopped --query 'Reservations[].Instances[].InstanceId'
```

```bash
aws ec2 describe-vpcs --region us-east-1 --filters Name=tag:Name,Values=udacity --query 'Vpcs[].VpcId'
```

```bash
aws ec2 describe-security-groups --region us-east-1 --filters 'Name=group-name,Values=k8s-elb-*' --query 'SecurityGroups[].GroupId'
```

6. Remove the GitHub secrets, and any temporary administrator user you created for Terraform:

```bash
gh secret delete AWS_ACCESS_KEY_ID
```

```bash
gh secret delete AWS_SECRET_ACCESS_KEY
```

Delete only resources belonging to this project.

## Resource record

Fill in during deployment.

| Resource | Identifier | Created | Deleted |
|---|---|---|---|
| EKS cluster and node group | | | |
| VPC | | | |
| ECR `frontend`, `backend` | | | |
| IAM `github-action-user`, policy, roles | | | |
| Load balancers (created by Kubernetes) | | | |
| `github-action-user` access key | | | |
