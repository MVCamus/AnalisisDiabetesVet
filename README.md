# Modelo Relacional - DiabetesVet

![Diagrama del Modelo Relacional](Modelo%20Relacional.png)

# 🐾 Diccionario de Datos — GlucoVet Database

## Convenciones y Estándares

- **PK**: Primary Key (Clave Primaria).
- **FK**: Foreign Key (Clave Foránea).
- **NN**: NOT NULL (Campo obligatorio).
- **NULL**: Campo opcional (Admite valores nulos).
- **Identificadores**: Todos los identificadores primarios (`id`, `petId`, `caregiverId`, etc.) son `UUID` autogenerados.
- **Zona Horaria y Marcas de Tiempo**: Todos los campos temporales (`createdAt`, `updatedAt`, `recordedAt`, `administeredAt`, `fedAt`, `givenAt`) se almacenan en **horario UTC (`TIMESTAMP(3)`)**.

---

## 1. PETS

Mascotas registradas en el sistema para el monitoreo de diabetes, configuración de rangos clínicos y credenciales de integración.

| Columna | Tipo | Nulidad | Descripción |
| :--- | :--- | :--- | :--- |
| `id` | UUID | NN (PK) | Identificador único de la mascota |
| `name` | TEXT | NN | Nombre de la mascota |
| `breed` | TEXT | NN | Raza |
| `weightKg` | FLOAT8 | NN | Peso actual en kilogramos |
| `dateOfBirth` | TIMESTAMP(3) | NN | Fecha de nacimiento |
| `targetLow` | INT4 | NN | Límite inferior de glucosa segura (ej. 70 mg/dL) |
| `targetHigh` | INT4 | NN | Límite superior de glucosa segura (ej. 250 mg/dL) |
| `abbottPatientId` | TEXT | NULL | ID de paciente asignado en LibreView |
| `librelinkEmail` | TEXT | NULL | Correo de la cuenta Abbott LibreLinkUp |
| `librelinkPasswordEncrypted` | TEXT | NULL | Contraseña de LibreLinkUp cifrada con AES-256-GCM |
| `librelinkPatientId` | TEXT | NULL | ID de paciente para consultas de la API |
| `librelinkStatus` | TEXT | NULL | Estado de la conexión (`active`, `error`, `paused`) |
| `librelinkLastError` | TEXT | NULL | Último mensaje de error de conexión si existiese |
| `librelinkLastPollAt` | TIMESTAMP(3) | NULL | Marca de tiempo del último sondeo a Abbott |
| `createdAt` | TIMESTAMP(3) | NN | Fecha de creación del registro |
| `updatedAt` | TIMESTAMP(3) | NN | Fecha de última actualización |

---

## 2. CAREGIVERS

Cuidadores y miembros de la familia con acceso al seguimiento y administración de tratamientos.

| Columna | Tipo | Nulidad | Descripción |
| :--- | :--- | :--- | :--- |
| `id` | UUID | NN (PK) | Identificador único del cuidador |
| `name` | TEXT | NN | Nombre del cuidador o usuario |
| `role` | CaregiverRole | NN | Rol en el sistema (`owner`, `family`, `admin`) |
| `passwordHash` | TEXT | NN | Hash bcrypt de la contraseña de acceso |
| `petId` | UUID | NULL (FK PETS) | Mascota principal asociada |
| `fcmToken` | TEXT | NULL | Token de Firebase Cloud Messaging para Push |
| `refreshTokenHash` | TEXT | NULL | Hash del token de refresco para sesión persistente |
| `refreshTokenExpiresAt` | TIMESTAMP(3) | NULL | Expiración del token de refresco (90 días) |
| `createdAt` | TIMESTAMP(3) | NN | Fecha de creación |
| `updatedAt` | TIMESTAMP(3) | NN | Fecha de última actualización |

> **Relaciones:** `petId` → `PETS.id` (N:1, opcional).  
> **Enum `CaregiverRole`:** `'owner'`, `'family'`, `'admin'`.

---

## 3. SENSORS

Sensores de glucosa continua (FreeStyle Libre) vinculados al historial del paciente.

