-- Lead Radar database schema (PostgreSQL / Supabase)
-- Run in the Supabase SQL Editor.

-- Subscribers (planned product layer)
CREATE TABLE IF NOT EXISTS tenants (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name            TEXT NOT NULL,
    email           TEXT NOT NULL UNIQUE,
    niche_tags      TEXT[] DEFAULT '{}',
    min_score       INT DEFAULT 70,
    plan            TEXT DEFAULT 'free',
    is_active       BOOLEAN DEFAULT true,
    created_at      TIMESTAMPTZ DEFAULT now()
);

-- Every ingested listing (deduplicated per source)
CREATE TABLE IF NOT EXISTS leads (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    source          TEXT NOT NULL,
    source_post_id  TEXT NOT NULL,
    title           TEXT NOT NULL,
    description     TEXT,
    url             TEXT,
    author          TEXT,
    posted_at       TIMESTAMPTZ NOT NULL,
    ingested_at     TIMESTAMPTZ DEFAULT now(),
    UNIQUE (source, source_post_id)
);

-- LLM scoring, kept separate so leads can be re-scored later
CREATE TABLE IF NOT EXISTS qualifications (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    lead_id         UUID NOT NULL REFERENCES leads(id) ON DELETE CASCADE,
    score           INT NOT NULL CHECK (score BETWEEN 0 AND 100),
    reason          TEXT,
    tags            TEXT[] DEFAULT '{}',
    model_used      TEXT,
    created_at      TIMESTAMPTZ DEFAULT now()
);

-- Which subscriber received which lead (planned)
CREATE TABLE IF NOT EXISTS deliveries (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id       UUID NOT NULL REFERENCES tenants(id),
    lead_id         UUID NOT NULL REFERENCES leads(id),
    channel         TEXT NOT NULL,
    status          TEXT DEFAULT 'sent',
    delivered_at    TIMESTAMPTZ DEFAULT now(),
    UNIQUE (tenant_id, lead_id, channel)
);

-- One row per workflow execution (observability and heartbeat)
CREATE TABLE IF NOT EXISTS runs (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    workflow_name   TEXT NOT NULL,
    status          TEXT NOT NULL,
    leads_ingested  INT DEFAULT 0,
    leads_qualified INT DEFAULT 0,
    error_message   TEXT,
    started_at      TIMESTAMPTZ NOT NULL,
    finished_at     TIMESTAMPTZ
);

-- Dead-letter table for failed items
CREATE TABLE IF NOT EXISTS failed_items (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    source          TEXT,
    raw_payload     JSONB,
    error_message   TEXT,
    failed_at       TIMESTAMPTZ DEFAULT now(),
    resolved        BOOLEAN DEFAULT false
);

CREATE INDEX IF NOT EXISTS idx_leads_posted_at ON leads(posted_at);
CREATE INDEX IF NOT EXISTS idx_qualifications_score ON qualifications(score);
CREATE INDEX IF NOT EXISTS idx_deliveries_tenant ON deliveries(tenant_id);