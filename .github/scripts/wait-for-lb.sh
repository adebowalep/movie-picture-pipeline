#!/usr/bin/env bash
# Usage: wait-for-lb.sh <service> [namespace]
# Prints http://<load-balancer-hostname> for a LoadBalancer Service once AWS assigns it.
set -euo pipefail

service="${1:?service name required}"
namespace="${2:-default}"

for ((i = 1; i <= 60; i++)); do
  host="$(kubectl get svc "$service" -n "$namespace" \
    -o jsonpath='{.status.loadBalancer.ingress[0].hostname}' 2>/dev/null || true)"
  if [[ -n "$host" ]]; then
    echo "http://${host}"
    exit 0
  fi
  echo "Waiting for a load balancer on service/${service} (${i}/60)" >&2
  sleep 10
done

echo "::error::service/${service} has no load balancer hostname. Is it deployed?" >&2
exit 1
