import { z } from 'zod';

export const incidentAnalysisInputSchema = z.object({
  service: z.string().min(1).max(100),
  symptom: z.enum(['app_slowness', 'http_503', 'job_delay', 'rds_issue']),
  startedAt: z.string().datetime().optional(),
  app: z
    .object({
      p95LatencyMs: z.number().nonnegative().optional(),
      errorRatePct: z.number().min(0).max(100).optional(),
      http5xxRatePct: z.number().min(0).max(100).optional(),
      cpuPct: z.number().min(0).max(100).optional(),
      memoryPct: z.number().min(0).max(100).optional(),
      deployInLast60Min: z.boolean().optional(),
      podRestarts: z.number().int().nonnegative().optional(),
      saturationPct: z.number().min(0).max(100).optional(),
    })
    .default({}),
  db: z
    .object({
      connectionsPct: z.number().min(0).max(100).optional(),
      cpuPct: z.number().min(0).max(100).optional(),
      freeStoragePct: z.number().min(0).max(100).optional(),
      replicaLagSeconds: z.number().nonnegative().optional(),
      deadlocks: z.number().int().nonnegative().optional(),
      lockWaitMs: z.number().nonnegative().optional(),
      queryP95Ms: z.number().nonnegative().optional(),
      availabilityPct: z.number().min(0).max(100).optional(),
    })
    .default({}),
  infra: z
    .object({
      nodeCpuPct: z.number().min(0).max(100).optional(),
      nodeMemoryPct: z.number().min(0).max(100).optional(),
      networkErrorPct: z.number().min(0).max(100).optional(),
      diskUsagePct: z.number().min(0).max(100).optional(),
      loadBalancer5xxRatePct: z.number().min(0).max(100).optional(),
      autoscalingEvents: z.number().int().nonnegative().optional(),
    })
    .default({}),
  externalDependencies: z
    .array(
      z.object({
        name: z.string().min(1).max(100),
        errorRatePct: z.number().min(0).max(100).optional(),
        latencyP95Ms: z.number().nonnegative().optional(),
        timeoutRatePct: z.number().min(0).max(100).optional(),
        status: z.enum(['healthy', 'degraded', 'down']).optional(),
      }),
    )
    .default([]),
  jobs: z
    .object({
      queueDepth: z.number().int().nonnegative().optional(),
      oldestJobAgeSeconds: z.number().nonnegative().optional(),
      throughputPerMin: z.number().nonnegative().optional(),
      workerHealthyPct: z.number().min(0).max(100).optional(),
      retryRatePct: z.number().min(0).max(100).optional(),
    })
    .default({}),
});

export type IncidentAnalysisInput = z.infer<typeof incidentAnalysisInputSchema>;

export type IncidentCause = 'app' | 'db' | 'infra' | 'external_dependency';

export interface IncidentAnalysisResult {
  service: string;
  symptom: IncidentAnalysisInput['symptom'];
  likelyCause: IncidentCause;
  confidence: number;
  scores: Record<IncidentCause, number>;
  summary: string;
  evidence: string[];
  contributingFactors: string[];
  recommendedChecks: string[];
}

interface ScoredCause {
  score: number;
  evidence: string[];
  recommendedChecks: string[];
}

const CAUSES: IncidentCause[] = ['app', 'db', 'infra', 'external_dependency'];

function roundConfidence(value: number) {
  return Math.max(0.05, Math.min(0.99, Number(value.toFixed(2))));
}

function pushIfDefined(target: string[], condition: boolean, message: string) {
  if (condition) {
    target.push(message);
  }
}

function analyzeAppSignals(input: IncidentAnalysisInput): ScoredCause {
  const evidence: string[] = [];
  const recommendedChecks: string[] = [];
  let score = 0;

  const { app, symptom } = input;

  if ((app.p95LatencyMs ?? 0) >= 1500) {
    score += 20;
    evidence.push(`App p95 latency is elevated at ${app.p95LatencyMs} ms.`);
  }
  if ((app.errorRatePct ?? 0) >= 5) {
    score += 18;
    evidence.push(`App error rate is elevated at ${app.errorRatePct}%.`);
  }
  if ((app.http5xxRatePct ?? 0) >= 3) {
    score += 16;
    evidence.push(`App 5xx rate is elevated at ${app.http5xxRatePct}%.`);
  }
  if ((app.cpuPct ?? 0) >= 85) {
    score += 10;
    evidence.push(`App CPU is high at ${app.cpuPct}%.`);
  }
  if ((app.memoryPct ?? 0) >= 90) {
    score += 10;
    evidence.push(`App memory is high at ${app.memoryPct}%.`);
  }
  if ((app.podRestarts ?? 0) >= 3) {
    score += 12;
    evidence.push(`App pods restarted ${app.podRestarts} times.`);
  }
  if (app.deployInLast60Min) {
    score += 10;
    evidence.push('A recent deployment happened within the last 60 minutes.');
    recommendedChecks.push('Compare error and latency changes to the latest deployment and feature flags.');
  }
  if ((app.saturationPct ?? 0) >= 85) {
    score += 8;
    evidence.push(`App saturation is high at ${app.saturationPct}%.`);
  }
  if (symptom === 'http_503' && (app.http5xxRatePct ?? 0) >= 5) {
    score += 8;
  }
  if (symptom === 'job_delay' && (app.cpuPct ?? 0) >= 85) {
    score += 6;
  }

  recommendedChecks.push('Inspect recent application errors, timeouts, and thread or worker pool saturation.');
  recommendedChecks.push('Check whether slowness is isolated to one endpoint, queue consumer, or release version.');

  return { score, evidence, recommendedChecks };
}

