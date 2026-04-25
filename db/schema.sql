-- ============================================================
-- Lease Holder Verification / Rental App
-- PostgreSQL schema derived from product discussion
-- ============================================================

BEGIN;

CREATE OR REPLACE FUNCTION update_updated_time()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_time = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TABLE IF NOT EXISTS t_mst_users (
    id BIGSERIAL PRIMARY KEY,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50),
    email VARCHAR(100) NOT NULL UNIQUE,
    phone VARCHAR(20) NOT NULL UNIQUE,
    role VARCHAR(20) NOT NULL CHECK (role IN ('tenant', 'landlord')),
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_by BIGINT,
    created_time TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_by BIGINT,
    updated_time TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS t_mst_admins (
    id BIGSERIAL PRIMARY KEY,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50),
    email VARCHAR(100) NOT NULL UNIQUE,
    phone VARCHAR(20) NOT NULL UNIQUE,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_by BIGINT,
    created_time TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_by BIGINT,
    updated_time TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS t_mst_properties (
    id BIGSERIAL PRIMARY KEY,
    landlord_id BIGINT NOT NULL REFERENCES t_mst_users(id),
    title VARCHAR(150) NOT NULL,
    description TEXT,
    house_no VARCHAR(20),
    street VARCHAR(100),
    area VARCHAR(100),
    city VARCHAR(50) NOT NULL,
    state VARCHAR(50) NOT NULL,
    pin_code VARCHAR(10) NOT NULL,
    country_code VARCHAR(10) NOT NULL DEFAULT 'IN',
    rent_amount NUMERIC(12, 2) NOT NULL,
    bedrooms INT,
    bathrooms INT,
    furnishing_status VARCHAR(30),
    property_status VARCHAR(20) NOT NULL DEFAULT 'pending'
        CHECK (property_status IN ('pending', 'approved', 'rejected', 'inactive')),
    created_by BIGINT,
    created_time TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_by BIGINT,
    updated_time TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS t_tables_leases (
    id BIGSERIAL PRIMARY KEY,
    property_id BIGINT NOT NULL REFERENCES t_mst_properties(id),
    tenant_id BIGINT NOT NULL REFERENCES t_mst_users(id),
    start_date DATE,
    end_date DATE,
    rent_amount NUMERIC(12, 2) NOT NULL,
    lease_status VARCHAR(20) NOT NULL DEFAULT 'pending'
        CHECK (lease_status IN ('pending', 'active', 'ended', 'cancelled', 'rejected')),
    landlord_notes TEXT,
    created_by BIGINT,
    created_time TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_by BIGINT,
    updated_time TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS t_tables_income_verification (
    id BIGSERIAL PRIMARY KEY,
    user_id BIGINT NOT NULL REFERENCES t_mst_users(id),
    monthly_income NUMERIC(12, 2),
    employment_status VARCHAR(50),
    employer_name VARCHAR(120),
    verified BOOLEAN NOT NULL DEFAULT FALSE,
    verification_score INT,
    verification_status VARCHAR(20) NOT NULL DEFAULT 'pending'
        CHECK (verification_status IN ('pending', 'approved', 'rejected', 'changes_requested')),
    created_by BIGINT,
    created_time TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_by BIGINT,
    updated_time TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS t_tables_documents (
    id BIGSERIAL PRIMARY KEY,
    user_id BIGINT NOT NULL REFERENCES t_mst_users(id),
    property_id BIGINT REFERENCES t_mst_properties(id),
    lease_id BIGINT REFERENCES t_tables_leases(id),
    doc_type VARCHAR(50) NOT NULL,
    file_url TEXT NOT NULL,
    document_status VARCHAR(20) NOT NULL DEFAULT 'pending'
        CHECK (document_status IN ('pending', 'approved', 'rejected', 'changes_requested')),
    admin_notes TEXT,
    created_by BIGINT,
    created_time TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_by BIGINT,
    updated_time TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_t_mst_users_role
    ON t_mst_users(role);

CREATE INDEX IF NOT EXISTS idx_t_mst_properties_landlord
    ON t_mst_properties(landlord_id);

CREATE INDEX IF NOT EXISTS idx_t_mst_properties_status
    ON t_mst_properties(property_status);

CREATE INDEX IF NOT EXISTS idx_t_tables_leases_property
    ON t_tables_leases(property_id);

CREATE INDEX IF NOT EXISTS idx_t_tables_leases_tenant
    ON t_tables_leases(tenant_id);

CREATE INDEX IF NOT EXISTS idx_t_tables_income_verification_user
    ON t_tables_income_verification(user_id);

CREATE INDEX IF NOT EXISTS idx_t_tables_documents_user
    ON t_tables_documents(user_id);

CREATE INDEX IF NOT EXISTS idx_t_tables_documents_property
    ON t_tables_documents(property_id);

DROP TRIGGER IF EXISTS trg_t_mst_users_updated ON t_mst_users;
CREATE TRIGGER trg_t_mst_users_updated
BEFORE UPDATE ON t_mst_users
FOR EACH ROW
EXECUTE FUNCTION update_updated_time();

DROP TRIGGER IF EXISTS trg_t_mst_admins_updated ON t_mst_admins;
CREATE TRIGGER trg_t_mst_admins_updated
BEFORE UPDATE ON t_mst_admins
FOR EACH ROW
EXECUTE FUNCTION update_updated_time();

DROP TRIGGER IF EXISTS trg_t_mst_properties_updated ON t_mst_properties;
CREATE TRIGGER trg_t_mst_properties_updated
BEFORE UPDATE ON t_mst_properties
FOR EACH ROW
EXECUTE FUNCTION update_updated_time();

DROP TRIGGER IF EXISTS trg_t_tables_leases_updated ON t_tables_leases;
CREATE TRIGGER trg_t_tables_leases_updated
BEFORE UPDATE ON t_tables_leases
FOR EACH ROW
EXECUTE FUNCTION update_updated_time();

DROP TRIGGER IF EXISTS trg_t_tables_income_verification_updated ON t_tables_income_verification;
CREATE TRIGGER trg_t_tables_income_verification_updated
BEFORE UPDATE ON t_tables_income_verification
FOR EACH ROW
EXECUTE FUNCTION update_updated_time();

DROP TRIGGER IF EXISTS trg_t_tables_documents_updated ON t_tables_documents;
CREATE TRIGGER trg_t_tables_documents_updated
BEFORE UPDATE ON t_tables_documents
FOR EACH ROW
EXECUTE FUNCTION update_updated_time();

COMMIT;
