# My CI/CD Demo


# Prerequisites

Before running this project, ensure the following tools and accounts are installed and configured.

## Required Software

### Git

Verify installation:

```bash
git --version
```

Purpose:

* Source code management
* Push code to GitHub
* Trigger CI/CD pipeline

---

### Node.js

Verify installation:

```bash
node -v
```

Purpose:

* Run the application

Recommended Version:

```text
Node.js 24.x
```

---

### Docker

Verify installation:

```bash
docker --version
docker ps
```

Purpose:

* Build container images
* Run containers locally
* Push images to Amazon ECR

---

### Kubernetes CLI (kubectl)

Verify installation:

```bash
kubectl version --client
```

Purpose:

* Deploy applications
* Manage Kubernetes resources
* Verify deployment status

---

### minikube

Verify installation:

```bash
minikube version
```

Purpose:

* Local Kubernetes development cluster
* Application deployment testing

Create cluster:

```bash
minikube start --driver=docker
```

Verify:

```bash
kubectl --context minikube get nodes
```

Expected:

```text
NAME       STATUS   ROLES           AGE
minikube   Ready    control-plane
```

---

### AWS CLI

Verify installation:

```bash
aws --version
aws sts get-caller-identity
```

Purpose:

* Create the ECR repository and IAM role
* Get the ECR login used by Kubernetes during deployment

---

### Trivy (optional)

The pipeline runs Trivy for you. Install it only to scan images locally:

```bash
trivy image my-cicd-demo:latest
```

---

## Required Accounts

### GitHub Account

Required for:

* Source code repository
* GitHub Actions workflows
* Secret management

Repository Example:

```text
https://github.com/<username>/my-cicd-demo
```

---

### AWS Account

Required for:

* Private Docker image storage in Amazon ECR
* An IAM role that GitHub Actions assumes through OIDC

Example registry:

```text
<account-id>.dkr.ecr.<region>.amazonaws.com
```

---

## GitHub Repository Variables

Configure these under **Settings > Secrets and variables > Actions > Variables**:

| Variable Name | Purpose                                   |
| ------------- | ----------------------------------------- |
| AWS_REGION    | Region of the ECR repository              |
| AWS_ROLE_ARN  | IAM role assumed by GitHub Actions (OIDC) |

No AWS access keys are stored in GitHub.

---

## Self-Hosted Runner

The deploy job needs a self-hosted GitHub Actions runner on the machine running minikube, because GitHub-hosted runners cannot reach a local cluster.

If this repository is public, require approval for workflow runs from all external contributors. Otherwise a pull request from a fork could run code on the runner machine.

---

## Local Environment Validation

Verify all prerequisites:

### Verify Docker

```bash
docker ps
```

### Verify Kubernetes

```bash
kubectl get nodes
```

### Verify minikube Cluster

```bash
minikube status
```

### Verify AWS Access

```bash
aws sts get-caller-identity
```

### Verify GitHub Access

```bash
git remote -v
```

---

## Expected Environment Architecture

```text
Developer Laptop
│
├── Git
├── Node.js
├── Docker
├── kubectl
├── minikube
├── AWS CLI
├── Self-hosted GitHub runner
│
└── GitHub Repository
      │
      └── GitHub Actions
              │
              ├── Build
              ├── Test
              ├── Trivy Scan
              ├── Push to Amazon ECR
              └── Deploy to Kubernetes

Local minikube Cluster
│
└── Application Pods

Amazon ECR
│
└── Docker Images
```

## Prerequisite Verification Checklist

* [ ] Git installed
* [ ] Node.js installed
* [ ] Docker installed and running
* [ ] kubectl installed
* [ ] minikube installed
* [ ] AWS CLI installed and configured
* [ ] GitHub repository created
* [ ] GitHub Actions enabled
* [ ] ECR repository created
* [ ] IAM OIDC provider and role created
* [ ] GitHub variables configured
* [ ] Self-hosted runner online
* [ ] ANTHROPIC_API_KEY secret added (for AI failure diagnosis)
* [ ] Kubernetes cluster running

Once all prerequisites are completed, a simple:

```bash
git push origin main
```

will automatically trigger the entire DevSecOps pipeline.


# CI/CD and DevSecOps Pipeline with GitHub Actions, Trivy, Amazon ECR, and Kubernetes

## Project Overview

This project demonstrates a complete end-to-end DevSecOps pipeline using:

* GitHub
* GitHub Actions
* Node.js
* Docker
* Trivy Vulnerability Scanner
* Amazon ECR
* Kubernetes
* minikube Local Kubernetes Cluster

The pipeline automates the software delivery process from source code commit to Kubernetes deployment while incorporating container security scanning.

