-- ==========================================================
-- EVALUACION FINAL TRANSVERSAL - SEMANA 9
-- RAMO: CONSULTA DE BASES DE DATOS
-- ==========================================================


-- ============================================================================
-- CASO 1: ESTRATEGIA DE SEGURIDAD
-- USUARIO: ADMIN
-- ============================================================================

SHOW USER;

-- ==============================
-- CREACION DE USUARIOS
-- ==============================
/* Usuarios con:
    DATA como tablespace por defecto,
    TEMP como tablespace temporal 
    Cuota de almacenamiento de 10 MB.
*/

-- Usuario dueño (owner).

CREATE USER PRY2205_EFT
    IDENTIFIED BY "Propietario2026EF"
    DEFAULT TABLESPACE DATA
    TEMPORARY TABLESPACE TEMP
    QUOTA 10M ON DATA;


-- Usuario desarrollador.

CREATE USER PRY2205_EFT_DES
    IDENTIFIED BY "Desarrollo2026EF"
    DEFAULT TABLESPACE DATA
    TEMPORARY TABLESPACE TEMP
    QUOTA 10M ON DATA;


-- Usuario de consulta.

CREATE USER PRY2205_EFT_CON
    IDENTIFIED BY "Consulta2026EF"
    DEFAULT TABLESPACE DATA
    TEMPORARY TABLESPACE TEMP
    QUOTA 10M ON DATA;


-- ==============================
-- PRIVILEGIO DE CONEXION
-- ==============================
/* Los usuarios tiene permiso conectarse a base dato
*/

GRANT CREATE SESSION TO PRY2205_EFT;
GRANT CREATE SESSION TO PRY2205_EFT_DES;
GRANT CREATE SESSION TO PRY2205_EFT_CON;




-- ==============================
-- CREACION DE ROLES 
-- ==============================
/* Crea Roles que contiene privilegios, para usuarios
*/

-- Rol: usuario desarrollador.  PRY2205_EFT_DES
CREATE ROLE PRY2205_ROL_D;

-- Rol: usuario consulta.       PRY2205_EFT_CON
CREATE ROLE PRY2205_ROL_C;


-- ==============================
-- CREACION DE PRIVILEGIOS
-- ==============================
/* Asignar privilegios a roles.
*/


-- USUARIO PROPIETARIO. PRY2205_EFT

-- Crear tablas, vistas y secuencias.
GRANT CREATE TABLE,
      CREATE VIEW,
      CREATE SEQUENCE
TO PRY2205_EFT;

-- Crear sinonimos privados y publicos.
GRANT CREATE SYNONYM,
      CREATE PUBLIC SYNONYM
TO PRY2205_EFT;


-- USUARIO DESARROLLADOR. PRY2205_EFT_DES

-- Crear tablas, secuencias y disparadores.
GRANT CREATE TABLE,
      CREATE SEQUENCE,
      CREATE TRIGGER
TO PRY2205_EFT_DES;


-- ==============================
-- ASIGNACION DE ROLES A USUARIOS
-- ==============================

GRANT PRY2205_ROL_D TO PRY2205_EFT_DES;

GRANT PRY2205_ROL_C TO PRY2205_EFT_CON;

-- ============================================================================
-- CASO 1: ESTRATEGIA DE SEGURIDAD
-- USUARIO: PRY2205_EFT (PROPIETARIO)(owner)
-- ============================================================================

SHOW USER;

-- ==============================
-- ASIGNACION DE PRIVILEGIOS DE OBJETOS
-- ==============================
/* Otorgar privilegios de consulta sobre las tablas
   necesarias para construir el informe del caso 2.
*/

-- ROL DEL USUARIO DESARROLLADOR. PRY2205_EFT_DES

/* Permite consultar un objeto (Grant Select)
*/

GRANT SELECT ON cliente
TO PRY2205_ROL_D;

GRANT SELECT ON tarjeta_cliente
TO PRY2205_ROL_D;

GRANT SELECT ON transaccion_tarjeta_cliente
TO PRY2205_ROL_D;

GRANT SELECT ON cuota_transac_tarjeta_cliente
TO PRY2205_ROL_D;

GRANT SELECT ON pago_mensual_tarjeta_cliente
TO PRY2205_ROL_D;


-- Permitir almacenar el informe de cobros mensuales.

