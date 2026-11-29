-- Migración 005: la columna id de investments no es IDENTITY (error "Cannot insert the value NULL into column 'id'").
-- SQL Server no permite convertir una columna existente a IDENTITY, así que se recrea la tabla.
-- HACER BACKUP ANTES. Ejecutar en SSMS/Azure Data Studio contra la BD 'inversiones'.

-- 1) Diagnóstico: tablas cuyo id NO es identity (0 = sin identity)
SELECT t.name AS tabla, COLUMNPROPERTY(t.object_id, 'id', 'IsIdentity') AS es_identity
FROM sys.tables t
WHERE t.name IN ('tickers', 'investments', 'sales', 'dividends', 'price_histories', 'ticker_groups', 'notes', 'ticker_notes');

-- 2) Recrear investments con IDENTITY (repetir el patrón para otras tablas que den 0)
BEGIN TRAN;

SELECT * INTO investments_old FROM investments;

-- Elimina FKs que apunten a investments, si existieran (ninguna esperada)
DROP TABLE investments;

CREATE TABLE investments (
    id             BIGINT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    created_at     DATETIMEOFFSET NULL,
    updated_at     DATETIMEOFFSET NULL,
    deleted_at     DATETIMEOFFSET NULL,
    ticker_id      BIGINT NULL,
    purchase_date  DATETIMEOFFSET NULL,
    shares         FLOAT NULL,
    purchase_price FLOAT NULL,
    operation_cost FLOAT NULL,
    CONSTRAINT fk_investments_ticker FOREIGN KEY (ticker_id) REFERENCES tickers(id)
);
CREATE INDEX idx_investments_deleted_at ON investments(deleted_at);

SET IDENTITY_INSERT investments ON;
INSERT INTO investments (id, created_at, updated_at, deleted_at, ticker_id, purchase_date, shares, purchase_price, operation_cost)
SELECT id, created_at, updated_at, deleted_at, ticker_id, purchase_date, shares, purchase_price, operation_cost
FROM investments_old;
SET IDENTITY_INSERT investments OFF;

-- Verifica que los conteos coincidan antes de confirmar
SELECT (SELECT COUNT(*) FROM investments_old) AS antes, (SELECT COUNT(*) FROM investments) AS despues;

-- Si coinciden: COMMIT; DROP TABLE investments_old;  Si no: ROLLBACK;
COMMIT;
