ALTER TABLE clientes
    ALTER COLUMN empresa DROP NOT NULL;

ALTER TABLE clientes
    ADD CONSTRAINT ck_clientes_empresa_requerida
        CHECK (LOWER(BTRIM(ocupacion)) IN ('estudiante', 'desempleado') OR empresa IS NOT NULL);
