IF DB_ID('hospital') IS NULL
    CREATE DATABASE hospital;
GO

USE hospital;
GO

-- 1. CDC a nivel de base de datos 
IF (SELECT is_cdc_enabled FROM sys.databases WHERE name = 'hospital') = 0
    EXEC sys.sp_cdc_enable_db;
GO

-- 2. Tabla de lecturas de sensores
IF OBJECT_ID('dbo.sensor_readings') IS NULL
    CREATE TABLE dbo.sensor_readings (
        reading_id        INT IDENTITY(1,1) PRIMARY KEY,
        paciente_id       INT      NOT NULL,
        reading_timestamp DATETIME NOT NULL,
        ecg_signal        FLOAT    NOT NULL,
        pulse_rate        INT      NOT NULL
    );
GO

-- 3. CDC sobre la tabla.
IF NOT EXISTS (
    SELECT 1 FROM cdc.change_tables ct
    JOIN sys.tables t ON ct.source_object_id = t.object_id
    WHERE t.name = 'sensor_readings'
)
    EXEC sys.sp_cdc_enable_table
        @source_schema = N'dbo',
        @source_name   = N'sensor_readings',
        @role_name     = NULL;
GO

-- 4. Datos simulados 
IF NOT EXISTS (SELECT 1 FROM dbo.sensor_readings)
    INSERT INTO dbo.sensor_readings (paciente_id, reading_timestamp, ecg_signal, pulse_rate)
    VALUES
    (101, GETDATE(), 0.85, 72),
    (102, GETDATE(), 0.90, 80),
    (103, GETDATE(), 0.78, 65),
    (104, GETDATE(), 0.88, 35),
    (105, GETDATE(), 0.92, 38),
    (106, GETDATE(), 0.95, 190),
    (107, GETDATE(), 0.87, 200);
GO

-- 5. Comprobación
SELECT COUNT(*) AS filas FROM dbo.sensor_readings;
SELECT name, is_tracked_by_cdc FROM sys.tables WHERE name = 'sensor_readings';
SELECT __$operation AS operacion, COUNT(*) AS cambios FROM cdc.dbo_sensor_readings_CT GROUP BY __$operation;
GO
