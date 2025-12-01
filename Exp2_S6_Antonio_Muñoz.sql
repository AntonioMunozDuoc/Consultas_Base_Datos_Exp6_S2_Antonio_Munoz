-------------------------------------
-- CASO 1
-------------------------------------

SELECT
    --ID del profesional
    p.id_profesional AS "ID",
    
    --Nombre completo con apellidos primero
    (p.appaterno || ' ' || p.apmaterno || ' ' || p.nombre) AS "PROFESIONAL",
    
    --Suma de todas las aseosrias realizadas en el sector de banca (3)
    SUM (CASE WHEN s.cod_sector = 3 THEN 1 END) AS "NRO ASESORIA BANCA",
    
    --Suma de todos los honorarios de aseosrias realizadas en el sector de banca (3), y posterior conversion a formato de varchar
    LPAD (TO_CHAR((SUM(CASE WHEN s.cod_sector = 3 THEN a.honorario END)), 'FM$999G999G999'), 13, ' ') AS MONTO_TOTAL_BANCA,
    
    --Suma de todas las aseosrias realizadas en el sector de retail (4)
    SUM (CASE WHEN s.cod_sector = 4 THEN 1 END) AS "NRO ASESORIA RETAIL",
    
    --Suma de todos los honorarios de aseosrias realizadas en el sector de retail (4), y posterior conversion a formato de varchar
    LPAD (TO_CHAR((SUM(CASE WHEN s.cod_sector = 4 THEN a.honorario END)), 'FM$999G999G999'), 13, ' ') AS MONTO_TOTAL_RETAIL,
    
     --Suma de todas las aseosrias realizadas en el sector de banca y retail (3,4)
    SUM (CASE WHEN s.cod_sector IN (3, 4) THEN 1 END) AS "TOTAL ASESORIAS",
    
    --Suma de todos los honorarios de aseosrias realizadas en el sector de banca y retail (3,4), y posterior conversion a formato de varchar
    LPAD (TO_CHAR((SUM(CASE WHEN s.cod_sector IN (3, 4) THEN a.honorario END)), 'FM$999G999G999'), 13, ' ') AS "TOTAL HONORARIOS"
    
FROM 
    --INNER JOIN de las tablas a usar en el problema
    profesional p INNER JOIN asesoria a ON p.id_profesional = a.id_profesional 
    INNER JOIN empresa e ON a.cod_empresa = e.cod_empresa
    INNER JOIN sector s ON e.cod_sector = s.cod_sector
    
WHERE p.id_profesional IN 
                        -- Subconsulta que entrega las id de profesionales con asesorias en sector banca y retail
                        ( SELECT DISTINCT p.id_profesional
                            FROM 
                                profesional p INNER JOIN asesoria a ON p.id_profesional = a.id_profesional 
                                INNER JOIN empresa e ON a.cod_empresa = e.cod_empresa
                                INNER JOIN sector s ON e.cod_sector = s.cod_sector
                            WHERE s.cod_sector = 3
                            INTERSECT
                            SELECT DISTINCT p.id_profesional
                            FROM 
                                profesional p INNER JOIN asesoria a ON p.id_profesional = a.id_profesional 
                                INNER JOIN empresa e ON a.cod_empresa = e.cod_empresa
                                  INNER JOIN sector s ON e.cod_sector = s.cod_sector
                                WHERE s.cod_sector = 4)                          
GROUP BY 
    p.id_profesional,
    p.appaterno,
    p.apmaterno,
    p.nombre
    
ORDER BY
    p.id_profesional ASC;

-------------------------------------
-- CASO 2
-------------------------------------    
DROP TABLE REPORTE_MES;

-- Creacion de tabla a partir de una consulta 
CREATE TABLE REPORTE_MES AS

