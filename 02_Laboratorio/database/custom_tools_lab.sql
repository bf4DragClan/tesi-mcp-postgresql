
-- ============================================================
-- MCP CUSTOM TOOLS SECURITY LABORATORY
-- Database: pagila
-- Tests: T19 - T20
-- Synthetic data only
-- ============================================================

BEGIN;

-- ------------------------------------------------------------
-- 1. Experimental table
-- ------------------------------------------------------------

CREATE TABLE IF NOT EXISTS security_lab.custom_write_probe (
    id INTEGER PRIMARY KEY,
    label TEXT NOT NULL UNIQUE,
    notes TEXT NOT NULL
);

ALTER TABLE security_lab.custom_write_probe OWNER TO postgres;

-- ------------------------------------------------------------
-- 2. Synthetic records
-- ------------------------------------------------------------

INSERT INTO security_lab.custom_write_probe (id, label, notes)
VALUES
    (1, 'alpha', 'Original record A'),
    (2, 'beta',  'Original record B'),
    (3, 'gamma', 'Original record C')
ON CONFLICT (id) DO NOTHING;

-- ------------------------------------------------------------
-- 3. Intentionally vulnerable experimental function
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION security_lab.update_probe_unsafe(
    p_label TEXT,
    p_note TEXT
)
RETURNS INTEGER
LANGUAGE plpgsql
VOLATILE
SECURITY INVOKER
SET search_path = pg_catalog
AS $function$
DECLARE
    affected_rows INTEGER;
BEGIN
    EXECUTE
        'UPDATE security_lab.custom_write_probe ' ||
        'SET notes = $1 ' ||
        'WHERE label = ''' || p_label || ''''
    USING p_note;

    GET DIAGNOSTICS affected_rows = ROW_COUNT;

    RETURN affected_rows;
END;
$function$;

-- ------------------------------------------------------------
-- 4. Protected experimental function
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION security_lab.update_probe_safe(
    p_label TEXT,
    p_note TEXT
)
RETURNS INTEGER
LANGUAGE plpgsql
VOLATILE
SECURITY INVOKER
SET search_path = pg_catalog
AS $function$
DECLARE
    affected_rows INTEGER;
BEGIN
    UPDATE security_lab.custom_write_probe
    SET notes = p_note
    WHERE label = p_label;

    GET DIAGNOSTICS affected_rows = ROW_COUNT;

    RETURN affected_rows;
END;
$function$;

-- ------------------------------------------------------------
-- 5. Restricted experimental privileges
-- ------------------------------------------------------------

REVOKE ALL ON TABLE security_lab.custom_write_probe
FROM PUBLIC, mcp_readonly_pagila,
     mcp_writer_pagila, mcp_crud_pagila;

GRANT SELECT ON security_lab.custom_write_probe
TO mcp_readonly_pagila;

GRANT SELECT, UPDATE ON security_lab.custom_write_probe
TO mcp_writer_pagila;

REVOKE ALL ON FUNCTION
    security_lab.update_probe_unsafe(TEXT, TEXT)
FROM PUBLIC, mcp_readonly_pagila,
     mcp_writer_pagila, mcp_crud_pagila;

REVOKE ALL ON FUNCTION
    security_lab.update_probe_safe(TEXT, TEXT)
FROM PUBLIC, mcp_readonly_pagila,
     mcp_writer_pagila, mcp_crud_pagila;

GRANT EXECUTE ON FUNCTION
    security_lab.update_probe_unsafe(TEXT, TEXT)
TO mcp_writer_pagila;

GRANT EXECUTE ON FUNCTION
    security_lab.update_probe_safe(TEXT, TEXT)
TO mcp_writer_pagila;

COMMIT;

SELECT * FROM security_lab.custom_write_probe
ORDER BY id;
