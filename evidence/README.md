# Evidence

Only genuine captures belong here. What to capture is listed in the [runbook](../docs/DEPLOYMENT-RUNBOOK.md#5-capture-evidence).

| Folder | Contents (captured 2026-12-03) |
|---|---|
| `frontend-ci/`, `backend-ci/` | Successful pull request and manual runs |
| `frontend-cd/`, `backend-cd/` | Successful deployment runs |
| `aws-ecr/` | Repositories and SHA-tagged images |
| `aws-eks/` | Active cluster and ready node |
| `kubernetes/` | Nodes, deployments, pods, rollout status, services |
| `application/` | Deployed `/movies` response and frontend list; `*-with-address-bar.png` show the deployed URLs (a personal bookmark is hidden); `local-docker-frontend.png` is the earlier **local** run |
| `portfolio/` | Captioned set shown in the [project gallery](../docs/PORTFOLIO.md) |
| `teardown/` | Checks showing the AWS resources were removed |
| `pipeline-logs/` | Filtered excerpts from the GitHub Actions logs |
| `local-verification/` | Logs from local container runs |

The infrastructure was destroyed on 2026-12-03; these captures are the record of the live deployment.
