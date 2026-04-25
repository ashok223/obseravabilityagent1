import { Router } from 'express';
import { z } from 'zod';

import { query } from '../db.js';
import { HttpError, asyncHandler } from '../lib/http.js';

const router = Router();

const createUserSchema = z.object({
  firstName: z.string().min(1).max(50),
  lastName: z.string().max(50).optional().nullable(),
  email: z.string().email(),
  phone: z.string().min(8).max(20),
  role: z.enum(['tenant', 'landlord']),
  createdBy: z.number().int().positive().optional().nullable(),
});

router.get(
  '/',
  asyncHandler(async (req, res) => {
    const role = typeof req.query.role === 'string' ? req.query.role : undefined;
    const active = typeof req.query.active === 'string' ? req.query.active : undefined;

    const clauses: string[] = [];
    const params: unknown[] = [];

    if (role) {
      params.push(role);
      clauses.push(`role = $${params.length}`);
    }

    if (active) {
      params.push(active === 'true');
      clauses.push(`is_active = $${params.length}`);
    }

    const whereClause = clauses.length > 0 ? `WHERE ${clauses.join(' AND ')}` : '';
    const result = await query(
      `SELECT id, first_name, last_name, email, phone, role, is_active, created_time, updated_time
       FROM t_mst_users
       ${whereClause}
       ORDER BY id DESC`,
      params,
    );

    res.json(result.rows);
  }),
);

router.post(
  '/',
  asyncHandler(async (req, res) => {
    const payload = createUserSchema.parse(req.body);
    const result = await query(
      `INSERT INTO t_mst_users (
         first_name, last_name, email, phone, role, created_by, updated_by
       ) VALUES ($1, $2, $3, $4, $5, $6, $6)
       RETURNING id, first_name, last_name, email, phone, role, is_active, created_time, updated_time`,
      [
        payload.firstName,
        payload.lastName ?? null,
        payload.email,
        payload.phone,
        payload.role,
        payload.createdBy ?? null,
      ],
    );

    res.status(201).json(result.rows[0]);
  }),
);

router.patch(
  '/:id/active',
  asyncHandler(async (req, res) => {
    const id = Number(req.params.id);
    const schema = z.object({
      isActive: z.boolean(),
      updatedBy: z.number().int().positive().optional().nullable(),
    });
    const payload = schema.parse(req.body);

    const result = await query(
      `UPDATE t_mst_users
       SET is_active = $2, updated_by = $3
       WHERE id = $1
       RETURNING id, first_name, last_name, email, phone, role, is_active, created_time, updated_time`,
      [id, payload.isActive, payload.updatedBy ?? null],
    );

    if (result.rowCount === 0) {
      throw new HttpError(404, 'User not found');
    }

    res.json(result.rows[0]);
  }),
);

export default router;

