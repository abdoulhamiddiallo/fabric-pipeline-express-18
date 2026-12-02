-- Contrôle : une ligne par table chargée depuis l'API de la BCE.
SELECT 'taux_bce' AS table_bce, COUNT(*) AS lignes, COUNT(DISTINCT [KEY]) AS series, MAX(TIME_PERIOD) AS derniere_date FROM LH_Francfort.dbo.taux_bce
UNION ALL SELECT 'estr',   COUNT(*), COUNT(DISTINCT [KEY]), MAX(TIME_PERIOD) FROM LH_Francfort.dbo.estr
UNION ALL SELECT 'change', COUNT(*), COUNT(DISTINCT [KEY]), MAX(TIME_PERIOD) FROM LH_Francfort.dbo.change
UNION ALL SELECT 'courbe', COUNT(*), COUNT(DISTINCT [KEY]), MAX(TIME_PERIOD) FROM LH_Francfort.dbo.courbe;

-- Les décisions de taux de dépôt depuis janvier 2025, une ligne par décision.
WITH t AS (SELECT CAST(TIME_PERIOD AS date) AS d, CAST(OBS_VALUE AS decimal(6,3)) AS v
           FROM LH_Francfort.dbo.taux_bce WHERE [KEY] = 'FM.D.U2.EUR.4F.KR.DFR.LEV')
SELECT d AS decision, p AS avant, v AS apres, CASE WHEN v > p THEN 'hausse' ELSE 'baisse' END AS sens
FROM (SELECT d, v, LAG(v) OVER (ORDER BY d) AS p FROM t) x
WHERE v <> p ORDER BY d;
