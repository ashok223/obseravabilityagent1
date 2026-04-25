# Product Spec

## App Idea

Cross-platform rental marketplace and lease-holder verification app for:

- Landlords who register themselves, post properties, and manage lease requests
- Tenants who register themselves, browse approved properties, apply, and upload income/identity documents
- Admins who validate property listings and tenant documents after submission

## Core Workflow

1. Landlord registers and can sign in immediately.
2. Landlord posts a property into `t_mst_properties` with `property_status = 'pending'`.
3. Admin reviews the listing and changes it to `approved` or `rejected`.
4. Tenant registers and can sign in immediately.
5. Tenant browses only approved properties.
6. Tenant applies to a property, creating a row in `t_tables_leases`.
7. Tenant uploads verification documents and income details.
8. Admin validates documents and income verification.
9. Landlord reviews the tenant’s application and final lease status.

## Database Model

- `t_mst_users`: landlords and tenants only
- `t_mst_admins`: admins kept separate from users
- `t_mst_properties`: landlord-owned property listings with Indian-style address fields
- `t_tables_leases`: tenant applications and lease lifecycle
- `t_tables_income_verification`: tenant income verification records
- `t_tables_documents`: uploaded documents with admin validation status

## Audit Rules

All tables include:

- `created_by`
- `created_time`
- `updated_by`
- `updated_time`

`updated_time` is maintained automatically through PostgreSQL triggers.

## Important Note For This Repo

The current app scaffold in this repository is still a Flutter demo with Firebase-oriented placeholders and in-memory sample data. The PostgreSQL schema in [schema.sql](/Users/ashokmanavarthi/Documents/New%20project/db/schema.sql) is the new source of truth for backend design, but the app is not yet wired to a PostgreSQL-backed API.