function analyzeDbSignals(input: IncidentAnalysisInput): ScoredCause {
  const evidence: string[] = [];
  const recommendedChecks: string[] = [];
  let score = 0;

  const { db, jobs, symptom } = input;

  if ((db.queryP95Ms ?? 0) >= 800) {
    score += 20;
    evidence.push(`Database query p95 is elevated at ${db.queryP95Ms} ms.`);
  }
  if ((db.connectionsPct ?? 0) >= 85) {
    score += 16;
    evidence.push(`Database connections are high at ${db.connectionsPct}% of capacity.`);
  }
  if ((db.cpuPct ?? 0) >= 85) {
    score += 14;
    evidence.push(`Database CPU is high at ${db.cpuPct}%.`);
  }
  if ((db.lockWaitMs ?? 0) >= 500) {
    score += 18;
    evidence.push(`Database lock wait time is high at ${db.lockWaitMs} ms.`);
  }
  if ((db.deadlocks ?? 0) >= 1) {
    score += 18;
    evidence.push(`Database deadlocks detected: ${db.deadlocks}.`);
  }
  if ((db.replicaLagSeconds ?? 0) >= 30) {
    score += 12;
    evidence.push(`Replica lag is elevated at ${db.replicaLagSeconds} seconds.`);
  }
  if ((db.availabilityPct ?? 100) < 99.9) {
    score += 20;
    evidence.push(`Database availability has dropped to ${db.availabilityPct}%.`);
  }
  if ((db.freeStoragePct ?? 100) <= 10) {
    score += 16;
    evidence.push(`Database free storage is low at ${db.freeStoragePct}%.`);
  }
  if (symptom === 'rds_issue') {
    score += 10;
  }
  if (symptom === 'job_delay' && ((jobs.oldestJobAgeSeconds ?? 0) >= 300 || (jobs.queueDepth ?? 0) >= 100)) {
    score += 8;
  }

  recommendedChecks.push('Review top slow queries, lock contention, connection pool exhaustion, and recent schema changes.');
  recommendedChecks.push('Confirm RDS health events, failovers, storage headroom, and parameter group changes.');

  return { score, evidence, recommendedChecks };
}

function analyzeInfraSignals(input: IncidentAnalysisInput): ScoredCause {
  const evidence: string[] = [];
  const recommendedChecks: string[] = [];
  let score = 0;

  const { infra, app, symptom } = input;

  if ((infra.nodeCpuPct ?? 0) >= 85) {
    score += 14;
    evidence.push(`Node CPU is high at ${infra.nodeCpuPct}%.`);
  }
  if ((infra.nodeMemoryPct ?? 0) >= 90) {
    score += 14;
    evidence.push(`Node memory is high at ${infra.nodeMemoryPct}%.`);
  }
  if ((infra.networkErrorPct ?? 0) >= 2) {
    score += 20;
    evidence.push(`Infrastructure network error rate is elevated at ${infra.networkErrorPct}%.`);
  }
  if ((infra.diskUsagePct ?? 0) >= 90) {
    score += 12;
    evidence.push(`Infrastructure disk usage is high at ${infra.diskUsagePct}%.`);
  }
  if ((infra.loadBalancer5xxRatePct ?? 0) >= 3) {
    score += 18;
    evidence.push(`Load balancer 5xx rate is elevated at ${infra.loadBalancer5xxRatePct}%.`);
  }
  if ((infra.autoscalingEvents ?? 0) >= 3) {
    score += 8;
    evidence.push(`There have been ${infra.autoscalingEvents} recent autoscaling events.`);
  }
  if (symptom === 'http_503' && (infra.loadBalancer5xxRatePct ?? 0) >= 5) {
    score += 10;
  }
  if (symptom === 'app_slowness' && (infra.networkErrorPct ?? 0) >= 2 && (app.p95LatencyMs ?? 0) >= 1000) {
    score += 8;
  }

  recommendedChecks.push('Check node pressure, network path issues, load balancer target health, and autoscaling stability.');
  recommendedChecks.push('Verify whether failures are zonal, cluster-specific, or tied to recent infrastructure changes.');

  return { score, evidence, recommendedChecks };
}

