# Lease Holder Verification

Flutter app for landlords and tenants to manage lease holder verification across Android, iOS, and web, backed by Firebase-style services.

## What is included

- Flutter app source under `lib/`
- Firebase security rules in `firestore.rules` and `storage.rules`
- Cloud Functions stubs in `functions/`
- Widget and domain tests in `test/`
- PostgreSQL schema based on the latest product discussion in `db/schema.sql`
- Product notes and flow summary in `docs/product-spec.md`
- TypeScript + Express PostgreSQL backend scaffold in `backend/`

## Local bootstrap

1. Install Flutter and Dart.
2. Run `flutter create .` to generate the native platform folders for Android, iOS, web, macOS, Linux, and Windows.
3. Run `flutter pub get`.
4. Configure Firebase for each target and replace placeholder values in `lib/firebase_options.dart`.
5. In `functions/`, install dependencies and deploy functions/rules with Firebase tooling.
6. Run `flutter test`, then launch with `flutter run -d chrome` or a mobile simulator/device.

## Backend API

A PostgreSQL-backed API scaffold now lives in `backend/`.

Suggested setup:

1. Install Node.js 20+ and npm.
2. Copy `backend/.env.example` to `backend/.env`.
3. Set `DATABASE_URL` to your PostgreSQL database.
4. Run:

```bash
cd backend
npm install
npm run bootstrap:schema
npm run dev
```

Available routes include:

- `GET /health`
- `POST /api/users`
- `GET /api/users`
- `POST /api/admins`
- `POST /api/properties`
- `PATCH /api/properties/:id/status`
- `POST /api/leases`
- `PATCH /api/leases/:id/status`
- `POST /api/verifications`
- `PATCH /api/verifications/:id/status`
- `POST /api/documents`
- `PATCH /api/documents/:id/status`
- `POST /api/incidents/analyze`

### Incident triage agent

The backend now includes a rule-based triage endpoint for incidents like app slowness, `503`s, job delays, and RDS issues.

Send telemetry signals to:

```bash
POST /api/incidents/analyze
Content-Type: application/json
```

Example payload:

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

Example response fields:

- `likelyCause`: `app`, `db`, `infra`, or `external_dependency`
- `confidence`: normalized confidence score
- `scores`: category scores used for ranking
- `evidence`: strongest supporting signals
- `contributingFactors`: secondary signals that may also matter
- `recommendedChecks`: high-signal next debugging steps

## Database

The latest relational schema discussed for the product lives in `db/schema.sql`.

To apply it to PostgreSQL:

```sql
\i db/schema.sql
```

Or in DBeaver, open the file and execute the script against your target database.

## Current State

The Flutter app currently runs with local demo state and Firebase-oriented scaffolding. The backend scaffold is now present, but the Flutter app is not yet wired to those REST endpoints.

## Product scope

- Landlord and tenant role-based experiences
- Manual document review workflow
- Audit events for sensitive actions
- Firebase-backed auth, storage, data, and callable function integration points