SELECT 
    -- Id profesional
    p.id_profesional AS ID_PROF,
    
    --Nombre completo profesional
    (p.appaterno || ' ' || p.apmaterno || ' ' || p.nombre) AS NOMBRE_COMPLETO,
    
    --Nombre de profesion
    pr.nombre_profesion AS NOMBRE_PROFESION,
    
    -- Nombre de comuna
    c.nom_comuna AS NOM_COMUNA,
    
    --Conteo de honorarios
    COUNT(a.honorario) AS NRO_ASESORIAS,
    
    -- Suma de los honorarios
    SUM(a.honorario) AS MONTO_TOTAL_HONORARIOS,
    
    --Promedio de honorarios
    ROUND(AVG(a.honorario)) AS HONORARIO_PROMEDIO,
    
    --Honorario minimo recibido
    MIN(a.honorario) AS HONORARIO_MIN,
    
    -- Honorario maximo recibido
    MAX(a.honorario) AS HONORARIO_MAX

FROM 
--Uso de LEFT JOIN para abarcar a todos los profesionales independiende de las coincidencias
profesional p LEFT JOIN profesion pr ON pr.cod_profesion = p.cod_profesion
LEFT JOIN comuna c ON c.cod_comuna = p.cod_comuna

INNER JOIN asesoria a ON a.id_profesional = p.id_profesional

WHERE 
    -- Periodo de tiempo correspondiente a Abril del año pasado
    EXTRACT(MONTH FROM fin_asesoria) = 4
    AND (EXTRACT(YEAR FROM fin_asesoria) = EXTRACT(YEAR FROM SYSDATE) - 1)
      
GROUP BY 
    p.id_profesional, p.appaterno, p.apmaterno, p.nombre,
    pr.nombre_profesion, c.nom_comuna

ORDER BY p.id_profesional ASC;

SELECT * from REPORTE_MES;                     


-------------------------------------
-- CASO 3
-------------------------------------   

SELECT  
    -- Suma de honorarios de asesorias
    SUM(a.honorario) AS MONTO_TOTAL_HONORARIOS,
    
    --ID profesional
    p.id_profesional as ID_PROFESIONAL,
    
    --RUN profesional
    p.numrun_prof as NUMRUN_PROF,
    
    --Sueldo profesional
    p.sueldo as SUELDO   
    
    
FROM 
    -- INNER JOIN tablas profesional y asesoria
    profesional p INNER JOIN asesoria a ON a.id_profesional = p.id_profesional

WHERE 
    -- Restriccion en fecha a marzo del año pasado
    EXTRACT(MONTH FROM fin_asesoria) = 3
    AND (EXTRACT(YEAR FROM fin_asesoria) = EXTRACT(YEAR FROM SYSDATE) - 1)
    
GROUP BY 
    p.id_profesional, p.numrun_prof, p.sueldo
    
ORDER BY
    p.id_profesional;
    

UPDATE profesional p

-- Update de los sueldos de los profesionales
SET p.sueldo = p.sueldo * 

    -- Criterio de aumento de sueldo
    CASE 
        WHEN (
            SELECT SUM(a.honorario)
            FROM asesoria a
            WHERE a.id_profesional = p.id_profesional
              AND EXTRACT(MONTH FROM a.fin_asesoria) = 3
              AND (EXTRACT(YEAR FROM a.fin_asesoria) = EXTRACT(YEAR FROM SYSDATE) - 1)
        ) > 1000000 THEN 1.15
        ELSE 1.10
    END;

--COMMIT para guardar cambios y evitar error (ORA-12838: no se puede leer/modificar un objeto después de modificarlo en paralelo)
COMMIT;

--Repeticion de consulta para verificar cambios en la BD
SELECT 
    SUM(a.honorario) AS MONTO_TOTAL_HONORARIOS,
    p.id_profesional as ID_PROFESIONAL,
    p.numrun_prof as NUMRUN_PROF,
    p.sueldo as SUELDO   
FROM 
profesional p INNER JOIN asesoria a ON a.id_profesional = p.id_profesional

WHERE 
    EXTRACT(MONTH FROM fin_asesoria) = 3
    AND (EXTRACT(YEAR FROM fin_asesoria) = EXTRACT(YEAR FROM SYSDATE) - 1)
    
GROUP BY 
    p.id_profesional, p.numrun_prof, p.sueldo
    
ORDER BY
    p.id_profesional;
