import 'dotenv/config';

const defaultOrigins = [
  'http://localhost:3000',
  'http://localhost:8080',
  'http://localhost:5173',
];

export const config = {
  port: Number(process.env.PORT ?? 4000),
  databaseUrl: process.env.DATABASE_URL ?? '',
  corsOrigins: (process.env.CORS_ORIGIN ?? defaultOrigins.join(','))
    .split(',')
    .map((value) => value.trim())
    .filter(Boolean),
};

if (!config.databaseUrl) {
  throw new Error('DATABASE_URL is required. Copy backend/.env.example to backend/.env and fill it in.');
}