GRANT INSERT ON cobro_mensual_tarjeta
TO PRY2205_ROL_D;


/* Permitir al desarrollador (PRY2205_EFT_DES) consultar el informe
   y otorgar permiso de consulta a otro usuario (PRY2205_EFT_CON)
   
   Delegacion  de privilegios de User: DES a CON.
*/

GRANT SELECT ON cobro_mensual_tarjeta
TO PRY2205_EFT_DES
WITH GRANT OPTION;



-- ==============================
-- CREACION SINONIMOS PUBLICO
-- ==============================
-- User: Owner

CREATE PUBLIC SYNONYM eft_cliente
FOR cliente;

CREATE PUBLIC SYNONYM eft_tarjeta
FOR tarjeta_cliente;

CREATE PUBLIC SYNONYM eft_transaccion_tarjeta
FOR transaccion_tarjeta_cliente;

CREATE PUBLIC SYNONYM eft_cuota
FOR cuota_transac_tarjeta_cliente;

CREATE PUBLIC SYNONYM eft_pago
FOR pago_mensual_tarjeta_cliente;

CREATE PUBLIC SYNONYM eft_cobro
FOR cobro_mensual_tarjeta;

-- ==============================
-- CREACION SINONIMOS PRIVADOS
-- Caso 3
-- ==============================

CREATE SYNONYM eft_tipo_cliente
FOR tipo_cliente;

CREATE SYNONYM eft_profesion
FOR profesion_oficio;

CREATE SYNONYM eft_comuna
FOR comuna;

CREATE SYNONYM eft_region
FOR region;

-- ============================================================================
-- CASO 2: CREACION DEL INFORME DE COBROS MENSUALES
-- USUARIO: PRY2205_EFT_DES (DESARROLLADOR)
-- ============================================================================

SHOW USER;

-- ==============================
-- INFORME DE COBROS MENSUALES
-- ==============================
/* Construir y almacenar el informe de cobros mensuales, segun el periodo.
   Periodo solicitado: 202403.
*/



INSERT INTO eft_cobro (
    fecha_proceso,
    nro_tarjeta,
    run_cliente,
    nombre_cliente,
    cupo_total_asignado,
    cupo_disponible_antes_pago,
    valor_pago_mes,
    saldo_pago_mes_ant,
    valor_total_pagar_mes,
    cupo_disponible_dp_pago,
    fecha_ultimo_pago
)

SELECT
    -- ==============================
    --  Identificar, cupos, pagos.
    -- ==============================
    -- Convertir el periodo ingresado a valor numerico.
    TO_NUMBER('&periodo') AS fecha_proceso,
   
    -- 2. Identificar cliente 
    t.nro_tarjeta,
    c.numrun || '-' || c.dvrun AS run_cliente,
    c.pnombre || ' ' || c.appaterno AS nombre_cliente,

    
    -- 3. calcular cupos asignados y antesd e pago    
    t.cupo_compra + t.cupo_super_avance AS cupo_total_asignado,
    t.cupo_disp_compra + t.cupo_disp_sp_avance AS cupo_disponible_antes_pago,

   
    -- 4. cuota y saldo pendientes
    cm.valor_pago_mes,
    NVL(p.saldo_por_pagar, 0) AS saldo_pago_mes_ant,

    
    -- 5. Total a pagar
    -- Sumar cuota mensual y saldo pendiente del mes anterior.
    cm.valor_pago_mes + NVL(p.saldo_por_pagar, 0) AS valor_total_pagar_mes,

    -- 6. cupo disponible despues de pago
    -- Sumar el valor de la cuota mensual al cupo disponible.
    t.cupo_disp_compra + t.cupo_disp_sp_avance
        + cm.valor_pago_mes AS cupo_disponible_dp_pago,

    up.fecha_ultimo_pago

-- 7. Relacion Cliente-tarjeta
FROM eft_cliente c
JOIN eft_tarjeta t
    ON c.numrun = t.numrun

-- ==============================
-- 8. SUBCONSULTA CUOTAS DEL MES
-- ==============================
/* Sumar las cuotas correspondientes al periodo
   de procesamiento, agrupadas por tarjeta.
*/

JOIN (
    SELECT
        ct.nro_tarjeta,
        SUM(ct.valor_cuota) AS valor_pago_mes
    FROM eft_cuota ct
    WHERE TO_CHAR(ct.fecha_venc_cuota, 'YYYYMM') = '&periodo'
    GROUP BY ct.nro_tarjeta
) cm
    ON t.nro_tarjeta = cm.nro_tarjeta


