#!/usr/bin/env bash
set -euo pipefail

PROJECT_ID="${GCP_PROJECT_ID:-counter-06292026}"
REGION="${GCP_REGION:-us-central1}"
REPO="counter-repo"
IMAGE="orchestrator"
TAG="latest"
SERVICE="counter-orchestrator"

FULL_IMAGE="${REGION}-docker.pkg.dev/${PROJECT_ID}/${REPO}/${IMAGE}:${TAG}"

echo "=== Building Docker image ==="
docker build -t "${FULL_IMAGE}" .

echo "=== Pushing to Artifact Registry ==="
docker push "${FULL_IMAGE}"

echo "=== Deploying to Cloud Run ==="
gcloud run deploy "${SERVICE}" \
  --image "${FULL_IMAGE}" \
  --region "${REGION}" \
  --project "${PROJECT_ID}" \
  --platform managed \
  --allow-unauthenticated \
  --set-secrets="PINECONE_API_KEY=vector-db-api-key:latest" \
  --set-env-vars="COUNTER_MODE=demo,MODEL_NAME=gemini-2.5-flash,GCP_PROJECT_ID=${PROJECT_ID},GCP_REGION=${REGION}" \
  --memory 512Mi \
  --cpu 1 \
  --min-instances 0 \
  --max-instances 2 \
  --port 8080

echo ""
echo "=== Deployed ==="
gcloud run services describe "${SERVICE}" --region "${REGION}" --project "${PROJECT_ID}" --format="value(status.url)"