function analyzeExternalSignals(input: IncidentAnalysisInput): ScoredCause {
  const evidence: string[] = [];
  const recommendedChecks: string[] = [];
  let score = 0;

  for (const dependency of input.externalDependencies) {
    if (dependency.status === 'down') {
      score += 24;
      evidence.push(`${dependency.name} is reported as down.`);
    } else if (dependency.status === 'degraded') {
      score += 16;
      evidence.push(`${dependency.name} is reported as degraded.`);
    }

    if ((dependency.errorRatePct ?? 0) >= 5) {
      score += 16;
      evidence.push(`${dependency.name} error rate is elevated at ${dependency.errorRatePct}%.`);
    }
    if ((dependency.timeoutRatePct ?? 0) >= 3) {
      score += 18;
      evidence.push(`${dependency.name} timeout rate is elevated at ${dependency.timeoutRatePct}%.`);
    }
    if ((dependency.latencyP95Ms ?? 0) >= 1500) {
      score += 12;
      evidence.push(`${dependency.name} latency p95 is elevated at ${dependency.latencyP95Ms} ms.`);
    }
  }

  if (input.symptom === 'http_503' && evidence.length > 0) {
    score += 6;
  }

  recommendedChecks.push('Inspect upstream dependency status pages, timeout trends, and circuit breaker or retry behavior.');
  recommendedChecks.push('Confirm whether errors disappear when the dependency is bypassed, cached, or stubbed.');

  return { score, evidence, recommendedChecks };
}

function buildSummary(likelyCause: IncidentCause, symptom: IncidentAnalysisInput['symptom'], evidence: string[]) {
  const lead =
    likelyCause === 'app'
      ? 'Application signals are the strongest match.'
      : likelyCause === 'db'
        ? 'Database signals are the strongest match.'
        : likelyCause === 'infra'
          ? 'Infrastructure signals are the strongest match.'
          : 'External dependency signals are the strongest match.';

  const symptomText = symptom.replaceAll('_', ' ');
  const evidenceText = evidence.slice(0, 2).join(' ');
  return `${lead} Based on the provided telemetry, this incident looks most like ${likelyCause.replaceAll('_', ' ')}-driven ${symptomText}.${evidenceText ? ` ${evidenceText}` : ''}`;
}

export function analyzeIncident(input: IncidentAnalysisInput): IncidentAnalysisResult {
  const scored = {
    app: analyzeAppSignals(input),
    db: analyzeDbSignals(input),
    infra: analyzeInfraSignals(input),
    external_dependency: analyzeExternalSignals(input),
  } satisfies Record<IncidentCause, ScoredCause>;

  const ranked = [...CAUSES].sort((left, right) => scored[right].score - scored[left].score);
  const likelyCause = ranked[0];
  const secondCause = ranked[1];

  const topScore = scored[likelyCause].score;
  const secondScore = scored[secondCause].score;
  const confidence = roundConfidence((topScore + 15) / Math.max(topScore + secondScore + 20, 30));

  const contributingCauseIds = ranked.filter(
    (cause) => cause !== likelyCause && scored[cause].score >= Math.max(12, topScore * 0.45),
  );
  const contributingFactors = contributingCauseIds.map((cause) => `${cause.replaceAll('_', ' ')} signals are also elevated.`);

  const evidence = scored[likelyCause].evidence.length > 0 ? scored[likelyCause].evidence : ['No strong direct evidence was provided; classification is based on weaker symptom correlations.'];

  const recommendedChecks = Array.from(
    new Set([
      ...scored[likelyCause].recommendedChecks,
      ...contributingCauseIds.flatMap((cause) => scored[cause].recommendedChecks),
    ]),
  ).slice(0, 5);

  return {
    service: input.service,
    symptom: input.symptom,
    likelyCause,
    confidence,
    scores: {
      app: scored.app.score,
      db: scored.db.score,
      infra: scored.infra.score,
      external_dependency: scored.external_dependency.score,
    },
    summary: buildSummary(likelyCause, input.symptom, evidence),
    evidence,
    contributingFactors,
    recommendedChecks,
  };
}

export function collectContributingFactors(result: IncidentAnalysisResult) {
  const factors: string[] = [];

  pushIfDefined(factors, result.scores.app >= 12, 'Application stress indicators are present.');
  pushIfDefined(factors, result.scores.db >= 12, 'Database stress indicators are present.');
  pushIfDefined(factors, result.scores.infra >= 12, 'Infrastructure stress indicators are present.');
  pushIfDefined(factors, result.scores.external_dependency >= 12, 'External dependency degradation is present.');

  return factors;
}
