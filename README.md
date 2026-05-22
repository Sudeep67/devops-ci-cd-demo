# devops-ci-cd-demo

A production-grade CI/CD pipeline demo built around a Python Flask microservice.  
Demonstrates multi-stage Docker builds, Jenkins pipelines, GitHub Actions workflows, automated testing, smoke tests, and approval-gated production deployments.

---

## Architecture

```
Developer Push
      │
      ▼
┌─────────────────────────────────────────────────┐
│              CI/CD Pipeline                     │
│                                                 │
│  Checkout → Install & Test → Build Image        │
│       → Security Scan → Push to Registry        │
│       → Deploy Staging → Smoke Test             │
│       → Approval Gate → Deploy Production       │
└─────────────────────────────────────────────────┘
      │                          │
      ▼                          ▼
 Jenkins                   GitHub Actions
 (Jenkinsfile)             (.github/workflows/)
      │
      ▼
┌─────────────┐     ┌─────────────┐
│   Staging   │     │ Production  │
│  :5001      │────▶│  :5000      │
└─────────────┘     └─────────────┘
      │
      ▼
 Nginx Reverse Proxy (optional, see /nginx)
```

---

## What This Demonstrates

| Area | Implementation |
|---|---|
| Multi-stage Docker build | Reduces image size by ~85% vs naive builds |
| Layer caching | Deps cached separately from app code |
| Automated testing | pytest with health/readiness checks |
| Security scanning | Trivy/Snyk integration point |
| Approval gate | Manual promotion from staging → production |
| GitHub Actions cache | `cache-from: type=gha` for faster builds |
| Non-root container | Runs as `appuser` for security |

---

## Docker Image Optimization

One of the key outcomes of this setup is aggressive image size reduction using multi-stage builds:

```
Naive build (python:3.12):         ~1.2 GB
Multi-stage (python:3.12-slim):    ~180 MB
Reduction:                          ~85%
```

**How it works:**
1. **Builder stage** — installs all pip dependencies into `/install`
2. **Production stage** — copies only `/install` + `app.py` into a clean slim image
3. No pip, no build tools, no cache in the final image

---

## Project Structure

```
devops-ci-cd-demo/
├── app.py                        # Flask application
├── requirements.txt              # Python dependencies
├── Dockerfile                    # Multi-stage optimized build
├── .dockerignore
├── Jenkinsfile                   # Jenkins declarative pipeline
├── .github/
│   └── workflows/
│       └── ci-cd.yml             # GitHub Actions pipeline
└── tests/
    └── test_app.py               # pytest test suite
```

---

## Running Locally

```bash
# Clone the repo
git clone https://github.com/Sudeep67/devops-ci-cd-demo.git
cd devops-ci-cd-demo

# Run with Docker
docker build -t devops-ci-cd-demo .
docker run -p 5000:5000 devops-ci-cd-demo

# Test endpoints
curl http://localhost:5000/
curl http://localhost:5000/health
curl http://localhost:5000/ready
```

---

## Running Tests

```bash
pip install -r requirements.txt
pytest tests/ -v
```

---

## Jenkins Setup

1. Create a new Pipeline job in Jenkins
2. Point it to this repo
3. Jenkins will auto-detect the `Jenkinsfile`
4. Add `dockerhub-credentials` in Jenkins Credentials Manager
5. Update `REGISTRY` in `Jenkinsfile` to your Docker Hub username

**Pipeline stages:**
```
Checkout → Install & Test → Build → Scan → Push → Deploy Staging → Smoke Test → Approval → Deploy Prod
```

---

## GitHub Actions Setup

Add these secrets to your GitHub repo (`Settings → Secrets`):

| Secret | Value |
|---|---|
| `DOCKERHUB_USERNAME` | Your Docker Hub username |
| `DOCKERHUB_TOKEN` | Docker Hub access token |
| `PROD_HOST` | Production server IP |
| `PROD_USER` | SSH username |
| `PROD_SSH_KEY` | Private SSH key |

---

## Key Engineering Decisions

- **Gunicorn over Flask dev server** — production-grade WSGI server, multi-worker
- **Non-root user** — container runs as `appuser`, not root
- **.dockerignore** — excludes tests, cache, and git history from image context
- **Smoke tests in pipeline** — `/health` and `/ready` endpoints validated before promotion
- **Approval gate** — no auto-deploy to production; requires explicit sign-off

---

## Author

**Sudeep Kumar Behera** — DevOps Engineer  
[LinkedIn](https://linkedin.com/in/sudeepkumar-behera) · [GitHub](https://github.com/Sudeep67)
