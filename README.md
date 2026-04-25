# Observability Agent

An incident triage agent for customer-facing outages and performance problems.

This project analyzes signals around:

- app slowness
- HTTP `503` errors
- job delays
- RDS and database issues

It returns a likely cause classification:

- `app`
- `db`
- `infra`
- `external_dependency`

along with confidence, evidence, contributing factors, and recommended next checks.

## What It Does

The backend exposes a rule-based incident analysis endpoint:

- `POST /api/incidents/analyze`

You send telemetry signals from your systems, and the agent ranks the most likely source of the issue using application, database, infrastructure, job, and external dependency health indicators.

## Stack

- TypeScript
- Node.js
- Express
- Zod
- PostgreSQL-ready backend scaffold

The repository also still contains an older Flutter/Firebase scaffold from earlier work, but the incident triage agent currently lives in `backend/`.

## Quick Start

1. Install Node.js 20+ and npm.
2. Copy `backend/.env.example` to `backend/.env`.
3. Set `DATABASE_URL` in `backend/.env`.
4. Start the backend:

```bash
cd backend
npm install
npm run dev
```

The API will start on `http://localhost:4000` by default.

## Main Endpoints

- `GET /health`
- `POST /api/incidents/analyze`

## Example Request

```json
{
  "service": "payments-api",
  "symptom": "http_503",
  "app": {
    "p95LatencyMs": 1800,
    "http5xxRatePct": 7.2,
    "cpuPct": 89,
    "deployInLast60Min": true
  },
  "db": {
    "queryP95Ms": 120,
    "connectionsPct": 44
  },
  "infra": {
    "loadBalancer5xxRatePct": 1.1,
    "networkErrorPct": 0.2
  },
  "externalDependencies": [
    {
      "name": "Stripe",
      "status": "healthy",
      "errorRatePct": 0.3
    }
  ],
  "jobs": {
    "queueDepth": 12,
    "workerHealthyPct": 100
  }
}
```

## Example Response Shape

```json
{
  "service": "payments-api",
  "symptom": "http_503",
  "likelyCause": "app",
  "confidence": 0.71,
  "scores": {
    "app": 64,
    "db": 0,
    "infra": 0,
    "external_dependency": 0
  },
  "summary": "Application signals are the strongest match.",
  "evidence": [
    "App p95 latency is elevated at 1800 ms.",
    "App 5xx rate is elevated at 7.2%."
  ],
  "contributingFactors": [],
  "recommendedChecks": [
    "Compare error and latency changes to the latest deployment and feature flags.",
    "Inspect recent application errors, timeouts, and thread or worker pool saturation."
  ]
}
```

## Input Signals Supported

- App latency, error rate, 5xx rate, CPU, memory, saturation, recent deploys, pod restarts
- DB connection pressure, CPU, lock wait, deadlocks, replica lag, query latency, availability, storage
- Infra node CPU, memory, load balancer 5xx rate, network error rate, autoscaling churn, disk usage
- External dependency health, timeouts, latency, error rate
- Job queue depth, oldest job age, throughput, retry rate, worker health

## Development

Useful backend commands:

```bash
cd backend
npm run check
npm run build
npm run dev
```

## Deployment

The simplest deployment path for the current codebase is to deploy the `backend/` folder as a Node web service.

Recommended service settings:

- Root directory: `backend`
- Build command: `npm install && npm run build`
- Start command: `npm start`
- Required env vars: `PORT`, `DATABASE_URL`, `CORS_ORIGIN`

Recommended first host:

- Render for a simple GitHub-connected web service deployment

## Repo Notes

- The incident analysis engine is in [backend/src/lib/incident-analysis.ts](/Users/ashokmanavarthi/Documents/New%20project/backend/src/lib/incident-analysis.ts).
- The API route is in [backend/src/routes/incidents.ts](/Users/ashokmanavarthi/Documents/New%20project/backend/src/routes/incidents.ts).
- Local secrets stay out of git through [/.gitignore](/Users/ashokmanavarthi/Documents/New%20project/.gitignore).

## Next Steps

- Connect the endpoint to real telemetry sources such as logs, traces, queue metrics, and RDS metrics
- Add incident history and feedback loops to improve classification quality
- Add an LLM layer on top for natural-language summaries if needed
