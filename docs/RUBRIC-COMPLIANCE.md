# Rubric compliance

Assessed 2026-12-03 against the live deployment on AWS, which was destroyed afterwards ([teardown record](DEPLOYMENT-RUNBOOK.md#resource-record)). Evidence below is what was captured while it ran.

- **PASS**: verified, with the evidence listed.
- **NOT VERIFIED** / **BLOCKED** / **FAIL**: none of the mandatory criteria at present.

One earlier [Frontend CD run](https://github.com/adebowalep/movie-picture-pipeline/actions/runs/47201188493) failed in its browser verification step although the application was serving; the test was fixed in [PR 4](https://github.com/adebowalep/movie-picture-pipeline/pull/4) and later runs passed. See the [audit](AUDIT.md).

## Verification references

| Ref | What was run | Result |
|---|---|---|
| V1 | `actionlint` (includes `shellcheck` on run blocks) on all four workflows; `shellcheck` on scripts | Clean |
| V2 | Workflow names, triggers and `needs` graph parsed with `yq` | `lint`, `test`: no needs; `build`: `lint,test`; `deploy`: `build`; `verify`: `deploy` |
| V3 | [Frontend lint and tests](../evidence/local-verification/frontend-lint-test.log) | Pass; forced lint and test failures exit 1 |
| V4 | [Backend lint and tests](../evidence/local-verification/backend-lint-test.log) | Pass; forced failures exit 1 |
| V5 | [Docker build and integration](../evidence/local-verification/docker-build-and-integration.log), [screenshot](../evidence/application/local-docker-frontend.png) | Both images build; browser renders all movies from the backend; mismatched API URL fails |
| V6 | Kustomize 5.6 `edit set image` + `build`, then `kubeconform -strict` for Kubernetes 1.35 | Valid |
| V7 | `terraform fmt -check`, `init`, `validate` (1.4.5); `plan` and `apply` (1.9.8, AWS CloudShell) | 24 resources created |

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
| Push to `main` with path filter | PASS | [push run](https://github.com/adebowalep/movie-picture-pipeline/actions/runs/47203321102), started by a merge that changed watched paths | |
| Manual execution | PASS | [manual run](https://github.com/adebowalep/movie-picture-pipeline/actions/runs/47204910422) | |
| Lint and test before build | PASS | V2; run graph | |
| AWS credentials from Secrets, none hard-coded | PASS | `configure-aws-credentials` reads `secrets.*` | |
| `amazon-ecr-login` and image push tagged with SHA | PASS | [push run](https://github.com/adebowalep/movie-picture-pipeline/actions/runs/47203321102); [image tags](../evidence/aws-ecr/frontend-image-tags.jpg) | |
| Kustomize deployment to EKS with `kubectl` | PASS | [push run](https://github.com/adebowalep/movie-picture-pipeline/actions/runs/47203321102); [workloads and rollout](../evidence/kubernetes/workloads-and-rollout.jpg) | |
| Correct backend URL as build argument | PASS | Build log shows `--build-arg REACT_APP_MOVIE_API_URL=` set to the backend load balancer | |
| Working frontend showing movies | PASS | [push run](https://github.com/adebowalep/movie-picture-pipeline/actions/runs/47203321102) browser test; [screenshot with address bar](../evidence/application/frontend-with-address-bar.png) | |
| Runs without errors | PASS | [push run](https://github.com/adebowalep/movie-picture-pipeline/actions/runs/47203321102), [manual run](https://github.com/adebowalep/movie-picture-pipeline/actions/runs/47204910422): all jobs green; [screenshot](../evidence/frontend-cd/push-run.jpg) | |

## Backend CD: `.github/workflows/backend-cd.yaml`

| Criterion | Status | Evidence | Outstanding |
|---|---|---|---|
| Name `Backend Continuous Deployment` and filename | PASS | V2 | |
| Push to `main` with path filter | PASS | [push run](https://github.com/adebowalep/movie-picture-pipeline/actions/runs/47203321040), started by a merge that changed watched paths | |
| Manual execution | PASS | [manual run](https://github.com/adebowalep/movie-picture-pipeline/actions/runs/47204905250) | |
| Lint and test before build | PASS | V2; run graph | |
| AWS credentials from Secrets, none hard-coded | PASS | `configure-aws-credentials` reads `secrets.*` | |
| `amazon-ecr-login` and image push tagged with SHA | PASS | [push run](https://github.com/adebowalep/movie-picture-pipeline/actions/runs/47203321040); [image tags](../evidence/aws-ecr/backend-image-tags.jpg) | |
| Kustomize deployment to EKS with `kubectl` | PASS | [push run](https://github.com/adebowalep/movie-picture-pipeline/actions/runs/47203321040); [workloads and rollout](../evidence/kubernetes/workloads-and-rollout.jpg) | |
| Working `/movies` endpoint | PASS | [push run](https://github.com/adebowalep/movie-picture-pipeline/actions/runs/47203321040) smoke test; [screenshot with address bar](../evidence/application/backend-movies-with-address-bar.png) | |
| Runs without errors | PASS | [push run](https://github.com/adebowalep/movie-picture-pipeline/actions/runs/47203321040), [manual run](https://github.com/adebowalep/movie-picture-pipeline/actions/runs/47204905250): all jobs green; [screenshot](../evidence/backend-cd/push-run.jpg) | |

## Security and evidence

| Criterion | Status | Evidence | Outstanding |
|---|---|---|---|
| No hard-coded AWS credentials | PASS | Pattern scan of the repository before commit; see [audit](AUDIT.md) | Re-check screenshots |
| Failed tests block builds and deployments | PASS | V2, V3, V4 | Optional live demonstration |
| Successful workflow runs | PASS | [Actions](https://github.com/adebowalep/movie-picture-pipeline/actions); screenshots under `../evidence/*-ci/` and `*-cd/` | |
| ECR images and running workloads | PASS | [ECR](../evidence/aws-ecr/repositories.jpg), [EKS](../evidence/aws-eks/cluster-active.jpg), [Kubernetes](../evidence/kubernetes/workloads-and-rollout.jpg) | |
| Functional deployed frontend and backend | PASS | [Frontend](../evidence/application/frontend-movie-list.jpg), [API](../evidence/application/backend-movies-api.jpg) | |

## Optional improvements

| Suggestion | State |
|---|---|
| Composite actions (`setup-frontend`, `setup-backend`) | Verified in CI runs |
| Buildx layer caching with `type=gha`, `mode=max` | Runs in CI and CD |
| Job summaries and one PR comment per CI pipeline | Verified on both pull requests |
| Rollout wait and post-deployment smoke tests | Verified in both CD pipelines |
