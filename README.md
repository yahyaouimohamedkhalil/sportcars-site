# 🏁 Sport Cars Hub – CI/CD DevOps Lab

I built this project for my DevOps lab (TP DevOps – ISET Kasserine). It is a small **Sport Cars Hub** website made with **Node.js + Express**, which I use to practice a full CI/CD chain:

**GitHub → Jenkins → Docker registry → Kubernetes (minikube) → Prometheus / Grafana**

## What the app does

- Serves a dark, responsive website (`/public`) showing 6 sport cars (country, power, 0-100 km/h, top speed).
- `GET /health` → returns `OK` (used by the Kubernetes probes).
- `GET /metrics` → Prometheus metrics (`http_requests_total`, `http_request_duration_seconds` and the default Node.js metrics).
- Listens on `0.0.0.0:3000`.

## Architecture

```
 Developer ──git push──▶ GitHub ──▶ Jenkins pipeline
                                      │
      ┌───────────────┬───────────────┼────────────────┬──────────────────────┐
      ▼               ▼               ▼                ▼                      ▼
  Checkout        Tests (Jest)   Docker build     Docker push         Deploy to Kubernetes
                                 (BUILD_NUMBER    (local registry     (kubectl apply +
                                  + latest)       localhost:5000)     rollout status)
                                                                              │
                                                                              ▼
                                                      minikube: Deployment (2 replicas)
                                                      + Service NodePort 30080
                                                                              │
                                                                              ▼
                                                      Prometheus (ServiceMonitor) → Grafana
```

## Project structure

| Path | Role |
|---|---|
| `server.js` | Express server, `/health`, `/metrics` |
| `server.test.js` | 3 Jest + Supertest tests |
| `public/` | HTML + CSS of the website (no images, only CSS and emoji) |
| `Dockerfile` | `node:20-alpine` image, runs as the `node` user |
| `Jenkinsfile` | Checkout → Tests → Docker build → Docker push (local registry) → Deploy |
| `k8s/deployment.yaml` | Deployment (2 replicas, probes, resource limits, `API_KEY` from a Secret) + NodePort Service |
| `k8s/secret.yaml` | Secret template (placeholder value only) |
| `monitoring/servicemonitor.yaml` | Tells Prometheus to scrape `/metrics` |
| `jenkins/Dockerfile` | Jenkins LTS image with Node.js, Docker CLI and kubectl added |

## How to run it

### 1. Locally

```bash
npm install
npm test
npm start          # http://localhost:3000
```

### 2. With Docker

```bash
docker build -t sportcars-site .
docker run -d -p 3000:3000 --name sportcars sportcars-site
```

> On my machine port 3000 was already used by another program, so I ran the app with `PORT=3001 npm start` and `docker run -d -p 3001:3000 ...`. The app reads the `PORT` environment variable, so no code change was needed.

### 3. On Kubernetes (minikube)

```bash
minikube start --driver=docker
minikube image load sportcars-site:latest
kubectl create secret generic sportcars-secret --from-literal=API_KEY=<my-key>
kubectl apply -f k8s/deployment.yaml
kubectl get pods,svc
minikube service sportcars-service --url
```

### 4. Jenkins

```bash
docker build -t jenkins-devops ./jenkins
docker run -d --name jenkins -u root -p 8090:8080 -p 50000:50000 \
  -v jenkins_home:/var/jenkins_home \
  -v /var/run/docker.sock:/var/run/docker.sock \
  jenkins-devops
docker network connect minikube jenkins
```

Jenkins is then available on http://localhost:8090 (on my PC port 8080 was already taken by another service).

Credential I created in Jenkins:

- `kubeconfig` – *Secret file* (minikube kubeconfig with the server set to `https://192.168.49.2:8443`)

### Image registry

I push the images to a private registry that runs inside minikube (registry addon), so no external account is needed:

```bash
minikube addons enable registry
# expose it as localhost:5000 for the Docker daemon used by Jenkins
docker run -d --name registry-bridge --restart unless-stopped --network minikube -p 5000:5000 alpine/socat TCP-LISTEN:5000,fork,reuseaddr TCP:192.168.49.2:5000
```

The pods then pull `localhost:5000/sportcars-site:<build>` directly from the node.
To use Docker Hub instead, `REGISTRY` in the Jenkinsfile becomes the Docker Hub username and a `docker login` step with a *Username with password* credential is added before the push.

Then a **Pipeline** job using *Pipeline script from SCM* pointing to this repository (branch `main`).

### 5. Monitoring (bonus)

```bash
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm install monitoring prometheus-community/kube-prometheus-stack --namespace monitoring --create-namespace --set alertmanager.enabled=false --set nodeExporter.enabled=false --set prometheus.prometheusSpec.serviceMonitorSelectorNilUsesHelmValues=false
kubectl apply -f monitoring/servicemonitor.yaml
kubectl -n monitoring port-forward svc/monitoring-grafana 3002:80
```

In Grafana I query: `rate(http_requests_total[1m])`

## What I learned

- Writing a declarative Jenkins pipeline and using Jenkins credentials safely.
- Building small, non-root Docker images.
- Kubernetes Deployments, Services, Secrets, probes and resource limits.
- Exposing application metrics and visualising them with Prometheus and Grafana.

---
Mohammed Khalil Yahyaoui – ISET Kasserine
