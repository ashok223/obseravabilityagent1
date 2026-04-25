import cors from 'cors';
import express from 'express';
import { ZodError } from 'zod';

import { config } from './config.js';
import { pool } from './db.js';
import { HttpError } from './lib/http.js';
import apiRouter from './routes/index.js';

export function createApp() {
  const app = express();

  app.use(
    cors({
      origin: config.corsOrigins,
    }),
  );
  app.use(express.json());

  app.get('/health', async (_req, res, next) => {
    try {
      await pool.query('SELECT 1');
      res.json({ ok: true });
    } catch (error) {
      next(error);
    }
  });

  app.use('/api', apiRouter);

  app.use((req, _res, next) => {
    next(new HttpError(404, `Route not found: ${req.method} ${req.originalUrl}`));
  });

  app.use((error: unknown, _req: express.Request, res: express.Response, _next: express.NextFunction) => {
    if (error instanceof ZodError) {
      return res.status(400).json({
        message: 'Validation failed',
        issues: error.issues,
      });
    }

    if (error instanceof HttpError) {
      return res.status(error.status).json({ message: error.message });
    }

    console.error(error);
    return res.status(500).json({ message: 'Internal server error' });
  });

  return app;
}

