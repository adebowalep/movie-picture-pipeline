# Project gallery

Captured on 2026-12-03 from the live deployment on AWS. Architecture and design are described in the [README](../README.md).

## What was built

- Four GitHub Actions workflows: CI and CD for a React frontend and a Flask API.
- Lint and test in parallel; build, deploy and verification gated behind them.
- Images tagged with the commit SHA, pushed to Amazon ECR and rolled out to Amazon EKS with Kustomize.
- Infrastructure as code with Terraform (24 resources), with the CI user narrowed to ECR push, `eks:DescribeCluster` and edit rights in one namespace.
- Post-deployment checks, including a real browser asserting that the frontend renders the backend's data.

## The running application

![Deployed frontend with its load balancer address](../evidence/application/frontend-with-address-bar.png)
![Frontend listing movies](../evidence/portfolio/app/app-frontend-list.png)
![Movie details loaded from the API](../evidence/portfolio/app/app-frontend-details.png)
![Backend movie list with its load balancer address](../evidence/application/backend-movies-with-address-bar.png)
![Backend movie by ID](../evidence/portfolio/app/app-api-movie-by-id.png)

## CI/CD in GitHub Actions

### Repository and run history
![Repository](../evidence/portfolio/github/github-repository.png)
![Actions history](../evidence/portfolio/github/github-actions-history.png)

### Continuous integration: parallel lint and test, then build
![Frontend CI](../evidence/portfolio/github/github-run-frontend-ci.png)
![Backend CI](../evidence/portfolio/github/github-run-backend-ci.png)
![Automated pull request report](../evidence/portfolio/github/github-pr1-ci-report.png)

### Continuous deployment: build and push, deploy, verify
![Frontend CD](../evidence/portfolio/github/github-run-frontend-cd.png)
![Backend CD](../evidence/portfolio/github/github-run-backend-cd.png)
![Frontend CD run manually](../evidence/portfolio/github/github-run-frontend-cd-manual.png)
![Backend CD run manually](../evidence/portfolio/github/github-run-backend-cd-manual.png)
![Deployment job summary](../evidence/portfolio/github/github-deployment-job-summary.jpg)
![Credentials held as GitHub secrets](../evidence/portfolio/github/github-actions-secrets.jpg)

## A real failure and its fix

The first frontend deployment passed every step except browser verification, although the application was serving. The runner's branded Chrome appears to have upgraded the public HTTP page to HTTPS, which the load balancer does not serve; forcing that behaviour locally reproduced a navigation failure. The test script also hid the original error behind an unhandled promise rejection. The fix switched to Playwright's Chromium and surfaced navigation errors.

![Failed run](../evidence/portfolio/github/github-run-frontend-cd-failed-before-fix.png)
![Fix pull request](../evidence/portfolio/github/github-pr4-fix.png)

## Infrastructure as code

![Terraform plan](../evidence/portfolio/aws/13-terraform-plan.jpg)
![Terraform state and outputs](../evidence/portfolio/aws/14-terraform-state-and-outputs.jpg)
![VPC resource map](../evidence/portfolio/aws/08-vpc-resource-map.jpg)

## Amazon EKS

![Cluster overview](../evidence/portfolio/aws/01-eks-cluster-overview.jpg)
![Node group](../evidence/portfolio/aws/02-eks-compute-node-group.jpg)
![Workload status](../evidence/portfolio/aws/03-eks-workload-status.jpg)
![Backend deployment](../evidence/portfolio/aws/04-eks-backend-deployment.jpg)
![Frontend deployment](../evidence/portfolio/aws/05-eks-frontend-deployment.jpg)
![Worker node](../evidence/portfolio/aws/09-ec2-worker-node.jpg)
![Load balancers](../evidence/portfolio/aws/10-load-balancers.jpg)

## Kubernetes from the command line

![Workloads, image tags and API response](../evidence/portfolio/aws/15-kubectl-workloads-and-api.jpg)
![Probes, limits and rolling update history](../evidence/portfolio/aws/16-kubectl-describe-rolling-update.jpg)

## Security

![CI user limited to edit rights](../evidence/portfolio/aws/06-eks-access-entries-least-privilege.jpg)
![CI user IAM policy](../evidence/portfolio/aws/07-iam-ci-user-policy.jpg)
![Images tagged by commit SHA](../evidence/portfolio/aws/11-ecr-image-tags.jpg)
![ECR vulnerability scan](../evidence/portfolio/aws/12-ecr-vulnerability-scan.jpg)

The scan reports 1 critical, 12 high and 6 medium findings in the backend image. The course application's dependencies were deliberately left unchanged; see the [audit](AUDIT.md).

## Teardown

All 24 Terraform resources were destroyed after capture, and direct checks found nothing left.

![Clusters, repositories, load balancers, network and instances removed](../evidence/teardown/aws-resources-removed.jpg)
![IAM entities, volumes, addresses and log groups removed](../evidence/teardown/iam-and-storage-removed.jpg)

## Pipeline logs

Filtered excerpts: [frontend CI](../evidence/pipeline-logs/frontend-ci.log), [backend CI](../evidence/pipeline-logs/backend-ci.log), [frontend CD](../evidence/pipeline-logs/frontend-cd.log), [backend CD](../evidence/pipeline-logs/backend-cd.log).
