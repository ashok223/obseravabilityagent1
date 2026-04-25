import { readFile } from 'node:fs/promises';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

import { pool } from '../db.js';

async function main() {
  const currentDir = dirname(fileURLToPath(import.meta.url));
  const schemaPath = resolve(currentDir, '../../../db/schema.sql');
  const sql = await readFile(schemaPath, 'utf8');
  await pool.query(sql);
  console.log(`Applied schema from ${schemaPath}`);
  await pool.end();
}

void main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});