## Pipeline Architecture

```text
Developer
    ↓
Git Push
    ↓
GitHub Actions
    ↓
Build & Test
    ↓
Docker Build
    ↓
Trivy Security Scan
    ↓
Push Image to Amazon ECR
    ↓
Deploy to Kubernetes
    ↓
Rollout Verification
```

## DevSecOps Workflow

The pipeline is automatically triggered whenever code is pushed to the main branch.

```bash
git add .
git commit -m "Feature update"
git push origin main
```

GitHub Actions then performs all stages automatically.

---

# Stage 1: Source Code Checkout

The pipeline begins by checking out the latest source code from GitHub.

Purpose:

* Retrieve application code
* Ensure pipeline runs against latest commit
* Establish working directory for build process

---

# Stage 2: Application Build and Testing

The app is started and a smoke test checks its response:

```bash
node app.js &
curl -fsS --retry 30 --retry-delay 1 --retry-connrefused http://127.0.0.1:3000 | grep "Hello from CI/CD"
```

CodeQL then scans the source code.

Purpose:

* Verify application functionality
* Prevent deployment of broken code
* Catch issues early in the pipeline

Benefits:

* Early feedback
* Improved code quality
* Reduced deployment failures

---

# Stage 3: Docker Image Build

After successful testing, a Docker image is created.

Example:

```bash
docker build -t my-cicd-demo .
```

The image is tagged using the Git commit SHA:

```text
<account-id>.dkr.ecr.<region>.amazonaws.com/my-cicd-demo:<commit-sha>
```

Benefits:

* Version tracking
* Immutable deployments
* Rollback capability

---

# Stage 4: Trivy Container Security Scan

Before the image is pushed to the registry, Trivy performs a vulnerability scan.

Example:

```bash
trivy image <account-id>.dkr.ecr.<region>.amazonaws.com/my-cicd-demo:<commit-sha>
```

Trivy scans:

* Operating System packages
* Application dependencies
* Known CVEs
* Misconfigurations
* Secrets
* Vulnerable libraries

Severity Levels:

* CRITICAL
* HIGH
* MEDIUM
* LOW

Purpose:

* Shift security left
* Detect vulnerabilities before deployment
* Improve container security posture

Example Findings:

```text
CRITICAL: 0
HIGH: 1
MEDIUM: 5
LOW: 12
```

The pipeline fails if Trivy finds a HIGH or CRITICAL vulnerability that has a fix available. This prevents those images from being pushed or deployed.

Before the image is built, Trivy also checks the Dockerfile and the files in `k8s/` for insecure settings. HIGH or CRITICAL findings stop the pipeline.

---

# Stage 5: Authentication to AWS

GitHub Actions uses OIDC to assume an IAM role and receives short-lived AWS credentials. The role can only be assumed from the main branch of this repository.

Required GitHub variables:

```text
AWS_REGION
AWS_ROLE_ARN
```

---

# Stage 6: Push Image to Amazon ECR

After passing the security scan, the image is pushed to a private ECR repository:

```text
<account-id>.dkr.ecr.<region>.amazonaws.com/my-cicd-demo:<commit-sha>
```

Pull requests are built, tested and scanned, but not pushed or deployed.

---

# Stage 7: Kubernetes Deployment

The pipeline deploys the application to Kubernetes using manifests stored in:

```text
k8s/
```

Deployment Manifest:

```text
k8s/deployment.yaml
```

Service Manifest:

```text
k8s/service.yaml
```

The deployment defines:

* Replica count
* Container image
* Image pull secret
* Container port
* Labels and selectors

The service provides network access to the application.

Security settings in the deployment:

* Runs as a non-root user with all Linux capabilities dropped
* Read-only container file system
* No Kubernetes API token in the pods
* CPU and memory limits
* Readiness and liveness checks

---

# Pinned GitHub Actions

Every action in the workflows is pinned to an exact commit, with its version in a comment. This prevents a changed or hijacked tag from altering the pipeline. To update an action, replace both the commit and the version comment.

---

# Stage 8: Kubernetes Image Pull Secret

Since the ECR repository is private, Kubernetes must authenticate before pulling images. The pipeline creates or refreshes this secret on each deployment:

```text
ecr-regcred
```

ECR logins expire after 12 hours. If a pod later needs to pull the image again and shows `ImagePullBackOff`, re-run the deploy job.

---

# Stage 9: Rolling Deployment

The deploy job replaces `IMAGE_PLACEHOLDER` in `k8s/deployment.yaml` with the ECR image for the current commit, then runs:

```bash
kubectl apply -f k8s/
```

Benefits:

* Zero manual deployment steps
* Version-controlled releases
* Consistent deployments

