DO $$ BEGIN
    CREATE TYPE "CaregiverRole" AS ENUM ('owner', 'family', 'admin');
EXCEPTION
    WHEN duplicate_object THEN null;
END $$;

DO $$ BEGIN
    CREATE TYPE "GlucoseTrend" AS ENUM (
        'rapidly_rising', 
        'rising', 
        'stable', 
        'falling', 
        'rapidly_falling', 
        'not_computable'
    );
EXCEPTION
    WHEN duplicate_object THEN null;
END $$;

DO $$ BEGIN
    CREATE TYPE "GlucoseSource" AS ENUM ('sensor', 'manual');
EXCEPTION
    WHEN duplicate_object THEN null;
END $$;

DO $$ BEGIN
    CREATE TYPE "FoodType" AS ENUM ('pellet', 'wet', 'homemade', 'mixed');
EXCEPTION
    WHEN duplicate_object THEN null;
END $$;

DO $$ BEGIN
    CREATE TYPE "MedFrequency" AS ENUM (
        'once_daily', 
        'twice_daily', 
        'three_times_daily', 
        'every_other_day', 
        'as_needed'
    );
EXCEPTION
    WHEN duplicate_object THEN null;
END $$;

DO $$ BEGIN
    CREATE TYPE "AlertResolution" AS ENUM ('dismissed', 'confirmed');
EXCEPTION
    WHEN duplicate_object THEN null;
END $$;


