# Wisecow – Docker, Kubernetes, CI/CD and TLS Deployment

A containerized Wisecow application deployed on Kubernetes with automated Docker image building and deployment through GitHub Actions. This project also includes TLS configuration using Traefik Ingress and two Bash-based monitoring scripts.

## Project Overview

Wisecow is a web application that displays random fortunes using the Fortune and Cowsay utilities.

This project demonstrates:

- Docker containerization.
- Kubernetes Deployment and Service.
- Traefik Ingress Controller.
- HTTPS/TLS configuration.
- GitHub Actions CI/CD automation.
- Bash system and application health monitoring.

## Architecture

```text
                  Developer
                      |
                      v
                 GitHub Repo
                      |
                      v
                GitHub Actions
                      |
              Build Docker Image
                      |
                      v
              GitHub Container
                  Registry
                      |
                      v
             Self-hosted Runner
                      |
                      v
             Kubernetes Cluster
                      |
                Traefik Ingress
                      |
                 HTTPS / TLS
                      |
                      v
                Wisecow Service
                      |
                ----------------
                |              |
              Pod 1          Pod 2
```

The build job runs on GitHub-hosted Ubuntu. The deployment job runs on a Windows self-hosted runner connected to Docker Desktop Kubernetes.

## Technology Stack

- Linux / Ubuntu 24.04
- Bash
- Python 3
- Docker
- Kubernetes
- kubectl
- Helm
- Traefik
- GitHub Actions
- GitHub Container Registry (GHCR)
- TLS / HTTPS

## Repository Structure

```text
wisecow/
│
├── .github/
│   └── workflows/
│       └── ci-cd.yaml
│
├── kubernetes/
│   ├── deployment.yaml
│   ├── service.yaml
│   └── ingress.yaml
│
├── scripts/
│   ├── system_health.sh
│   └── application_health.sh
│
├── Dockerfile
├── wisecow.sh
├── README.md
├── LICENSE
├── .gitignore
└── .gitattributes
```

TLS certificates and the local GitHub Actions runner configuration are intentionally excluded from Git.

## 1. Run the Application Locally

Install the required dependencies on Ubuntu:

```bash
sudo apt update
sudo apt install -y fortune-mod fortunes-min cowsay python3
```

Run:

```bash
chmod +x wisecow.sh
./wisecow.sh
```

The application listens on port `4499`.

## 2. Docker Build and Run

Build the Docker image:

```bash
docker build -t wisecow:latest .
```

Run the container:

```bash
docker run -d \
  --name wisecow \
  -p 4499:4499 \
  wisecow:latest
```

Test:

```bash
curl http://localhost:4499
```

View logs:

```bash
docker logs wisecow
```

Stop and remove:

```bash
docker stop wisecow
docker rm wisecow
```

## 3. Push Image to GitHub Container Registry

The CI workflow builds and pushes these image tags:

```text
ghcr.io/siddu-009/wisecow:latest
ghcr.io/siddu-009/wisecow:<commit-sha>
```

Pull the image:

```bash
docker pull ghcr.io/siddu-009/wisecow:latest
```

Run:

```bash
docker run -d -p 4499:4499 ghcr.io/siddu-009/wisecow:latest
```

## 4. Kubernetes Deployment

Docker Desktop Kubernetes is used as the local Kubernetes cluster.

Check the cluster:

```bash
kubectl get nodes
```

Deploy the application:

```bash
kubectl apply -f kubernetes/deployment.yaml
kubectl apply -f kubernetes/service.yaml
```

Verify:

```bash
kubectl get deployments
kubectl get pods -l app=wisecow
kubectl get services
```

The Deployment uses two replicas and configures CPU and memory requests and limits.

The Service exposes the application on port `4499` and uses NodePort `30080`.

For local testing, port-forward the Service:

```bash
kubectl port-forward service/wisecow-service 18081:4499
```

Open:

```text
http://localhost:18081
```

## 5. Install Traefik Ingress Controller

Add the Helm repository:

```bash
helm repo add traefik https://traefik.github.io/charts
helm repo update
```

Install Traefik:

```bash
helm upgrade --install traefik traefik/traefik \
  --namespace traefik \
  --create-namespace \
  --set service.spec.type=NodePort \
  --set ports.web.nodePort=30081 \
  --set ports.websecure.nodePort=30443 \
  --wait \
  --timeout 5m
```

Verify:

```bash
kubectl get pods -n traefik
kubectl get services -n traefik
kubectl get ingressclass
```