| Columna | Tipo | Nulidad | Descripción |
| :--- | :--- | :--- | :--- |
| `id` | UUID | NN (PK) | Identificador único del sensor |
| `petId` | UUID | NN (FK PETS) | Mascota a la que pertenece |
| `sensorModel` | TEXT | NN | Modelo del sensor (ej. FreeStyle Libre 2) |
| `serialNumber` | TEXT | NN | Número de serie único del fabricante |
| `activatedAt` | TIMESTAMP(3) | NN | Fecha y hora de activación del sensor |
| `expiresAt` | TIMESTAMP(3) | NN | Fecha y hora estimada de expiración |
| `createdAt` | TIMESTAMP(3) | NN | Fecha de registro en el sistema |
| `updatedAt` | TIMESTAMP(3) | NN | Fecha de última actualización |

> **Relaciones:** `petId` → `PETS.id` (N:1).

---

## 4. GLUCOSE_READINGS

Serie temporal de mediciones de glucosa capturadas automáticamente desde Abbott o ingresadas manualmente.

| Columna | Tipo | Nulidad | Descripción |
| :--- | :--- | :--- | :--- |
| `id` | UUID | NN (PK) | Identificador único de la lectura |
| `petId` | UUID | NN (FK PETS) | Mascota monitoreada |
| `value` | INT4 | NN | Valor de glucosa en mg/dL |
| `unit` | TEXT | NN | Unidad de medida (`mg/dL`) |
| `trend` | GlucoseTrend | NN | Tendencia de la glucosa |
| `isHigh` | BOOL | NN | Si superó el umbral de hiperglucemia |
| `isLow` | BOOL | NN | Si cayó bajo el umbral de hipoglucemia |
| `source` | GlucoseSource | NN | Origen del dato (`sensor` o `manual`) |
| `recordedAt` | TIMESTAMP(3) | NN | Fecha y hora exacta de la medición (UTC) |
| `clientId` | TEXT | NULL (UNIQUE) | ID de cliente para evitar duplicados offline |
| `createdAt` | TIMESTAMP(3) | NN | Fecha de guardado en base de datos |
| `updatedAt` | TIMESTAMP(3) | NN | Fecha de actualización |

> **Relaciones:** `petId` → `PETS.id` (N:1).  
> **Enum `GlucoseTrend`:** `'rapidly_rising'`, `'rising'`, `'stable'`, `'falling'`, `'rapidly_falling'`, `'not_computable'`.  
> **Enum `GlucoseSource`:** `'sensor'`, `'manual'`.

---

## 5. INSULIN_RECORDS

Historial de dosis de insulina suministradas a la mascota.

| Columna | Tipo | Nulidad | Descripción |
| :--- | :--- | :--- | :--- |
| `id` | UUID | NN (PK) | Identificador único del registro |
| `petId` | UUID | NN (FK PETS) | Mascota tratada |
| `caregiverId` | UUID | NN (FK CAREGIVERS) | Cuidador que administró la dosis |
| `units` | FLOAT8 | NN | Cantidad de unidades de insulina |
| `insulinType` | TEXT | NN | Tipo o marca de insulina (ej. `insulatard`) |
| `notes` | TEXT | NULL | Observaciones o notas adicionales |
| `administeredAt` | TIMESTAMP(3) | NN | Fecha y hora de aplicación (UTC) |
| `clientId` | TEXT | NULL (UNIQUE) | ID temporal del cliente para sync offline |
| `createdAt` | TIMESTAMP(3) | NN | Fecha de creación del registro |
| `updatedAt` | TIMESTAMP(3) | NN | Fecha de actualización |

> **Relaciones:** `petId` → `PETS.id` (N:1), `caregiverId` → `CAREGIVERS.id` (N:1).

---

## 6. FOOD_RECORDS

Bitácora de alimentación y control de raciones suministradas.

| Columna | Tipo | Nulidad | Descripción |
| :--- | :--- | :--- | :--- |
| `id` | UUID | NN (PK) | Identificador único del registro |
| `petId` | UUID | NN (FK PETS) | Mascota alimentada |
| `caregiverId` | UUID | NN (FK CAREGIVERS) | Cuidador que suministró la comida |
| `foodType` | FoodType | NN | Tipo de alimento |
| `quantity` | TEXT | NN | Porción o cantidad (ej. `80g`) |
| `notes` | TEXT | NULL | Notas de apetito o comportamiento |
| `fedAt` | TIMESTAMP(3) | NN | Fecha y hora de la ingesta (UTC) |
| `clientId` | TEXT | NULL (UNIQUE) | ID temporal para sincronización offline |
| `createdAt` | TIMESTAMP(3) | NN | Fecha de creación |
| `updatedAt` | TIMESTAMP(3) | NN | Fecha de actualización |

