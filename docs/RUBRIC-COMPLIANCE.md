# Rubric compliance

Assessed 2026-12-03, after the CI runs on GitHub and before any AWS deployment. CD workflow files are on the `cd/deployment` branch until AWS exists.

- **PASS**: a property of the files, checked here.
- **NOT VERIFIED**: implemented, but proof needs a GitHub Actions run.
- **BLOCKED**: needs AWS infrastructure, awaiting the owner's approval.
- **FAIL**: none at present.

## Verification references

| Ref | What was run | Result |
|---|---|---|
| V1 | `actionlint` (includes `shellcheck` on run blocks) on all four workflows; `shellcheck` on scripts | Clean |
| V2 | Workflow names, triggers and `needs` graph parsed with `yq` | `lint`, `test`: no needs; `build`: `lint,test`; `deploy`: `build`; `verify`: `deploy` |
| V3 | [Frontend lint and tests](../evidence/local-verification/frontend-lint-test.log) | Pass; forced lint and test failures exit 1 |
| V4 | [Backend lint and tests](../evidence/local-verification/backend-lint-test.log) | Pass; forced failures exit 1 |
| V5 | [Docker build and integration](../evidence/local-verification/docker-build-and-integration.log), [screenshot](../evidence/application/local-docker-frontend.png) | Both images build; browser renders all movies from the backend; mismatched API URL fails |
| V6 | Kustomize 5.6 `edit set image` + `build`, then `kubeconform -strict` for Kubernetes 1.35 | Valid |
| V7 | `terraform fmt -check`, `init`, `validate` (1.4.5) | Valid. `plan` not run (needs AWS) |

## Frontend CI: `.github/workflows/frontend-ci.yaml`

| Criterion | Status | Evidence | Outstanding |
|---|---|---|---|
| Name `Frontend Continuous Integration` and filename | PASS | V2 | |
| `pull_request` on `main` | PASS | [pull request run](https://github.com/adebowalep/movie-picture-pipeline/actions/runs/47180116097) | |
| Frontend path filtering | PASS | [PR 1](https://github.com/adebowalep/movie-picture-pipeline/pull/1) ran frontend CI; [PR 2](https://github.com/adebowalep/movie-picture-pipeline/pull/2), backend only, did not | |
| Manual execution | PASS | [manual run](https://github.com/adebowalep/movie-picture-pipeline/actions/runs/47180701557) | |
| Parallel lint and test jobs | PASS | V2 | |
| Checkout, Node setup, caching before install | PASS | Composite `setup-frontend`: `setup-node` with `cache: npm`, then `npm ci` | |
| `npm run lint` and `npm test` | PASS | Workflow steps; V3 | |
| Build `needs: [lint, test]` | PASS | V2 | |
| `REACT_APP_MOVIE_API_URL` as build argument | PASS | `build-args` of `docker/build-push-action` (Docker `--build-arg`), from a workflow variable; V5 uses the same argument | |
| Runs without errors | PASS | [pull request run](https://github.com/adebowalep/movie-picture-pipeline/actions/runs/47180116097), [manual run](https://github.com/adebowalep/movie-picture-pipeline/actions/runs/47180701557): all jobs green | |

## Backend CI: `.github/workflows/backend-ci.yaml`

| Criterion | Status | Evidence | Outstanding |
|---|---|---|---|
| Name `Backend Continuous Integration` and filename | PASS | V2 | |
| `pull_request` on `main` | PASS | [pull request run](https://github.com/adebowalep/movie-picture-pipeline/actions/runs/47180704244) | |
| Backend path filtering | PASS | [PR 2](https://github.com/adebowalep/movie-picture-pipeline/pull/2) ran backend CI only; [PR 1](https://github.com/adebowalep/movie-picture-pipeline/pull/1), frontend only, did not run it | |
| Manual execution | PASS | [manual run](https://github.com/adebowalep/movie-picture-pipeline/actions/runs/47181326396) | |
| Parallel `pipenv run lint` and `pipenv run test` | PASS | V2, V4 | |
| Docker build `needs: [lint, test]` | PASS | V2; V5 | |
| Runs without errors | PASS | [pull request run](https://github.com/adebowalep/movie-picture-pipeline/actions/runs/47180704244), [manual run](https://github.com/adebowalep/movie-picture-pipeline/actions/runs/47181326396): all jobs green | |

## Frontend CD: `.github/workflows/frontend-cd.yaml`

| Criterion | Status | Evidence | Outstanding |
|---|---|---|---|
| Name `Frontend Continuous Deployment` and filename | PASS | V2 | |
| Push to `main` with path filter | NOT VERIFIED | Configured; V1 | Merge a change |
| Manual execution | NOT VERIFIED | `workflow_dispatch`; V2 | Run workflow |
| Lint and test before build | PASS | V2 | |
| AWS credentials from Secrets, none hard-coded | PASS | `configure-aws-credentials` reads `secrets.*` | Needs secrets to run |
| `amazon-ecr-login` and image push tagged with SHA | BLOCKED | Configured | ECR and secrets |
| Kustomize deployment to EKS with `kubectl` | BLOCKED | Configured; V6 | EKS |
| Correct backend URL as build argument | BLOCKED | Resolves and tests the backend load balancer | Deployed backend |
| Working frontend showing movies | BLOCKED | `verify` job browser test; V5 locally | Deployment, URL or screenshot |

## Backend CD: `.github/workflows/backend-cd.yaml`

| Criterion | Status | Evidence | Outstanding |
|---|---|---|---|
| Name `Backend Continuous Deployment` and filename | PASS | V2 | |
| Push to `main` with path filter | NOT VERIFIED | Configured; V1 | Merge a change |
| Manual execution | NOT VERIFIED | `workflow_dispatch`; V2 | Run workflow |
| Lint and test before build | PASS | V2 | |
| AWS credentials from Secrets, none hard-coded | PASS | `configure-aws-credentials` reads `secrets.*` | Needs secrets to run |
| `amazon-ecr-login` and image push tagged with SHA | BLOCKED | Configured | ECR and secrets |
| Kustomize deployment to EKS with `kubectl` | BLOCKED | Configured; V6 | EKS |
| Working `/movies` endpoint | BLOCKED | `verify` job smoke test; V5 locally | Deployment, URL or screenshot |

## Security and evidence

| Criterion | Status | Evidence | Outstanding |
|---|---|---|---|
| No hard-coded AWS credentials | PASS | Pattern scan of the repository before commit; see [audit](AUDIT.md) | Re-check screenshots |
| Failed tests block builds and deployments | PASS | V2, V3, V4 | Optional live demonstration |
| Successful workflow runs | BLOCKED | Both CI workflows are green on [Actions](https://github.com/adebowalep/movie-picture-pipeline/actions) | CD runs need AWS |
| ECR images and running workloads | BLOCKED | None yet | AWS deployment |
| Functional deployed frontend and backend | BLOCKED | Local only (V5) | AWS deployment |

## Optional improvements

| Suggestion | State |
|---|---|
| Composite actions (`setup-frontend`, `setup-backend`) | Verified in CI runs |
| Buildx layer caching with `type=gha`, `mode=max` | Runs in CI |
| Job summaries and one PR comment per CI pipeline | Verified on both pull requests |
| Rollout wait and post-deployment smoke tests | Implemented; test scripts verified against local containers |