## 6. Configure TLS / HTTPS

For local assessment testing, a self-signed certificate is generated for:

```text
wisecow.local
```

The certificate and private key are stored locally and excluded from Git.

Create a Kubernetes TLS Secret:

```bash
kubectl create secret tls wisecow-tls \
  --cert=certs/wisecow-cert.pem \
  --key=certs/wisecow-key.pem
```

Apply the Ingress:

```bash
kubectl apply -f kubernetes/ingress.yaml
```

Verify:

```bash
kubectl get ingress
kubectl describe ingress wisecow-ingress
kubectl get secret wisecow-tls
```

For local HTTPS testing, forward Traefik's HTTPS port:

```bash
kubectl port-forward -n traefik svc/traefik 18443:443
```

In another terminal:

```bash
curl -k --resolve wisecow.local:18443:127.0.0.1 \
  https://wisecow.local:18443/
```

The expected response is HTTP `200 OK` with the Wisecow HTML output.

**TLS note:** This self-signed certificate is for local testing only. It is not a publicly trusted production certificate.

## 7. GitHub Actions CI/CD

Workflow file:

```text
.github/workflows/ci-cd.yaml
```

The pipeline has two jobs.

### Job 1 – Build and Push

- Runs on `ubuntu-latest`.
- Checks out the repository.
- Builds the Docker image.
- Authenticates to GHCR using `GITHUB_TOKEN`.
- Pushes `latest` and commit-SHA tags on pushes to `main`.
- Builds without pushing on pull requests.

### Job 2 – Deploy to Kubernetes

- Runs only after the build job succeeds.
- Runs only for pushes to the `main` branch.
- Uses a Windows self-hosted GitHub Actions runner.
- Updates the Kubernetes Deployment to the new commit-SHA image.
- Waits for rollout completion.
- Checks the running pods.

The self-hosted runner must be online and connected to the local Kubernetes cluster for deployment to work.

### Required GitHub Actions permissions

The workflow uses:

```yaml
permissions:
  contents: read
  packages: write
```

The repository should remain public for the assessment, and deployment must only execute for trusted pushes to `main`.

## 8. Bash Script – System Health Monitoring

File:

```text
scripts/system_health.sh
```

This script monitors:

- CPU usage.
- Memory usage.
- Disk usage.
- Top five processes by CPU consumption.

It prints an alert when CPU, memory, or disk usage reaches or exceeds 80%.

Run on Ubuntu:

```bash
chmod +x scripts/system_health.sh
bash scripts/system_health.sh
```

Run using Docker:

```bash
docker run --rm \
  -v "${PWD}/scripts:/scripts:ro" \
  ubuntu:24.04 \
  bash -lc "apt-get update -qq && apt-get install -y -qq procps && bash /scripts/system_health.sh"
```

## 9. Bash Script – Application Health Monitoring

File:

```text
scripts/application_health.sh
```

This script:

- Accepts an application URL.
- Checks application connectivity using curl.
- Applies connection and request timeouts.
- Displays the HTTP status code.
- Reports whether the application is UP or DOWN.
- Returns an appropriate exit code.

Run:

```bash
bash scripts/application_health.sh https://example.com
```

For the local Docker Desktop HTTPS setup, with Traefik port-forward active:

```bash
bash scripts/application_health.sh \
  https://host.docker.internal:18443 wisecow.local
```

The script uses `-k` for this local self-signed TLS test. Do not use certificate verification bypasses as a production security practice.

## 10. Useful Kubernetes Commands

```bash
kubectl get nodes
kubectl get pods -A
kubectl get deployments
kubectl get services
kubectl get ingress
kubectl describe deployment wisecow-deployment
kubectl logs -l app=wisecow
kubectl rollout status deployment/wisecow-deployment
kubectl rollout history deployment/wisecow-deployment
```

## Security Considerations

- TLS private keys and certificates are not committed to Git.
- GitHub Actions runner credentials and configuration are not committed.
- GHCR authentication uses the GitHub-provided token.
- Deployment runs only for trusted pushes to the main branch.
- The local self-signed certificate is not suitable for public production use.
- Production deployments should use a trusted certificate authority and appropriately secured Kubernetes infrastructure.

## Author

**Siddardha Maddula**

GitHub: https://github.com/Siddu-009

## Original Application

This project is based on the Wisecow application:

https://github.com/nyrahul/wisecow

The containerization, Kubernetes deployment, CI/CD workflow, TLS configuration, and monitoring scripts are part of this assessment implementation.
