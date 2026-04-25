import { Router } from 'express';
import { z } from 'zod';

import { query } from '../db.js';
import { HttpError, asyncHandler } from '../lib/http.js';

const router = Router();

const createPropertySchema = z.object({
  landlordId: z.number().int().positive(),
  title: z.string().min(1).max(150),
  description: z.string().optional().nullable(),
  houseNo: z.string().max(20).optional().nullable(),
  street: z.string().max(100).optional().nullable(),
  area: z.string().max(100).optional().nullable(),
  city: z.string().min(1).max(50),
  state: z.string().min(1).max(50),
  pinCode: z.string().min(4).max(10),
  countryCode: z.string().min(2).max(10).default('IN'),
  rentAmount: z.number().positive(),
  bedrooms: z.number().int().nonnegative().optional().nullable(),
  bathrooms: z.number().int().nonnegative().optional().nullable(),
  furnishingStatus: z.string().max(30).optional().nullable(),
  createdBy: z.number().int().positive().optional().nullable(),
});

const propertyStatusSchema = z.object({
  propertyStatus: z.enum(['pending', 'approved', 'rejected', 'inactive']),
  updatedBy: z.number().int().positive().optional().nullable(),
});

router.get(
  '/',
  asyncHandler(async (req, res) => {
    const city = typeof req.query.city === 'string' ? req.query.city : undefined;
    const status = typeof req.query.status === 'string' ? req.query.status : undefined;
    const landlordId = typeof req.query.landlordId === 'string' ? Number(req.query.landlordId) : undefined;

    const clauses: string[] = [];
    const params: unknown[] = [];

    if (city) {
      params.push(city);
      clauses.push(`p.city = $${params.length}`);
    }
    if (status) {
      params.push(status);
      clauses.push(`p.property_status = $${params.length}`);
    }
    if (landlordId) {
      params.push(landlordId);
      clauses.push(`p.landlord_id = $${params.length}`);
    }

    const whereClause = clauses.length > 0 ? `WHERE ${clauses.join(' AND ')}` : '';
    const result = await query(
      `SELECT
         p.*,
         u.first_name AS landlord_first_name,
         u.last_name AS landlord_last_name,
         u.email AS landlord_email,
         u.phone AS landlord_phone
       FROM t_mst_properties p
       JOIN t_mst_users u ON u.id = p.landlord_id
       ${whereClause}
       ORDER BY p.id DESC`,
      params,
    );

    res.json(result.rows);
  }),
);

router.post(
  '/',
  asyncHandler(async (req, res) => {
    const payload = createPropertySchema.parse(req.body);
    const result = await query(
      `INSERT INTO t_mst_properties (
         landlord_id, title, description, house_no, street, area, city, state, pin_code,
         country_code, rent_amount, bedrooms, bathrooms, furnishing_status, created_by, updated_by
       ) VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, $15, $15)
       RETURNING *`,
      [
        payload.landlordId,
        payload.title,
        payload.description ?? null,
        payload.houseNo ?? null,
        payload.street ?? null,
        payload.area ?? null,
        payload.city,
        payload.state,
        payload.pinCode,
        payload.countryCode,
        payload.rentAmount,
        payload.bedrooms ?? null,
        payload.bathrooms ?? null,
        payload.furnishingStatus ?? null,
        payload.createdBy ?? payload.landlordId,
      ],
    );

    res.status(201).json(result.rows[0]);
  }),
);

router.patch(
  '/:id/status',
  asyncHandler(async (req, res) => {
    const id = Number(req.params.id);
    const payload = propertyStatusSchema.parse(req.body);
    const result = await query(
      `UPDATE t_mst_properties
       SET property_status = $2, updated_by = $3
       WHERE id = $1
       RETURNING *`,
      [id, payload.propertyStatus, payload.updatedBy ?? null],
    );

    if (result.rowCount === 0) {
      throw new HttpError(404, 'Property not found');
    }

    res.json(result.rows[0]);
  }),
);

export default router;