-- 9. SALDO PENDIENTE MES ANTERIOR

LEFT JOIN eft_pago p
    ON t.nro_tarjeta = p.nro_tarjeta
    AND p.anno_mes_pago =
        TO_NUMBER(TO_CHAR(ADD_MONTHS(TO_DATE('&periodo', 'YYYYMM'), -1), 'YYYYMM'))

-- 10. SUBCONSULTA fecha ultimo pago

JOIN (
    SELECT
        p.nro_tarjeta,
        MAX(p.fecha_pago) AS fecha_ultimo_pago
    FROM eft_pago p
    WHERE p.fecha_pago <
        ADD_MONTHS(TO_DATE('&periodo', 'YYYYMM'), 1)
    GROUP BY p.nro_tarjeta
) up
    ON t.nro_tarjeta = up.nro_tarjeta

-- 11. Orden informe

ORDER BY fecha_proceso, t.nro_tarjeta;


/* Confirmar los registros insertados
   en la tabla de cobros mensuales.
*/

COMMIT;


GRANT SELECT ON PRY2205_EFT.cobro_mensual_tarjeta
TO PRY2205_EFT_CON;

-- ============================================================================
-- CASO 2: CONSULTA DEL INFORME DE COBROS MENSUALES
-- USUARIO: PRY2205_EFT_CON (CONSULTA)
-- ============================================================================

SHOW USER;

-- ==============================
-- VISUALIZACION INFORME
-- ==============================
/* Consultar el informe generado por el desarrollador,
   usando sinonimo publico.
   202403
*/

SELECT                        -- Cambio de Formato
    cb.fecha_proceso,
    TO_CHAR(cb.nro_tarjeta, 'FM999999999999999') AS nro_tarjeta,
    cb.run_cliente,
    cb.nombre_cliente,
    cb.cupo_total_asignado,
    cb.cupo_disponible_antes_pago,
    cb.valor_pago_mes,
    cb.saldo_pago_mes_ant,
    cb.valor_total_pagar_mes,
    cb.cupo_disponible_dp_pago,
    TO_CHAR(cb.fecha_ultimo_pago, 'DD/MM/YY') AS fecha_ultimo_pago
FROM eft_cobro cb
WHERE fecha_proceso = TO_NUMBER('&periodo')
ORDER BY fecha_proceso, nro_tarjeta;

-- ============================================================================
-- CASO 3.1: CREACION DE VISTA
-- USUARIO: PRY2205_EFT (PROPIETARIO)(owner)
-- ============================================================================

SHOW USER;

-- ==============================
-- CREACION VISTA DE CLIENTES
-- ==============================


CREATE OR REPLACE VIEW VW_INFO_CLIENTE_COMPLETA AS                                                                    --555555

SELECT

    -- 1. Generar numero correlativo.
    /* asigna n° correlativo en orden seugn rut.
    */
    ROW_NUMBER() OVER (ORDER BY c.numrun) AS nro,


    -- 2. IDENTIFICAR CLIENTE
    /* Rut, nombre completo
    */
    REPLACE(TO_CHAR(c.numrun, 'FM99,999,999'), ',', '.')
        || '-' || c.dvrun AS run_cliente,

    INITCAP(c.pnombre || ' ' || c.appaterno) AS nombre_cliente,


   /* Tipo Cliente, Profesion, Comuna, Region
   */
    tc.nombre_tipo_cliente AS nombre_tipo_cliente,
    po.nombre_prof_ofic AS profesion,
    co.nombre_comuna AS nombre_comuna,
    r.nombre_region AS nombre_region,

    -- =======================================
    -- CLASIFICAR SEGMENTO INGRESO
    -- =======================================
     /* Clasificar segun tipo cliente:
       10 al 20: Alto ingreso.
       30: Medio ingreso.
       Otros: Bajo ingreso.
    */
    CASE
        WHEN c.cod_tipo_cliente BETWEEN 10 AND 20
            THEN 'ALTO INGRESO'
        WHEN c.cod_tipo_cliente = 30
            THEN 'MEDIO INGRESO'
        ELSE 'BAJO INGRESO'
    END AS segmento_ingreso,


    -- 5. Numero de tarjeta asociada.
    -- Quitar notacion cientifica del nuemro tarjeta. y identica cliente sin tarjeta.

    NVL(TO_CHAR(t.nro_tarjeta, 'FM999999999999999999999999999999'),
        'SIN TARJETA') AS numero_tarjeta


