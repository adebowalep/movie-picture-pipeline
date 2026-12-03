# Movie Picture Pipeline

CI/CD for a movie catalog web application: a React frontend and a Flask API, tested and containerised by GitHub Actions, published to Amazon ECR and deployed to Amazon EKS.

## Status

| State | What |
|---|---|
| **Verified on GitHub Actions and AWS** (2026-12-03) | All four workflows; ECR pushes tagged with the commit SHA; EKS rollouts; `/movies` smoke test; browser test of the deployed frontend |
| **Verified locally** | Forced lint and test failures; Docker builds; `actionlint` and `shellcheck`; Kubernetes schema validation; `terraform fmt` and `validate` |
| **Not demonstrated** | A deliberately failing run on GitHub; rollback |

**The AWS resources were destroyed on 2026-12-03 after verification, so these URLs are offline.** They are listed to match the screenshots:

- Frontend: `http://a3e0b5933d02342208e11e6dca2a827a-1149168430.us-east-1.elb.amazonaws.com`
- Backend API: `http://a39bbd12c3c844c21943e03e907fdf7a-1562633969.us-east-1.elb.amazonaws.com/movies`

![Frontend listing movies from the deployed backend](evidence/application/frontend-with-address-bar.png)

![Backend API returning the movies](evidence/application/backend-movies-with-address-bar.png)

Screenshots of the whole deployment are in the [project gallery](docs/PORTFOLIO.md).

Per-criterion detail is in [docs/RUBRIC-COMPLIANCE.md](docs/RUBRIC-COMPLIANCE.md).

## Architecture

```mermaid
flowchart LR
    Dev[Developer] -->|pull request / push| GH[GitHub]
    GH --> GA[GitHub Actions]
    GA -->|lint + test, then| D[Docker Buildx]
    D -->|image tagged with git SHA| ECR[(Amazon ECR)]
    GA -->|kustomize + kubectl| EKS
    ECR -->|image pull| EKS
    subgraph EKS[Amazon EKS: namespace default]
        FE[frontend pod :3000]
        BE[backend pod :5000]
    end
    U[User's browser] -->|HTTP 80 via load balancer| FE
    U -->|GET /movies via load balancer| BE
```

The browser calls the backend directly. The frontend never talks to it from inside the cluster, so `REACT_APP_MOVIE_API_URL` must be the backend's **public** load balancer URL. It is compiled into the JavaScript bundle at build time. The backend enables CORS for this cross-origin call.

## Repository layout

| Path | Contents |
|---|---|
| `starter/frontend` | React 18 app (Node 18.14, npm, ESLint, Jest), Dockerfile, Kustomize manifests |
| `starter/backend` | Flask API (Python 3.10, Pipenv, Flake8, Pytest, uWSGI), Dockerfile, Kustomize manifests |
| `.github/workflows` | Two CI and two CD workflows |
| `.github/actions` | `setup-frontend` and `setup-backend` composite actions |
| `.github/scripts` | Load balancer wait, API smoke test, browser test, CI report |
| `setup/terraform` | VPC, EKS, node group, ECR repositories, CI IAM user |
| `docs`, `evidence` | Runbook, rubric matrix, audit notes, submission evidence |

## Pipelines

| Workflow | File | Automatic trigger | Jobs |
|---|---|---|---|
| Frontend Continuous Integration | `frontend-ci.yaml` | pull request to `main` | lint ∥ test → build → report |
| Backend Continuous Integration | `backend-ci.yaml` | pull request to `main` | lint ∥ test → build → report |
| Frontend Continuous Deployment | `frontend-cd.yaml` | push to `main` | lint ∥ test → build and push → deploy → verify |
| Backend Continuous Deployment | `backend-cd.yaml` | push to `main` | lint ∥ test → build and push → deploy → verify |

All four also run on demand (`workflow_dispatch`).

**Path filters.** A workflow runs automatically only when its application (`starter/<app>/**`), its own workflow file, its setup action or the shared scripts change. A frontend-only change does not start a backend pipeline.

**Failure behaviour.** `build` declares `needs: [lint, test]`, `deploy` needs `build`, and `verify` needs `deploy`. A failed job stops everything after it.

**What the jobs prove**

- CI `build` starts the freshly built container and requests it before passing.
- Frontend CD first checks that the backend URL is public and that `/movies` answers, then builds with it.
- CD `build` confirms the pushed tag exists in ECR.
- `verify` checks the running image tag, then backend: `GET /movies` returns a non-empty list; frontend: a headless Chrome loads the page, asserts every movie from the API is rendered, opens one movie's details, and saves a screenshot as a workflow artifact.

**Supply chain and permissions.** Third-party actions are pinned to commit SHAs. The workflow token is read-only, except the CI `report` job, which may comment on pull requests. Concurrency cancels superseded CI runs and queues deployments.

## Configuration

GitHub → Settings → Secrets and variables → Actions.