> **Relaciones:** `petId` → `PETS.id` (N:1), `caregiverId` → `CAREGIVERS.id` (N:1).  
> **Enum `FoodType`:** `'pellet'`, `'wet'`, `'homemade'`, `'mixed'`.

---

## 7. MEDICATIONS

Planes y prescripciones de fármacos y remedios activos para la mascota.

| Columna | Tipo | Nulidad | Descripción |
| :--- | :--- | :--- | :--- |
| `id` | UUID | NN (PK) | Identificador único del plan de remedio |
| `petId` | UUID | NN (FK PETS) | Mascota a la que pertenece la receta |
| `name` | TEXT | NN | Nombre del medicamento |
| `dose` | TEXT | NN | Dosis (ej. `1 comprimido`, `5ml`) |
| `frequency` | MedFrequency | NN | Frecuencia de administración |
| `scheduledTimes` | TEXT[] | NULL | Arreglo de horas programadas (ej. `["08:00", "20:00"]`) |
| `notifyMinutesBefore` | INT4 | NN | Minutos de antelación para la alarma |
| `active` | BOOL | NN | Si el tratamiento sigue vigente |
| `isStrict` | BOOL | NN | Si requiere recálculo dinámico de horarios ante retrasos |
| `startDate` | TIMESTAMP(3) | NN | Fecha de inicio del tratamiento |
| `endDate` | TIMESTAMP(3) | NULL | Fecha de término si es acotado |
| `clientId` | TEXT | NULL (UNIQUE) | ID temporal para sincronización |
| `createdAt` | TIMESTAMP(3) | NN | Fecha de creación |
| `updatedAt` | TIMESTAMP(3) | NN | Fecha de actualización |

> **Relaciones:** `petId` → `PETS.id` (N:1).  
> **Enum `MedFrequency`:** `'once_daily'`, `'twice_daily'`, `'three_times_daily'`, `'every_other_day'`, `'as_needed'`.

---

## 8. MEDICATION_LOGS

Registro de administración efectiva de cada toma de medicamento programada.

| Columna | Tipo | Nulidad | Descripción |
| :--- | :--- | :--- | :--- |
| `id` | UUID | NN (PK) | Identificador único del registro de toma |
| `medicationId` | UUID | NN (FK MEDICATIONS) | Medicamento correspondiente |
| `caregiverId` | UUID | NN (FK CAREGIVERS) | Cuidador que administró el remedio |
| `medicationName` | TEXT | NN | Nombre del fármaco al momento de darlo |
| `scheduledTime` | TEXT | NN | Hora teórica programada (ej. `08:00`) |
| `givenAt` | TIMESTAMP(3) | NN | Fecha y hora real en que se administró (UTC) |
| `clientId` | TEXT | NULL (UNIQUE) | ID de cliente para sync offline |
| `createdAt` | TIMESTAMP(3) | NN | Fecha de creación |
| `updatedAt` | TIMESTAMP(3) | NN | Fecha de actualización |

> **Relaciones:** `medicationId` → `MEDICATIONS.id` (N:1), `caregiverId` → `CAREGIVERS.id` (N:1).

---

## 9. CRITICAL_ALERTS

Auditoría de eventos clínicos críticos detectados por el sistema (ej. intentos de sobredosis de insulina).

| Columna | Tipo | Nulidad | Descripción |
| :--- | :--- | :--- | :--- |
| `id` | UUID | NN (PK) | Identificador único de la alerta |
| `petId` | UUID | NN (FK PETS) | Mascota asociada al evento |
| `type` | TEXT | NN | Tipo de alerta (ej. `double_dose`) |
| `lastDoseId` | UUID | NN (FK INSULIN_RECORDS) | Dosis previa en conflicto |
| `attemptedUnits` | FLOAT8 | NN | Unidades que se intentaron registrar |
| `attemptedType` | TEXT | NN | Tipo de insulina intentada |
| `attemptedAt` | TIMESTAMP(3) | NN | Momento en que ocurrió el intento |
| `resolved` | BOOL | NN | Si la alerta fue atendida por el usuario |
| `resolution` | AlertResolution | NULL | Acción tomada (`dismissed`, `confirmed`) |
| `resolvedAt` | TIMESTAMP(3) | NULL | Momento en que se resolvió la alerta |
| `createdAt` | TIMESTAMP(3) | NN | Fecha de registro |

> **Relaciones:** `petId` → `PETS.id` (N:1), `lastDoseId` → `INSULIN_RECORDS.id` (N:1).  
> **Enum `AlertResolution`:** `'dismissed'`, `'confirmed'`.