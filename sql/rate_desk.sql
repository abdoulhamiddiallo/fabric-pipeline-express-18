-- Rate desk : la salle des taux de Francfort en une ligne.
-- Lit les quatre tables chargées par PL_Francfort dans LH_Francfort (nom à trois parties).
WITH t AS (
    SELECT CAST(TIME_PERIOD AS date) AS d, CAST(OBS_VALUE AS decimal(6,3)) AS v
    FROM LH_Francfort.dbo.taux_bce
    WHERE [KEY] = 'FM.D.U2.EUR.4F.KR.DFR.LEV'),
m AS (SELECT d, v, LAG(v) OVER (ORDER BY d) AS p FROM t),
e AS (SELECT CAST(TIME_PERIOD AS date) AS d, CAST(OBS_VALUE AS decimal(6,3)) AS v
      FROM LH_Francfort.dbo.estr),
u AS (SELECT CAST(TIME_PERIOD AS date) AS d, CAST(OBS_VALUE AS float) AS v
      FROM LH_Francfort.dbo.change WHERE CURRENCY = 'USD'),
y AS (SELECT CAST(TIME_PERIOD AS date) AS d,
             CASE WHEN [KEY] LIKE '%10Y' THEN 10 ELSE 2 END AS tenor,
             CAST(OBS_VALUE AS float) AS v
      FROM LH_Francfort.dbo.courbe),
k AS (
    SELECT
        (SELECT TOP 1 v FROM t ORDER BY d DESC)                       AS dfr,
        (SELECT COUNT(*) FROM m WHERE v < p)                          AS cuts,
        (SELECT COUNT(*) FROM m WHERE v > p)                          AS hikes,
        (SELECT MAX(d) FROM m WHERE v <> p)                           AS last_move,
        (SELECT TOP 1 d FROM e ORDER BY d DESC)                       AS estr_day,
        (SELECT TOP 1 v FROM e ORDER BY d DESC)                       AS estr,
        (SELECT TOP 1 v FROM u ORDER BY d DESC)                       AS usd_now,
        (SELECT TOP 1 v FROM u ORDER BY d ASC)                        AS usd_start,
        (SELECT TOP 1 d FROM u ORDER BY d ASC)                        AS usd_day0,
        (SELECT v FROM y WHERE tenor = 10 AND d = (SELECT MAX(d) FROM y))
      - (SELECT v FROM y WHERE tenor = 2  AND d = (SELECT MAX(d) FROM y)) AS curve),
z AS (
    SELECT k.*,
           CAST((estr - dfr) * 100 AS decimal(6,1))           AS spread_bp,
           CAST(curve * 100 AS decimal(6,1))                  AS curve_bp,
           CAST((usd_now / usd_start - 1) * 100 AS decimal(6,2)) AS usd_pct
    FROM k)
SELECT dfr, cuts, hikes, last_move, estr_day, estr, spread_bp, curve_bp,
       CAST(usd_now AS decimal(8,4)) AS eur_usd, usd_pct,
       CONCAT('BCE au ', CONVERT(varchar(10), estr_day, 23),
              ' : taux de dépôt ', REPLACE(CAST(CAST(dfr AS decimal(4,2)) AS varchar(10)), '.', ','), ' %, ',
              cuts, ' baisses et ', hikes, ' hausses depuis janvier 2025, dernière décision le ',
              CONVERT(varchar(10), last_move, 23), '. €STR ',
              REPLACE(CAST(estr AS varchar(10)), '.', ','), ' %, soit ',
              REPLACE(CAST(spread_bp AS varchar(10)), '.', ','), ' pb face au taux de dépôt. Courbe 2-10 ans : ',
              CASE WHEN curve_bp > 0 THEN '+' ELSE '' END, REPLACE(CAST(curve_bp AS varchar(10)), '.', ','),
              ' pb. 1 euro = ', REPLACE(CAST(CAST(usd_now AS decimal(8,4)) AS varchar(12)), '.', ','),
              ' dollar, ', CASE WHEN usd_pct > 0 THEN '+' ELSE '' END, REPLACE(CAST(usd_pct AS varchar(10)), '.', ','),
              ' % depuis le ', CONVERT(varchar(10), usd_day0, 23), '.') AS msg
FROM z;
