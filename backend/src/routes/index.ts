import { Router } from 'express';

import adminsRouter from './admins.js';
import documentsRouter from './documents.js';
import incidentsRouter from './incidents.js';
import leasesRouter from './leases.js';
import propertiesRouter from './properties.js';
import usersRouter from './users.js';
import verificationsRouter from './verifications.js';

const router = Router();

router.use('/admins', adminsRouter);
router.use('/users', usersRouter);
router.use('/properties', propertiesRouter);
router.use('/leases', leasesRouter);
router.use('/verifications', verificationsRouter);
router.use('/documents', documentsRouter);
router.use('/incidents', incidentsRouter);

export default router;
