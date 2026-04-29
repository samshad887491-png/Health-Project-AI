-- Health app database schema
-- Stores users, prescriptions, BMI history, and medicine reminders.

CREATE TABLE users (
    user_id            BIGSERIAL PRIMARY KEY,
    email              VARCHAR(255) NOT NULL UNIQUE,
    full_name          VARCHAR(120) NOT NULL,
    date_of_birth      DATE,
    sex                VARCHAR(20),
    created_at         TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at         TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE prescriptions (
    prescription_id    BIGSERIAL PRIMARY KEY,
    user_id            BIGINT NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,
    prescribed_by      VARCHAR(120),
    diagnosis          TEXT,
    prescribed_on      DATE NOT NULL,
    valid_until        DATE,
    notes              TEXT,
    created_at         TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at         TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE medicines (
    medicine_id        BIGSERIAL PRIMARY KEY,
    generic_name       VARCHAR(120) NOT NULL,
    brand_name         VARCHAR(120),
    strength           VARCHAR(50),
    form               VARCHAR(50),
    created_at         TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE prescription_items (
    prescription_item_id BIGSERIAL PRIMARY KEY,
    prescription_id      BIGINT NOT NULL REFERENCES prescriptions(prescription_id) ON DELETE CASCADE,
    medicine_id          BIGINT NOT NULL REFERENCES medicines(medicine_id),
    dosage_instructions  TEXT NOT NULL,
    frequency_per_day    SMALLINT,
    route                VARCHAR(50),
    duration_days        INTEGER,
    start_date           DATE,
    end_date             DATE,
    status               VARCHAR(20) NOT NULL DEFAULT 'active',
    created_at           TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CHECK (frequency_per_day IS NULL OR frequency_per_day > 0),
    CHECK (duration_days IS NULL OR duration_days > 0),
    CHECK (status IN ('active', 'paused', 'completed', 'stopped'))
);

CREATE TABLE bmi_history (
    bmi_entry_id        BIGSERIAL PRIMARY KEY,
    user_id             BIGINT NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,
    measured_at         TIMESTAMPTZ NOT NULL,
    weight_kg           NUMERIC(5,2) NOT NULL,
    height_cm           NUMERIC(5,2) NOT NULL,
    bmi_value           NUMERIC(5,2) GENERATED ALWAYS AS (
        ROUND((weight_kg / POWER(height_cm / 100.0, 2))::NUMERIC, 2)
    ) STORED,
    bmi_category        VARCHAR(30),
    source              VARCHAR(30) DEFAULT 'manual',
    notes               TEXT,
    CHECK (weight_kg > 0),
    CHECK (height_cm > 0)
);

CREATE TABLE medicine_reminders (
    reminder_id         BIGSERIAL PRIMARY KEY,
    user_id             BIGINT NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,
    prescription_item_id BIGINT REFERENCES prescription_items(prescription_item_id) ON DELETE SET NULL,
    medicine_id         BIGINT NOT NULL REFERENCES medicines(medicine_id),
    reminder_time       TIME NOT NULL,
    timezone            VARCHAR(50) NOT NULL DEFAULT 'UTC',
    days_of_week_mask   SMALLINT NOT NULL DEFAULT 127,
    starts_on           DATE NOT NULL DEFAULT CURRENT_DATE,
    ends_on             DATE,
    is_active           BOOLEAN NOT NULL DEFAULT TRUE,
    last_sent_at        TIMESTAMPTZ,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CHECK (days_of_week_mask BETWEEN 1 AND 127),
    CHECK (ends_on IS NULL OR ends_on >= starts_on)
);

CREATE INDEX idx_prescriptions_user ON prescriptions(user_id);
CREATE INDEX idx_prescription_items_prescription ON prescription_items(prescription_id);
CREATE INDEX idx_bmi_user_measured_at ON bmi_history(user_id, measured_at DESC);
CREATE INDEX idx_reminders_user_active_time ON medicine_reminders(user_id, is_active, reminder_time);

CREATE UNIQUE INDEX uq_medicines_name_strength_form ON medicines (generic_name, COALESCE(strength, ''), COALESCE(form, ''));
