-- EquipTrack | Member 4 (Alvar) | functions.sql | PostgreSQL
-- Run AFTER schema.sql (and sample_data.sql):
--   psql -v ON_ERROR_STOP=1 -d equiptrack_db -f functions.sql
--
-- TIMESTAMP AND ROUNDING RULES (both functions)
--   * Timestamps are converted to Philippine local time (Asia/Manila) and then
--     reduced to CALENDAR DATES before they are compared.
--   * Results are WHOLE DAYS. There is no fractional rounding: the answer is the
--     difference between two calendar dates, so 11:59 PM -> 12:01 AM next day = 1 day.
--   * Both functions return NULL when an input is NULL.
BEGIN;
SET LOCAL search_path TO equiptrack, pg_catalog, pg_temp;

-- fn_overdue_days(due, evaluation time) -> number of calendar days overdue, or 0
-- Not yet due, or due earlier today, gives 0. Due yesterday, evaluated today, gives 1.
CREATE OR REPLACE FUNCTION fn_overdue_days(
    p_due_at timestamptz,
    p_evaluated_at timestamptz DEFAULT now()
) RETURNS integer
LANGUAGE sql IMMUTABLE STRICT PARALLEL SAFE
AS $$
    SELECT GREATEST(
        (p_evaluated_at AT TIME ZONE 'Asia/Manila')::date
      - (p_due_at       AT TIME ZONE 'Asia/Manila')::date,
        0)
$$;

-- fn_borrowing_duration(release time, end time) -> elapsed calendar days
-- Use the return time for finished loans, or leave the default (now) for active loans.
-- A loan released and returned on the same Philippine date lasts 0 days.
CREATE OR REPLACE FUNCTION fn_borrowing_duration(
    p_released_at timestamptz,
    p_end_at timestamptz DEFAULT now()
) RETURNS integer
LANGUAGE plpgsql IMMUTABLE STRICT PARALLEL SAFE
AS $$
BEGIN
    IF p_end_at < p_released_at THEN
        RAISE EXCEPTION 'End time (%) is earlier than release time (%)', p_end_at, p_released_at
            USING ERRCODE = 'invalid_parameter_value';
    END IF;
    RETURN (p_end_at      AT TIME ZONE 'Asia/Manila')::date
         - (p_released_at AT TIME ZONE 'Asia/Manila')::date;
END
$$;

COMMENT ON FUNCTION fn_overdue_days(timestamptz, timestamptz) IS
 'Calendar days past due in Asia/Manila local dates; 0 when not overdue.';
COMMENT ON FUNCTION fn_borrowing_duration(timestamptz, timestamptz) IS
 'Elapsed whole calendar days between release and end in Asia/Manila local dates.';

-- Read-only calculations, so every role may run them.
REVOKE ALL ON FUNCTION fn_overdue_days(timestamptz, timestamptz),
                       fn_borrowing_duration(timestamptz, timestamptz) FROM PUBLIC;
-- Application EXECUTE grants are deferred to Member 5.

COMMIT;
