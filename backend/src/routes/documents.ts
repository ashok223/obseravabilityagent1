import { Router } from 'express';
import { z } from 'zod';

import { query } from '../db.js';
import { HttpError, asyncHandler } from '../lib/http.js';

const router = Router();

const createDocumentSchema = z.object({
  userId: z.number().int().positive(),
  propertyId: z.number().int().positive().optional().nullable(),
  leaseId: z.number().int().positive().optional().nullable(),
  docType: z.string().min(1).max(50),
  fileUrl: z.string().url(),
  createdBy: z.number().int().positive().optional().nullable(),
});

const updateDocumentSchema = z.object({
  documentStatus: z.enum(['pending', 'approved', 'rejected', 'changes_requested']),
  adminNotes: z.string().optional().nullable(),
  updatedBy: z.number().int().positive().optional().nullable(),
});

router.get(
  '/',
  asyncHandler(async (req, res) => {
    const userId = typeof req.query.userId === 'string' ? Number(req.query.userId) : undefined;
    const propertyId = typeof req.query.propertyId === 'string' ? Number(req.query.propertyId) : undefined;
    const leaseId = typeof req.query.leaseId === 'string' ? Number(req.query.leaseId) : undefined;
    const status = typeof req.query.status === 'string' ? req.query.status : undefined;

    const clauses: string[] = [];
    const params: unknown[] = [];

    if (userId) {
      params.push(userId);
      clauses.push(`d.user_id = $${params.length}`);
    }
    if (propertyId) {
      params.push(propertyId);
      clauses.push(`d.property_id = $${params.length}`);
    }
    if (leaseId) {
      params.push(leaseId);
      clauses.push(`d.lease_id = $${params.length}`);
    }
    if (status) {
      params.push(status);
      clauses.push(`d.document_status = $${params.length}`);
    }

    const whereClause = clauses.length > 0 ? `WHERE ${clauses.join(' AND ')}` : '';
    const result = await query(
      `SELECT
         d.*,
         u.first_name,
         u.last_name,
         p.title AS property_title
       FROM t_tables_documents d
       JOIN t_mst_users u ON u.id = d.user_id
       LEFT JOIN t_mst_properties p ON p.id = d.property_id
       ${whereClause}
       ORDER BY d.id DESC`,
      params,
    );
    res.json(result.rows);
  }),
);

router.post(
  '/',
  asyncHandler(async (req, res) => {
    const payload = createDocumentSchema.parse(req.body);
    const result = await query(
      `INSERT INTO t_tables_documents (
         user_id, property_id, lease_id, doc_type, file_url, created_by, updated_by
       ) VALUES ($1, $2, $3, $4, $5, $6, $6)
       RETURNING *`,
      [
        payload.userId,
        payload.propertyId ?? null,
        payload.leaseId ?? null,
        payload.docType,
        payload.fileUrl,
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
    const payload = updateDocumentSchema.parse(req.body);
    const result = await query(
      `UPDATE t_tables_documents
       SET document_status = $2, admin_notes = $3, updated_by = $4
       WHERE id = $1
       RETURNING *`,
      [id, payload.documentStatus, payload.adminNotes ?? null, payload.updatedBy ?? null],
    );

    if (result.rowCount === 0) {
      throw new HttpError(404, 'Document not found');
    }

    res.json(result.rows[0]);
  }),
);

export default router;

