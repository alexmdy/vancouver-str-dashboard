DROP TABLE IF EXISTS units CASCADE;

CREATE TABLE units (
    id             BIGINT PRIMARY KEY,
    local_area     TEXT NOT NULL,
    segment        TEXT NOT NULL,
    bedrooms       INTEGER,
    latitude       DOUBLE PRECISION NOT NULL,
    longitude      DOUBLE PRECISION NOT NULL,
    adr_2027       NUMERIC NOT NULL,
    nights         INTEGER NOT NULL,
    rev_str        NUMERIC NOT NULL,
    mtr_rent       NUMERIC NOT NULL,
    rev_hybrid     NUMERIC NOT NULL,
    price          NUMERIC,
    capital        NUMERIC,
    vacancy_taxes  NUMERIC,
    noi_str        NUMERIC,
    noi_hybrid     NUMERIC,
    yield_str      NUMERIC,
    yield_hybrid   NUMERIC
);

DROP TABLE IF EXISTS comparables CASCADE;

CREATE TABLE comparables (
    id                         BIGINT PRIMARY KEY,
    local_area                 TEXT NOT NULL,
    segment                    TEXT NOT NULL,
    room_type                  TEXT NOT NULL,
    property_type              TEXT NOT NULL,
    bedrooms                   INTEGER,
    accommodates               INTEGER NOT NULL,
    latitude                   DOUBLE PRECISION NOT NULL,
    longitude                  DOUBLE PRECISION NOT NULL,
    price_num                  NUMERIC NOT NULL,
    availability_365           INTEGER NOT NULL,
    estimated_occupancy_l365d  INTEGER NOT NULL,
    review_scores_rating       NUMERIC NOT NULL,
    lic_cat                    TEXT NOT NULL
);

-- One row per local area AND segment (22 condo + 21 house = 43). Column order matches the CSV (segment is last).
DROP TABLE IF EXISTS area_costs CASCADE;

CREATE TABLE area_costs (
    local_area         TEXT NOT NULL,
    n_units            INTEGER NOT NULL,
    assessed_median    NUMERIC NOT NULL,
    assessed_p25       NUMERIC NOT NULL,
    assessed_p75       NUMERIC NOT NULL,
    gvr_adj            NUMERIC NOT NULL,
    price_est_mid2026  NUMERIC NOT NULL,
    segment            TEXT NOT NULL,
    PRIMARY KEY (local_area, segment)
);

DROP TABLE IF EXISTS seasonality CASCADE;

CREATE TABLE seasonality (
    month              INTEGER PRIMARY KEY CHECK (month BETWEEN 1 AND 12),
    night_share        NUMERIC NOT NULL,
    adr_index_vs_june  NUMERIC NOT NULL,
    revenue_share      NUMERIC NOT NULL
);

-- 10,000 simulated 2027s for the 12-condo plan. The CSV has no id, so Postgres numbers the rows.
DROP TABLE IF EXISTS sims CASCADE;

CREATE TABLE sims (
    sim_id   INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    noi      DOUBLE PRECISION NOT NULL,
    capital  DOUBLE PRECISION NOT NULL,
    yield    DOUBLE PRECISION NOT NULL
);

DROP TABLE IF EXISTS sensitivity CASCADE;

CREATE TABLE sensitivity (
    driver  TEXT PRIMARY KEY,
    low     NUMERIC NOT NULL,
    high    NUMERIC NOT NULL,
    base    NUMERIC NOT NULL
);
