import { Router } from 'express';
import { z } from 'zod';

import { query } from '../db.js';
import { HttpError, asyncHandler } from '../lib/http.js';

const router = Router();

const createVerificationSchema = z.object({
  userId: z.number().int().positive(),
  monthlyIncome: z.number().nonnegative().optional().nullable(),
  employmentStatus: z.string().max(50).optional().nullable(),
  employerName: z.string().max(120).optional().nullable(),
  verificationScore: z.number().int().nonnegative().max(100).optional().nullable(),
  createdBy: z.number().int().positive().optional().nullable(),
});

const updateVerificationSchema = z.object({
  verificationStatus: z.enum(['pending', 'approved', 'rejected', 'changes_requested']),
  verified: z.boolean().optional(),
  verificationScore: z.number().int().nonnegative().max(100).optional().nullable(),
  updatedBy: z.number().int().positive().optional().nullable(),
});

router.get(
  '/',
  asyncHandler(async (req, res) => {
    const userId = typeof req.query.userId === 'string' ? Number(req.query.userId) : undefined;
    const status = typeof req.query.status === 'string' ? req.query.status : undefined;

    const clauses: string[] = [];
    const params: unknown[] = [];

    if (userId) {
      params.push(userId);
      clauses.push(`v.user_id = $${params.length}`);
    }
    if (status) {
      params.push(status);
      clauses.push(`v.verification_status = $${params.length}`);
    }

    const whereClause = clauses.length > 0 ? `WHERE ${clauses.join(' AND ')}` : '';
    const result = await query(
      `SELECT
         v.*,
         u.first_name,
         u.last_name,
         u.email,
         u.phone
       FROM t_tables_income_verification v
       JOIN t_mst_users u ON u.id = v.user_id
       ${whereClause}
       ORDER BY v.id DESC`,
      params,
    );
    res.json(result.rows);
  }),
);

router.post(
  '/',
  asyncHandler(async (req, res) => {
    const payload = createVerificationSchema.parse(req.body);
    const result = await query(
      `INSERT INTO t_tables_income_verification (
         user_id, monthly_income, employment_status, employer_name, verification_score, created_by, updated_by
       ) VALUES ($1, $2, $3, $4, $5, $6, $6)
       RETURNING *`,
      [
        payload.userId,
        payload.monthlyIncome ?? null,
        payload.employmentStatus ?? null,
        payload.employerName ?? null,
        payload.verificationScore ?? null,
        payload.createdBy ?? payload.userId,
      ],
    );
    res.status(201).json(result.rows[0]);
  }),
);

router.patch(
  '/:id/status',
  asyncHandler(async (req, res) => {
    const id = Number(req.params.id);
    const payload = updateVerificationSchema.parse(req.body);
    const result = await query(
      `UPDATE t_tables_income_verification
       SET verification_status = $2,
           verified = COALESCE($3, verified),
           verification_score = COALESCE($4, verification_score),
           updated_by = $5
       WHERE id = $1
       RETURNING *`,
      [id, payload.verificationStatus, payload.verified, payload.verificationScore ?? null, payload.updatedBy ?? null],
    );

    if (result.rowCount === 0) {
      throw new HttpError(404, 'Verification record not found');
    }

    res.json(result.rows[0]);
  }),
);

export default router;

