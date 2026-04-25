import { Router } from 'express';
import { z } from 'zod';

import { query } from '../db.js';
import { HttpError, asyncHandler } from '../lib/http.js';

const router = Router();

const createLeaseSchema = z.object({
  propertyId: z.number().int().positive(),
  tenantId: z.number().int().positive(),
  startDate: z.string().optional().nullable(),
  endDate: z.string().optional().nullable(),
  rentAmount: z.number().positive(),
  landlordNotes: z.string().optional().nullable(),
  createdBy: z.number().int().positive().optional().nullable(),
});

const updateLeaseStatusSchema = z.object({
  leaseStatus: z.enum(['pending', 'active', 'ended', 'cancelled', 'rejected']),
  updatedBy: z.number().int().positive().optional().nullable(),
  landlordNotes: z.string().optional().nullable(),
});

router.get(
  '/',
  asyncHandler(async (req, res) => {
    const tenantId = typeof req.query.tenantId === 'string' ? Number(req.query.tenantId) : undefined;
    const propertyId = typeof req.query.propertyId === 'string' ? Number(req.query.propertyId) : undefined;
    const landlordId = typeof req.query.landlordId === 'string' ? Number(req.query.landlordId) : undefined;

    const clauses: string[] = [];
    const params: unknown[] = [];

    if (tenantId) {
      params.push(tenantId);
      clauses.push(`l.tenant_id = $${params.length}`);
    }
    if (propertyId) {
      params.push(propertyId);
      clauses.push(`l.property_id = $${params.length}`);
    }
    if (landlordId) {
      params.push(landlordId);
      clauses.push(`p.landlord_id = $${params.length}`);
    }

    const whereClause = clauses.length > 0 ? `WHERE ${clauses.join(' AND ')}` : '';
    const result = await query(
      `SELECT
         l.*,
         p.title AS property_title,
         p.city AS property_city,
         p.state AS property_state,
         p.landlord_id,
         u.first_name AS tenant_first_name,
         u.last_name AS tenant_last_name
       FROM t_tables_leases l
       JOIN t_mst_properties p ON p.id = l.property_id
       JOIN t_mst_users u ON u.id = l.tenant_id
       ${whereClause}
       ORDER BY l.id DESC`,
      params,
    );
    res.json(result.rows);
  }),
);

router.post(
  '/',
  asyncHandler(async (req, res) => {
    const payload = createLeaseSchema.parse(req.body);
    const result = await query(
      `INSERT INTO t_tables_leases (
         property_id, tenant_id, start_date, end_date, rent_amount, landlord_notes, created_by, updated_by
       ) VALUES ($1, $2, $3, $4, $5, $6, $7, $7)
       RETURNING *`,
      [
        payload.propertyId,
        payload.tenantId,
        payload.startDate ?? null,
        payload.endDate ?? null,
        payload.rentAmount,
        payload.landlordNotes ?? null,
        payload.createdBy ?? payload.tenantId,
      ],
    );
    res.status(201).json(result.rows[0]);
  }),
);

router.patch(
  '/:id/status',
  asyncHandler(async (req, res) => {
    const id = Number(req.params.id);
    const payload = updateLeaseStatusSchema.parse(req.body);
    const result = await query(
      `UPDATE t_tables_leases
       SET lease_status = $2, landlord_notes = COALESCE($3, landlord_notes), updated_by = $4
       WHERE id = $1
       RETURNING *`,
      [id, payload.leaseStatus, payload.landlordNotes ?? null, payload.updatedBy ?? null],
    );

    if (result.rowCount === 0) {
      throw new HttpError(404, 'Lease not found');
    }

    res.json(result.rows[0]);
  }),
);

export default router;

