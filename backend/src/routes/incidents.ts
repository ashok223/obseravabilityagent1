import { Router } from 'express';

import {
  analyzeIncident,
  collectContributingFactors,
  incidentAnalysisInputSchema,
} from '../lib/incident-analysis.js';
import { asyncHandler } from '../lib/http.js';

const router = Router();

router.post(
  '/analyze',
  asyncHandler(async (req, res) => {
    const input = incidentAnalysisInputSchema.parse(req.body);
    const analysis = analyzeIncident(input);

    res.json({
      ...analysis,
      contributingFactors:
        analysis.contributingFactors.length > 0 ? analysis.contributingFactors : collectContributingFactors(analysis),
    });
  }),
);

export default router;
