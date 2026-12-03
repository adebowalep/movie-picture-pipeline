# Audit notes

Audit of the starter archive `cd12354-Movie-Picture-Pipeline-main.zip` and of this implementation.

## How the starter works

| | Frontend | Backend |
|---|---|---|
| Install | `npm ci` (Node 18.14) | `pipenv install --dev --deploy` (Python 3.10) |
| Lint | `npm run lint` | `pipenv run lint` (Flake8, 120 columns) |
| Test | `CI=true npm test -- --watch=false` (3 tests) | `pipenv run test` (3 tests) |
| Port | 3000 (`serve -s build`), Service port 80 | 5000 (uWSGI), Service port 80 |
| Backend discovery | `REACT_APP_MOVIE_API_URL`, fixed at build time | n/a; CORS open to all origins |

Unchanged starter code passed lint and tests, and both Dockerfiles built.

Terraform creates a VPC with one public and one private subnet, an EKS 1.35 cluster `cluster`, a one-node `t3.small` group, ECR repositories `frontend` and `backend`, the IAM roles, the user `github-action-user` and its EKS access entry.

## Starter issues

| Issue | Action |
|---|---|
| No `.dockerignore`; host `node_modules` would be copied into the frontend image | Added for both apps |
| Containers ran as root | Non-root users |
| Unpinned `pip install pipenv` | Pinned |
| Manifests had no probes or resource limits | Added |
| CI user had `ecr:*`, `eks:*`, `ec2:*` and cluster admin | Narrowed |
| `CODEOWNERS` named a Udacity team | Replaced |
| README: backend triggers refer to the frontend; ESLint named for the backend; broken documentation link; `FAIL_TEST` text mentions `MOVIE_HEADING` | README rewritten; pipelines follow the source and rubric |
| `frontend-development-notes.md` and README say TypeScript; the code is JavaScript | Left in place, noted here |
| Course text says to run `init.sh`; Terraform already uses an access entry | Not needed |
| Runner's branded Chrome upgrades public HTTP pages to HTTPS; the first deployed browser test failed against the HTTP-only load balancer (reproduced locally by forcing HTTPS-first) | Test uses Playwright's Chromium and reports navigation errors |
| Lock file holds one platform's `h1` hash, so `init -lockfile=readonly` then `validate` fails on macOS | Normal `init` adds the hash; lock file kept as shipped |

## Security review

- No AWS credentials in the repository; workflows read them only from GitHub Secrets.
- The only Docker build argument is the public backend URL.
- Actions pinned to commit SHAs; `GITHUB_TOKEN` read-only except PR commenting.
- Pull request workflows use `pull_request`, never `pull_request_target`, and use no AWS secrets.
- Terraform state, plans, keys and `.env` files are gitignored.

### Accepted compromises (course environment)

- Long-lived IAM user access keys instead of GitHub OIDC.
- Public EKS API endpoint and nodes in a public subnet.
- Plain HTTP load balancers with no authentication.
- ECR tags are mutable, so re-running a workflow for the same commit can re-push its tag.
- Local, unencrypted Terraform state.
- The runner's preinstalled `kubectl` (1.37 in the current `ubuntu-24.04` image) is two minor versions ahead of the 1.35 cluster, outside the supported skew. Only basic commands are used.
- `POST`, `PUT` and `DELETE` routes are registered without handlers, and an unknown movie ID returns HTTP 500. Application behaviour was left unchanged.

## Outdated dependencies (not upgraded)

Application lock files are unchanged to keep the course application intact. Do not treat this as production-ready.

- Node 18 and Python 3.10 are past end of life; the frontend base image is Alpine 3.17.
- `npm audit --omit=dev` on the lock file: 77 findings (7 critical, 35 high, 21 moderate, 14 low). `react-scripts` is listed as a runtime dependency, so its build toolchain is counted.
- `pip-audit` on the default requirements reported 43 findings across `flask`, `flask-cors`, `jinja2`, `pytest`, `uwsgi`, `werkzeug` and others.

ECR scan-on-push on the deployed images (`cf1f8a3`): backend 1 critical, 12 high, 6 medium. The frontend scan completed and returned no severity counts; with an end-of-life Alpine base, do not read that as proof the image is free of vulnerabilities.