-- Tabla: PETS (Mascotas)
CREATE TABLE IF NOT EXISTS "pets" (
    "id" UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    "name" TEXT NOT NULL,
    "breed" TEXT NOT NULL,
    "weightKg" DOUBLE PRECISION NOT NULL,
    "dateOfBirth" TIMESTAMP(3) NOT NULL,
    "targetLow" INTEGER NOT NULL,
    "targetHigh" INTEGER NOT NULL,
    "abbottPatientId" TEXT,
    "librelinkEmail" TEXT,
    "librelinkPasswordEncrypted" TEXT,
    "librelinkPatientId" TEXT,
    "librelinkStatus" TEXT,
    "librelinkLastError" TEXT,
    "librelinkLastPollAt" TIMESTAMP(3),
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Tabla: CAREGIVERS (Cuidadores)
CREATE TABLE IF NOT EXISTS "caregivers" (
    "id" UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    "name" TEXT NOT NULL,
    "role" "CaregiverRole" NOT NULL DEFAULT 'family',
    "passwordHash" TEXT NOT NULL,
    "petId" UUID REFERENCES "pets"("id") ON DELETE SET NULL,
    "fcmToken" TEXT,
    "refreshTokenHash" TEXT,
    "refreshTokenExpiresAt" TIMESTAMP(3),
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Tabla: SENSORS (Sensores de glucosa)
CREATE TABLE IF NOT EXISTS "sensors" (
    "id" UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    "petId" UUID NOT NULL REFERENCES "pets"("id") ON DELETE CASCADE,
    "sensorModel" TEXT NOT NULL,
    "serialNumber" TEXT NOT NULL,
    "activatedAt" TIMESTAMP(3) NOT NULL,
    "expiresAt" TIMESTAMP(3) NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Tabla: GLUCOSE_READINGS (Mediciones de glucosa)
CREATE TABLE IF NOT EXISTS "glucose_readings" (
    "id" UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    "petId" UUID NOT NULL REFERENCES "pets"("id") ON DELETE CASCADE,
    "value" INTEGER NOT NULL,
    "unit" TEXT NOT NULL DEFAULT 'mg/dL',
    "trend" "GlucoseTrend" NOT NULL,
    "isHigh" BOOLEAN NOT NULL DEFAULT false,
    "isLow" BOOLEAN NOT NULL DEFAULT false,
    "source" "GlucoseSource" NOT NULL DEFAULT 'sensor',
    "recordedAt" TIMESTAMP(3) NOT NULL,
    "clientId" TEXT UNIQUE,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Tabla: INSULIN_RECORDS (Registros de insulina)
CREATE TABLE IF NOT EXISTS "insulin_records" (
    "id" UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    "petId" UUID NOT NULL REFERENCES "pets"("id") ON DELETE CASCADE,
    "caregiverId" UUID NOT NULL REFERENCES "caregivers"("id") ON DELETE CASCADE,
    "units" DOUBLE PRECISION NOT NULL,
    "insulinType" TEXT NOT NULL,
    "notes" TEXT,
    "administeredAt" TIMESTAMP(3) NOT NULL,
    "clientId" TEXT UNIQUE,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Tabla: FOOD_RECORDS (Registros de comida)
CREATE TABLE IF NOT EXISTS "food_records" (
    "id" UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    "petId" UUID NOT NULL REFERENCES "pets"("id") ON DELETE CASCADE,
    "caregiverId" UUID NOT NULL REFERENCES "caregivers"("id") ON DELETE CASCADE,
    "foodType" "FoodType" NOT NULL,
    "quantity" TEXT NOT NULL,
    "notes" TEXT,
    "fedAt" TIMESTAMP(3) NOT NULL,
    "clientId" TEXT UNIQUE,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Tabla: MEDICATIONS (Planes de medicación)
CREATE TABLE IF NOT EXISTS "medications" (
    "id" UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    "petId" UUID NOT NULL REFERENCES "pets"("id") ON DELETE CASCADE,
    "name" TEXT NOT NULL,
    "dose" TEXT NOT NULL,
    "frequency" "MedFrequency" NOT NULL,
    "scheduledTimes" TEXT[],
    "notifyMinutesBefore" INTEGER NOT NULL DEFAULT 0,
    "active" BOOLEAN NOT NULL DEFAULT true,
    "isStrict" BOOLEAN NOT NULL DEFAULT false,
    "startDate" TIMESTAMP(3) NOT NULL,
    "endDate" TIMESTAMP(3),
    "clientId" TEXT UNIQUE,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Tabla: MEDICATION_LOGS (Tomas efectivas de medicamentos)
CREATE TABLE IF NOT EXISTS "medication_logs" (
    "id" UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    "medicationId" UUID NOT NULL REFERENCES "medications"("id") ON DELETE CASCADE,
    "caregiverId" UUID NOT NULL REFERENCES "caregivers"("id") ON DELETE CASCADE,
    "medicationName" TEXT NOT NULL,
    "scheduledTime" TEXT NOT NULL,
    "givenAt" TIMESTAMP(3) NOT NULL,
    "clientId" TEXT UNIQUE,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Tabla: CRITICAL_ALERTS (Alertas de seguridad de sobredosis)
CREATE TABLE IF NOT EXISTS "critical_alerts" (
    "id" UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    "petId" UUID NOT NULL REFERENCES "pets"("id") ON DELETE CASCADE,
    "type" TEXT NOT NULL,
    "lastDoseId" UUID NOT NULL REFERENCES "insulin_records"("id") ON DELETE CASCADE,
    "attemptedUnits" DOUBLE PRECISION NOT NULL,
    "attemptedType" TEXT NOT NULL,
    "attemptedAt" TIMESTAMP(3) NOT NULL,
    "resolved" BOOLEAN NOT NULL DEFAULT false,
    "resolution" "AlertResolution",
    "resolvedAt" TIMESTAMP(3),
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP
);


CREATE OR REPLACE VIEW public.cant_comida_dia
AS SELECT date((("fedAt" AT TIME ZONE 'UTC'::text) AT TIME ZONE 'America/Santiago'::text)) AS fecha_dado,
    count(*) AS total
   FROM food_records
  GROUP BY (date((("fedAt" AT TIME ZONE 'UTC'::text) AT TIME ZONE 'America/Santiago'::text)));


-- public.cant_tipo_comida source

CREATE OR REPLACE VIEW public.cant_tipo_comida
AS SELECT "foodType" AS tipo_comida,
    count(*) AS total_por_tipo
   FROM food_records
  GROUP BY "foodType";


-- public.dosis_administrada_dia source

CREATE OR REPLACE VIEW public.dosis_administrada_dia
AS SELECT date((("administeredAt" AT TIME ZONE 'UTC'::text) AT TIME ZONE 'America/Santiago'::text)) AS fecha,
    count(*) AS cantidad_dosis
   FROM insulin_records
  GROUP BY (date((("administeredAt" AT TIME ZONE 'UTC'::text) AT TIME ZONE 'America/Santiago'::text)));


-- public.dosis_mas_utilizada source

CREATE OR REPLACE VIEW public.dosis_mas_utilizada
AS SELECT unidades,
    count(*) AS total
   FROM unidades_normalizadas
  GROUP BY unidades;


-- public.horario_dosis source

CREATE OR REPLACE VIEW public.horario_dosis
AS SELECT EXTRACT(hour FROM (("administeredAt" AT TIME ZONE 'UTC'::text) AT TIME ZONE 'America/Santiago'::text)) AS horario,
    count(*) AS cantidad_dosis
   FROM insulin_records
  GROUP BY (EXTRACT(hour FROM (("administeredAt" AT TIME ZONE 'UTC'::text) AT TIME ZONE 'America/Santiago'::text)));


-- public.horarios_hiperglucemias source

CREATE OR REPLACE VIEW public.horarios_hiperglucemias
AS SELECT EXTRACT(hour FROM (("recordedAt" AT TIME ZONE 'UTC'::text) AT TIME ZONE 'America/Santiago'::text)) AS horario,
    count(value) AS cantidad_hiperglucemias
   FROM glucose_readings
  WHERE "isHigh" = true
  GROUP BY (EXTRACT(hour FROM (("recordedAt" AT TIME ZONE 'UTC'::text) AT TIME ZONE 'America/Santiago'::text)));


-- public.porc_rango_objetivo source

CREATE OR REPLACE VIEW public.porc_rango_objetivo
AS SELECT trunc(count(*) FILTER (WHERE gr.value >= p."targetLow" AND gr.value <= p."targetHigh")::numeric / count(*)::numeric * 100::numeric, 0) AS porcentaje_dentro_rango,
    p."targetHigh" AS valor_maximo,
    p."targetLow" AS valor_minimo
   FROM glucose_readings gr
     JOIN pets p ON gr."petId" = p.id
  GROUP BY p."targetHigh", p."targetLow";


-- public.promedio_glucosa source

CREATE OR REPLACE VIEW public.promedio_glucosa
AS SELECT trunc(avg(value), 0) AS promedio_glucosa,
    min(value) AS valor_minimo,
    max(value) AS valor_maximo,
    percentile_cont(0.5::double precision) WITHIN GROUP (ORDER BY (value::double precision)) AS mediana
   FROM glucose_readings;


-- public.promedio_hora_glucosa source

CREATE OR REPLACE VIEW public.promedio_hora_glucosa
AS SELECT date((("recordedAt" AT TIME ZONE 'UTC'::text) AT TIME ZONE 'America/Santiago'::text)) AS fecha,
    trunc(avg(value), 0) AS valor_promedio_dia
   FROM glucose_readings
  GROUP BY (date((("recordedAt" AT TIME ZONE 'UTC'::text) AT TIME ZONE 'America/Santiago'::text)));


-- public.unidades_normalizadas source

CREATE OR REPLACE VIEW public.unidades_normalizadas
AS SELECT
        CASE
            WHEN units < 1.0::double precision THEN round((units * 10::double precision)::numeric, 1)::double precision
            ELSE units
        END AS unidades,
    "insulinType" AS tipo_insulina,
    (("administeredAt" AT TIME ZONE 'UTC'::text) AT TIME ZONE 'America/Santiago'::text) AS horario_administrado
   FROM insulin_records;