-- ==============================
-- RELACION DE TABLAS
-- ==============================

FROM eft_cliente c


-- Relacion cliente y tipo de cliente.
JOIN eft_tipo_cliente tc
    ON c.cod_tipo_cliente = tc.cod_tipo_cliente

-- Relacion cliente y profesion.
JOIN eft_profesion po
    ON c.cod_prof_ofic = po.cod_prof_ofic

-- Relacion cliente y comuna.
JOIN eft_comuna co
    ON c.cod_region = co.cod_region
    AND c.cod_provincia = co.cod_provincia
    AND c.cod_comuna = co.cod_comuna

-- Relacion cliente y region.
JOIN eft_region r
    ON c.cod_region = r.cod_region


-- ==============================
-- SUBCONSULTA TARJETA CLIENTE
-- ==============================
/* Seleccionar una tarjeta por cliente,
   en caso de poseer mas de una.
   
   Agrupa tarjeta por cliente, selecciona Tarjeta con n° MIN. evita duplicar cliente.
   GROUP BY + MIN = EVITA DUPLICACION Clientes.
*/


LEFT JOIN (
    SELECT
        numrun,
        MIN(nro_tarjeta) AS nro_tarjeta
    FROM eft_tarjeta
    GROUP BY numrun
) t
    ON c.numrun = t.numrun

-- =========================
-- Vista de solo lectura
-- ========================
WITH READ ONLY;                                                                                                                --888

-- ==============================
-- CREACION SINONIMO PUBLICO VISTA
-- ==============================

CREATE PUBLIC SYNONYM eft_info_cliente
FOR VW_INFO_CLIENTE_COMPLETA;

GRANT SELECT ON VW_INFO_CLIENTE_COMPLETA
TO PRY2205_ROL_C;


-- ============================================================================
-- CASO 3.1: CONSULTA VISTA DE CLIENTES
-- USUARIO: PRY2205_EFT_CON (CONSULTA)
-- ============================================================================

SHOW USER;

SELECT *
FROM eft_info_cliente
ORDER BY nro ASC;

SELECT COUNT(*) AS total_clientes
FROM eft_info_cliente;





-- ============================================================================
-- CASO 3.2: OPTIMIZACION DE SENTENCIAS SQL
-- USUARIO: PRY2205_EFT (PROPIETARIO)(owner)
-- ============================================================================

SHOW USER;

-- ==============================
-- REVISION INDICES EXISTENTES
-- ==============================
SELECT
    table_name,
    index_name,
    column_name,
    column_position
FROM user_ind_columns
WHERE table_name IN (
    'CLIENTE',
    'TARJETA_CLIENTE',
    'TIPO_CLIENTE',
    'PROFESION_OFICIO',
    'COMUNA',
    'REGION'
)
ORDER BY table_name, index_name, column_position;

-- ==============================
-- PLAN DE EJECUCION INICIAL
-- ==============================
-- F10, consulta plan
SELECT *
FROM eft_info_cliente
ORDER BY nro ASC;


-- ==============================
-- CREACION INDICE COMPUESTO
-- ==============================

-- NUMRUN permite agrupar las tarjetas por cliente.
-- NRO_TARJETA permite obtener la tarjeta de menor numero.
-- El indice usa amabs columnas


CREATE INDEX idx_eft_tarjeta_numrun_nro
ON tarjeta_cliente(numrun, nro_tarjeta);


-- ==============================
-- VERIFICACION INDICE CREADO
-- ==============================

SELECT
    index_name,
    table_name,
    column_name,
    column_position
FROM user_ind_columns
WHERE index_name = 'IDX_EFT_TARJETA_NUMRUN_NRO'
ORDER BY column_position;


-- CONSULTA PLAN
SELECT *
FROM eft_info_cliente
ORDER BY nro ASC;
/* Revisar que no se pierdan registros (130)
*/

/* Valora Mejorar F10 */
SELECT
    COUNT(*) AS total_registros,
    COUNT(DISTINCT run_cliente) AS total_clientes
FROM eft_info_cliente;