---

# Stage 10: Deployment Verification

The pipeline validates the deployment:

```bash
kubectl rollout status deployment/my-cicd-demo
```

Purpose:

* Verify pods start successfully
* Confirm deployment health
* Detect deployment failures

Success Criteria:

```text
deployment "my-cicd-demo" successfully rolled out
```

---

# AI Failure Diagnosis

When the pipeline fails, a second workflow, `.github/workflows/diagnose-failure.yml`, asks Claude to read the failed logs and code. It then posts the cause, the evidence and a suggested fix.

```text
Pipeline fails
    ↓
Collect the failed job logs
    ↓
Claude reads the logs and code (read-only)
    ↓
A separate job without AI posts the diagnosis
    ↓
You review and apply the fix
```

| Failure                    | Where the diagnosis appears         |
| -------------------------- | ----------------------------------- |
| On an open pull request    | Comment on the pull request         |
| On main                    | GitHub issue                        |
| Manual run of the workflow | Summary page of the workflow run    |

## Setup

1. Create an API key at https://platform.claude.com and set a monthly spending limit.
2. In GitHub, open **Settings > Secrets and variables > Actions > Secrets** and add the key as a repository secret named `ANTHROPIC_API_KEY`.
3. Merge the workflow into main. GitHub only runs this type of workflow from the default branch.

Each diagnosis is set to stop at about $1 of API usage.

## Diagnose an Earlier Failure

1. Open the failed pipeline run and copy the number at the end of its URL.
2. Go to **Actions > Diagnose Pipeline Failure > Run workflow** and enter that number.
3. Open the finished run to read the diagnosis on its summary page.

## Safety Limits

* The AI job can only read files. It cannot run commands or change code.
* It has no access to AWS, minikube or the self-hosted runner.
* Failures from forks are ignored.
* It never merges or deploys anything.

## Limitations

* If the self-hosted runner is offline, the deploy job waits in the queue. The diagnosis does not start until the run fails.
* Suggested fixes are written by AI. Check them before applying them.

---

# Kubernetes Validation Commands

Check pods:

```bash
kubectl get pods
```

Check services:

```bash
kubectl get svc
```

Check deployment:

```bash
kubectl get deployments
```

Check rollout:

```bash
kubectl rollout status deployment/my-cicd-demo
```

---

# Accessing the Application

Port forward:

```bash
kubectl port-forward svc/my-cicd-demo-service 3000:3000
```

Open browser:

```text
http://localhost:3000
```

---

# Project Structure

```text
my-cicd-demo/
├── .github/
│   └── workflows/
│       ├── ci.yml
│       └── diagnose-failure.yml
│
├── k8s/
│   ├── deployment.yaml
│   └── service.yaml
│
├── app.js
├── package.json
├── Dockerfile
├── app.txt
└── README.md
```

---

# Technologies Used

| Technology        | Purpose                          |
| ----------------- | -------------------------------- |
| GitHub            | Source Code Management           |
| GitHub Actions    | CI/CD Automation                 |
| Node.js           | Application Runtime              |
| Docker            | Containerization                 |
| Trivy             | Container Vulnerability Scanning |
| Amazon ECR        | Private Image Registry           |
| Kubernetes        | Container Orchestration          |
| minikube          | Local Kubernetes Cluster         |
| kubectl           | Kubernetes Management            |
| Claude            | AI Diagnosis of Failed Runs      |

---

# DevSecOps Skills Demonstrated

This project demonstrates practical experience with:

* Git-based workflows
* CI/CD pipeline development
* GitHub Actions automation
* Docker image creation
* Container image versioning
* Trivy vulnerability scanning
* DevSecOps security integration
* Amazon ECR and IAM OIDC configuration
* Kubernetes deployments
* Kubernetes service management
* Secure registry authentication
* Automated rollout validation
* Infrastructure troubleshooting

---

# End-to-End Pipeline Summary

```text
Developer modifies application
            ↓
Git Commit
            ↓
Git Push
            ↓
GitHub Actions Triggered
            ↓
Checkout Source Code
            ↓
Run Smoke Test
            ↓
CodeQL Scan
            ↓
Build Docker Image
            ↓
Trivy Vulnerability Scan
            ↓
Authenticate to AWS
            ↓
Push Image to ECR
            ↓
Deploy to Kubernetes
            ↓
Verify Rollout
            ↓
Application Running Successfully
```

## Final Result

A fully automated DevSecOps pipeline where a simple `git push` performs:

* Automated testing
* Container image build
* Security scanning with Trivy
* Artifact storage in Amazon ECR
* Kubernetes deployment
* Rollout verification

with no manual deployment steps required.
