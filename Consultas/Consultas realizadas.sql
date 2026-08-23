-- ¿Cuál es el nivel promedio de glucosa?
create or replace view promedio_glucosa as
SELECT TRUNC(AVG(value),0) AS promedio_glucosa,
       MIN(value) as valor_minimo,
       MAX(value) as valor_maximo,
       PERCENTILE_CONT(0.5) within group (order by value) as Mediana
FROM glucose_readings;

-- ¿Qué % de mediciones está dentro del rango objetivo?
create or replace view porc_rango_objetivo as
select TRUNC((COUNT(*) filter(where gr.value between p."targetLow" and p."targetHigh")::numeric / count(*)) * 100,0) as Porcentaje_dentro_rango,
	   p."targetHigh" as valor_maximo,
	   p."targetLow" as valor_minimo
from glucose_readings gr
join pets p
	on gr."petId" = p.id
group by p."targetHigh", p."targetLow";



--¿En qué horarios se concentran las hiperglucemias?
CREATE OR REPLACE VIEW horarios_hiperglucemias AS
SELECT
    EXTRACT(
        HOUR FROM (
            "recordedAt"
            AT TIME ZONE 'UTC'
            AT TIME ZONE 'America/Santiago'
        )
    ) AS horario,

    COUNT("value") AS cantidad_hiperglucemias

FROM glucose_readings

WHERE "isHigh" = true
GROUP BY
    EXTRACT(
        HOUR FROM (
            "recordedAt"
            AT TIME ZONE 'UTC'
            AT TIME ZONE 'America/Santiago'
        )
    );


-- ¿Cómo varía el promedio diario de glucosa durante el período registrado?
CREATE OR REPLACE VIEW promedio_hora_glucosa AS
SELECT
    DATE(
        "recordedAt"
        AT TIME ZONE 'UTC'
        AT TIME ZONE 'America/Santiago'
    ) AS fecha,

    TRUNC(AVG(value), 0) AS valor_promedio_dia

FROM glucose_readings
GROUP BY
    DATE(
        "recordedAt"
        AT TIME ZONE 'UTC'
        AT TIME ZONE 'America/Santiago'
    );

-- ¿Cuál es la dosis de insulina más utilizada?

CREATE OR REPLACE VIEW unidades_normalizadas AS
SELECT
    CASE
        WHEN units < 1.0
            THEN ROUND((units * 10)::numeric, 1)
        ELSE units
    END AS unidades,
    "insulinType" AS tipo_insulina,
    "administeredAt"
        AT TIME ZONE 'UTC'
        AT TIME ZONE 'America/Santiago'
        AS horario_administrado
FROM insulin_records;

create or replace view dosis_mas_utilizada as
select unidades,
	   count(*) as total
from unidades_normalizadas
group by unidades;

-- ¿Cuántas dosis de insulina se administraron por día?
CREATE OR REPLACE VIEW dosis_administrada_dia AS
SELECT
    DATE(
        "administeredAt"
        AT TIME ZONE 'UTC'
        AT TIME ZONE 'America/Santiago'
    ) AS fecha,

    COUNT(*) AS cantidad_dosis

FROM insulin_records
GROUP BY
    DATE(
        "administeredAt"
        AT TIME ZONE 'UTC'
        AT TIME ZONE 'America/Santiago'
    );


-- ¿En qué momentos del día se administra la insulina con mayor frecuencia?
CREATE OR REPLACE VIEW horario_dosis AS
SELECT
    EXTRACT(
        HOUR FROM (
            "administeredAt"
            AT TIME ZONE 'UTC'
            AT TIME ZONE 'America/Santiago'
        )
    ) AS horario,

    COUNT(*) AS cantidad_dosis
FROM insulin_records
GROUP BY
    EXTRACT(
        HOUR FROM (
            "administeredAt"
            AT TIME ZONE 'UTC'
            AT TIME ZONE 'America/Santiago'
        )
    );

-- ¿Qué tipo de alimento se administra con mayor frecuencia?
create or replace view cant_tipo_comida as
select "foodType" as tipo_comida,
	    count(*) as total_por_tipo
from food_records
group by "foodType";


-- ¿Cuántas comidas se registran por día?
CREATE OR REPLACE VIEW cant_comida_dia AS
SELECT
    DATE(
        "fedAt"
        AT TIME ZONE 'UTC'
        AT TIME ZONE 'America/Santiago'
    ) AS fecha_dado,

    COUNT(*) AS total

FROM food_records
GROUP BY
    DATE(
        "fedAt"
        AT TIME ZONE 'UTC'
        AT TIME ZONE 'America/Santiago'
    );


