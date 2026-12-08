#!/usr/bin/env bash
# Push the first image so the ECS service can start, before CI takes over.
# Usage: scripts/push-bootstrap-image.sh <path-to-app-repo> [env-dir]
set -euo pipefail

APP_DIR="${1:?path to the application repository (with a Dockerfile)}"
ENV_DIR="${2:-envs/dev}"

REPO_URL="$(terraform -chdir="$ENV_DIR" output -raw ecr_repository_url)"
REGION="$(cut -d. -f4 <<<"$REPO_URL")"
REGISTRY="${REPO_URL%%/*}"

aws ecr get-login-password --region "$REGION" | docker login --username AWS --password-stdin "$REGISTRY"
docker build --platform linux/amd64 -t "$REPO_URL:bootstrap" "$APP_DIR"
docker push "$REPO_URL:bootstrap"
echo "Pushed $REPO_URL:bootstrap"
