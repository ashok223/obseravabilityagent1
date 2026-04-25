import { Router } from 'express';
import { z } from 'zod';

import { query } from '../db.js';
import { HttpError, asyncHandler } from '../lib/http.js';

const router = Router();

const createAdminSchema = z.object({
  firstName: z.string().min(1).max(50),
  lastName: z.string().max(50).optional().nullable(),
  email: z.string().email(),
  phone: z.string().min(8).max(20),
  createdBy: z.number().int().positive().optional().nullable(),
});

router.get(
  '/',
  asyncHandler(async (_req, res) => {
    const result = await query(
      `SELECT id, first_name, last_name, email, phone, is_active, created_time, updated_time
       FROM t_mst_admins
       ORDER BY id DESC`,
    );
    res.json(result.rows);
  }),
);

router.post(
  '/',
  asyncHandler(async (req, res) => {
    const payload = createAdminSchema.parse(req.body);
    const result = await query(
      `INSERT INTO t_mst_admins (
         first_name, last_name, email, phone, created_by, updated_by
       ) VALUES ($1, $2, $3, $4, $5, $5)
       RETURNING id, first_name, last_name, email, phone, is_active, created_time, updated_time`,
      [payload.firstName, payload.lastName ?? null, payload.email, payload.phone, payload.createdBy ?? null],
    );
    res.status(201).json(result.rows[0]);
  }),
);

router.patch(
  '/:id/active',
  asyncHandler(async (req, res) => {
    const id = Number(req.params.id);
    const payload = z
      .object({
        isActive: z.boolean(),
        updatedBy: z.number().int().positive().optional().nullable(),
      })
      .parse(req.body);

    const result = await query(
      `UPDATE t_mst_admins
       SET is_active = $2, updated_by = $3
       WHERE id = $1
       RETURNING id, first_name, last_name, email, phone, is_active, created_time, updated_time`,
      [id, payload.isActive, payload.updatedBy ?? null],
    );

    if (result.rowCount === 0) {
      throw new HttpError(404, 'Admin not found');
    }

    res.json(result.rows[0]);
  }),
);

export default router;