| Name | Type | Required | Purpose |
|---|---|---|---|
| `AWS_ACCESS_KEY_ID` | secret | CD | Access key of `github-action-user` |
| `AWS_SECRET_ACCESS_KEY` | secret | CD | Its secret key |
| `AWS_SESSION_TOKEN` | secret | only with temporary credentials | Session token |
| `AWS_REGION` | variable | no (default `us-east-1`) | Region. Terraform is fixed to `us-east-1` |
| `EKS_CLUSTER_NAME` | variable | no (default `cluster`) | Cluster name |
| `REACT_APP_MOVIE_API_URL` | variable | no | Overrides the backend URL. CI defaults to `http://localhost:5000`; CD discovers the `backend` load balancer. Leave it unset unless you have a stable DNS name |

GitHub OIDC would be preferable to long-lived keys, but the course environment provisions an IAM user and is not expected to allow creating an OIDC provider (not tested). Delete the access key when you finish.

## Local development

Backend:

```bash
cd starter/backend && pipenv install --dev && pipenv run lint && pipenv run test
```

Frontend (Node version from `.nvmrc`):

```bash
cd starter/frontend && npm ci && npm run lint && CI=true npm test -- --watch=false
```

Both in containers. macOS uses port 5000 for AirPlay, so the backend is published on 5055:

```bash
docker build -t mp-backend starter/backend
```

```bash
docker build --build-arg=REACT_APP_MOVIE_API_URL=http://localhost:5055 -t mp-frontend starter/frontend
```

```bash
docker run -d --rm --name mp-backend -p 5055:5000 mp-backend
```

```bash
docker run -d --rm --name mp-frontend -p 3000:3000 mp-frontend
```

Open <http://localhost:3000>, then `docker stop mp-frontend mp-backend`.

To confirm the gates work, `FAIL_LINT=true npm run lint`, `FAIL_TEST=true CI=true npm test`, `pipenv run lint-fail` and `FAIL_TEST=true pipenv run test` must all fail.

## Deploying

First-time setup, evidence capture and teardown are in the [deployment runbook](docs/DEPLOYMENT-RUNBOOK.md). **The infrastructure costs money while it exists.**

## Releasing a new version

1. Create a branch and open a pull request against `main`. CI runs for the changed application.
2. Merge when green. CD builds `<ecr-repo>:<commit SHA>`, pushes it and rolls it out.
3. Check the run summary for the commit and URL.

Images are identified only by commit SHA. `kustomize edit set image` changes the runner's checkout and is never committed.

**Roll back**

```bash
kubectl rollout undo deployment/backend -n default
```

Use `deployment/frontend` for the frontend. The next push redeploys from `main`, so revert the bad commit too.

## Validating a deployment

```bash
kubectl get deployments,pods,svc -n default
```

```bash
curl -f "$(.github/scripts/wait-for-lb.sh backend)/movies"
```

Open the frontend load balancer URL; the three movies must be listed.

## Troubleshooting

| Symptom | Cause and fix |
|---|---|
| `Configure AWS credentials` fails | Secrets missing, wrong, or temporary keys without `AWS_SESSION_TOKEN` or expired |
| `kubectl` says unauthorized or forbidden | The EKS access entry is missing. Re-check `terraform apply`. The CI user may only act in namespace `default` |
| Frontend CD times out waiting for `backend` | Deploy the backend first, then re-run the frontend workflow |
| Page loads with no movies | The bundle has an old backend URL (for example after recreating the cluster). Unset or update `REACT_APP_MOVIE_API_URL` and re-run Frontend CD |
| Pods `Pending` | `kubectl describe pod`. The single `t3.small` node has limited capacity |
| `ImagePullBackOff` | Image tag missing in ECR, or the manifests were applied by hand without setting the image |
| `kubectl get nodes` shows nothing after a lab session expired | The replacement node failed to bootstrap. Terminate the stuck instance during an active session; the node group launches a new one |

## Destroying AWS resources

Delete the load balancer services **first**, otherwise they can block VPC deletion. Full procedure and verification: [runbook, teardown](docs/DEPLOYMENT-RUNBOOK.md#teardown).

## Changes from the starter

- Dockerfiles: non-root users, `.dockerignore` files, pinned Pipenv, exec-form backend command.
- Manifests: readiness and liveness probes, resource requests and limits, restricted security context.
- Terraform: the CI user's `ecr:*`, `eks:*`, `ec2:*` policy and cluster-admin access were narrowed to ECR push on the two repositories, `eks:DescribeCluster`, and edit rights in `default`. This replaces `setup/init.sh`, which grants `system:masters` and is not needed.
- `CODEOWNERS` points at the repository owner.
- Application source and dependency lock files are unchanged.

Known limitations and dependency findings are in [docs/AUDIT.md](docs/AUDIT.md).

## License and attribution

Starter application and infrastructure code © Udacity, Inc. See [LICENSE.md](LICENSE.md).
