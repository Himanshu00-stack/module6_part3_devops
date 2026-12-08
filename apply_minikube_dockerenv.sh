#!/usr/bin/env bash
# ============================================================
# Module 6 - Part 2: Portable Kubernetes automation
# Himanshu Agestya - COMP-4001 Developing in a DevOps Environment
#
# Deploys the banking microservices to a local minikube
# cluster: starts minikube, builds the images inside
# minikube's Docker daemon, verifies them, applies the
# manifests in k8s/, and waits for all 10 pods to be Ready.
#
# Portability: the manifests use only standard Kubernetes
# objects (Deployment, StatefulSet, Service, ConfigMap,
# Secret, HorizontalPodAutoscaler) with no vendor-specific
# constructs, so the same k8s/ folder applies unchanged to
# another cluster. Only the image-build step is minikube
# specific, and it is isolated in this script.
# ============================================================
set -euo pipefail
cd "$(dirname "$0")"
echo "==> [$(date '+%Y-%m-%d %H:%M:%S')] Working directory: $(pwd)"

# ------------------------------------------------------------
# Step 1: Validate prerequisites.
# ------------------------------------------------------------
echo "==> Checking prerequisites..."
for tool in docker kubectl minikube; do
  command -v "$tool" >/dev/null 2>&1 || { echo "ERROR: $tool is not installed."; exit 1; }
  echo "    $tool: found"
done
[ -d k8s ] || { echo "ERROR: k8s/ folder not found."; exit 1; }

# ------------------------------------------------------------
# Step 2: Start minikube (safe to re-run: if it is already
# running, minikube start simply confirms the state).
# ------------------------------------------------------------
echo "==> Starting minikube..."
minikube start --driver=docker
minikube status

# ------------------------------------------------------------
# Step 3: Point Docker at minikube's Docker daemon so the
# images are built inside the node and the pods can use
# them without a registry (imagePullPolicy: IfNotPresent).
# ------------------------------------------------------------
echo "==> Using minikube's Docker daemon..."
eval "$(minikube -p minikube docker-env)"

# ------------------------------------------------------------
# Step 4: Build the three application images.
# ------------------------------------------------------------
for name in backend transactions studentportfolio; do
  echo "==> Building ${name}:latest ..."
  docker build -t "${name}:latest" "./${name}"
done

# ------------------------------------------------------------
# Step 5: Verify the images exist inside the node.
# ------------------------------------------------------------
echo "==> Images inside minikube's Docker:"
docker images backend transactions studentportfolio nginx mongo
minikube ssh -- docker images | grep -E 'backend|transactions|studentportfolio' || true

# ------------------------------------------------------------
# Step 6: Validate then apply the manifests. kubectl apply
# is declarative and idempotent: re-running updates what
# changed and leaves the rest alone.
# ------------------------------------------------------------
echo "==> Validating manifests (dry run)..."
kubectl apply --dry-run=client -f k8s/ >/dev/null
echo "    manifests are valid."
echo "==> Applying manifests..."
kubectl apply -f k8s/

# ------------------------------------------------------------
# Step 7: Restart the deployments so they pick up the
# freshly built local images, then wait for every
# workload to become Ready (10 pods in total:
# backend 3 + transactions 2 + studentportfolio 2 +
# nginx 2 + mongo 1).
# ------------------------------------------------------------
echo "==> Restarting deployments to pick up local images..."
kubectl rollout restart deployment backend transactions studentportfolio nginx
for d in backend transactions studentportfolio nginx; do
  kubectl rollout status "deployment/${d}" --timeout=300s
done
kubectl rollout status statefulset/mongo --timeout=300s

# ------------------------------------------------------------
# Step 8: Show the final state.
# ------------------------------------------------------------
echo "==> Pods:"
kubectl get pods
echo "==> Services:"
kubectl get services
echo "==> Deployments:"
kubectl get deployments
echo "==> HorizontalPodAutoscalers:"
kubectl get hpa
echo "============================================================"
echo "Deployment complete at $(date '+%Y-%m-%d %H:%M:%S')"
echo "Open the application with:"
echo "  minikube service nginx"
echo "or directly at http://$(minikube ip):30080"
echo "============================================================"
