# Module 6 Part 3 - CI/CD with GitHub Actions and Argo CD

Himanshu Agestya - COMP-4001 Developing in a DevOps Environment

Pixel River Financial Bank Application: Flask backend, JavaScript
transactions service, syncer, student portfolio frontend, MongoDB
and nginx, deployed on Kubernetes with a fully automated GitOps
pipeline.

## How the pipeline works
1. A push to `main` triggers GitHub Actions (`.github/workflows/ci-cd.yml`).
2. Actions builds and pushes the backend, transactions,
   studentportfolio and syncer images to GHCR, tagged with the
   commit SHA.
3. Actions updates the image tags in the `k8s/` manifests and pushes
   them to the GitOps repository (`module_6_part3gitops`).
4. Argo CD watches the GitOps repository, detects the change, and
   syncs it to the cluster. Kubernetes performs a rolling update.

## Repositories
- App repository: https://github.com/himanshu00-stack/module_6_part3
- GitOps repository: https://github.com/himanshu00-stack/module_6_part3gitops

## Required repository secrets (app repo)
- `CR_PAT` - token with repo, workflow and write:packages
- `GITOPS_PAT` - token with repo access to the GitOps repository
- `GITOPS_REPO` - `himanshu00-stack/module_6_part3gitops`

## Local run (Docker Compose)
```bash
docker compose up -d --build
```
Open http://localhost/ and http://localhost/api/login.
