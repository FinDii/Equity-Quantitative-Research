USE ROLE SYSADMIN;
USE WAREHOUSE RESEARCH_WH;
USE DATABASE EQUITY_RESEARCH;
USE SCHEMA RESEARCH;

SELECT
    TS_CODE,
    TRADE_DATE,
    CLOSE,
    
    LAG(CLOSE, 1) OVER (
        PARTITION BY TS_CODE
        ORDER BY TRADE_DATE
    ) AS PREVIOUS_CLOSE,

    LAG(CLOSE, 20) OVER (
        PARTITION BY TS_CODE
        ORDER BY TRADE_DATE
    ) AS CLOSE_20_PERIODS_AGO,

    LEAD(CLOSE, 5) OVER (
        PARTITION BY TS_CODE
        ORDER BY TRADE_DATE
    ) AS FUTURE_CLOSE_5P

FROM CLEAN.V_DAILY_PRICES_CLEAN
WHERE TS_CODE = '000001.SZ'
ORDER BY TRADE_DATE;

-- Momentum: log return

WITH RETURNS AS (
    SELECT
        TS_CODE,
        TRADE_DATE,
        DAILY_RETURN,

        CASE
            WHEN DAILY_RETURN > -1
             AND FLAG_RETURN_MISMATCH = 0
            THEN LN(1 + DAILY_RETURN)
            ELSE NULL
        END AS LOG_RETURN

    FROM CLEAN.V_DAILY_PRICES_CLEAN
),

ROLLING_RETURNS AS (
    SELECT
        *,

        SUM(LOG_RETURN) OVER (
            PARTITION BY TS_CODE
            ORDER BY TRADE_DATE
            ROWS BETWEEN 19 PRECEDING
                     AND CURRENT ROW
        ) AS LOG_RETURN_20D,

        COUNT(LOG_RETURN) OVER (
            PARTITION BY TS_CODE
            ORDER BY TRADE_DATE
            ROWS BETWEEN 19 PRECEDING
                     AND CURRENT ROW
        ) AS N_OBS_20D

    FROM RETURNS
)

SELECT
    TS_CODE,
    TRADE_DATE,
    DAILY_RETURN,

    CASE
        WHEN N_OBS_20D = 20
        THEN EXP(LOG_RETURN_20D) - 1
        ELSE NULL
    END AS MOM_20D

FROM ROLLING_RETURNS
WHERE TS_CODE = '000001.SZ'
ORDER BY TRADE_DATE;

-- Volatility
WITH VOLATILITY AS (
    SELECT
        TS_CODE,
        TRADE_DATE,
        DAILY_RETURN,

        STDDEV_SAMP(DAILY_RETURN) OVER (
            PARTITION BY TS_CODE
            ORDER BY TRADE_DATE
            ROWS BETWEEN 19 PRECEDING
                     AND CURRENT ROW
        ) AS STD_20D,

        COUNT(DAILY_RETURN) OVER (
            PARTITION BY TS_CODE
            ORDER BY TRADE_DATE
            ROWS BETWEEN 19 PRECEDING
                     AND CURRENT ROW
        ) AS N_OBS_20D

    FROM CLEAN.V_DAILY_PRICES_CLEAN
)

SELECT
    TS_CODE,
    TRADE_DATE,
    DAILY_RETURN,

    CASE
        WHEN N_OBS_20D = 20
        THEN STD_20D
        ELSE NULL
    END AS VOL_20D,

    CASE
        WHEN N_OBS_20D = 20
        THEN STD_20D * SQRT(252)
        ELSE NULL
    END AS VOL_20D_ANNUALIZED

FROM VOLATILITY
WHERE TS_CODE = '000001.SZ'
ORDER BY TRADE_DATE;

-- Volume Factor
SELECT
    TS_CODE,
    TRADE_DATE,
    VOL,

    AVG(VOL) OVER (
        PARTITION BY TS_CODE
        ORDER BY TRADE_DATE
        ROWS BETWEEN 20 PRECEDING
                 AND 1 PRECEDING
    ) AS AVG_VOL_20D,

    VOL / NULLIF(
        AVG(VOL) OVER (
            PARTITION BY TS_CODE
            ORDER BY TRADE_DATE
            ROWS BETWEEN 20 PRECEDING
                     AND 1 PRECEDING
        ), 0
    ) AS VOLUME_RATIO_20D

FROM CLEAN.V_DAILY_PRICES_CLEAN
WHERE TS_CODE = '000001.SZ'
ORDER BY TRADE_DATE;

-- ============================================================
-- SQL Feature Engineering
-- Momentum, Volatility and Volume Factors
-- ============================================================

CREATE OR REPLACE VIEW
    RESEARCH.V_FACTOR_FEATURES AS

WITH BASE AS (
    SELECT
        TS_CODE,
        TRADE_DATE,
        CLOSE,
        VOL,
        AMOUNT,

        -- Exclude unresolved return inconsistencies
        CASE
            WHEN FLAG_RETURN_MISMATCH = 0
             AND DAILY_RETURN > -1
            THEN DAILY_RETURN
            ELSE NULL
        END AS RETURN_1D,

        CASE
            WHEN FLAG_RETURN_MISMATCH = 0
             AND DAILY_RETURN > -1
            THEN LN(1 + DAILY_RETURN)
            ELSE NULL
        END AS LOG_RETURN

    FROM CLEAN.V_DAILY_PRICES_CLEAN
),

ROLLING_FEATURES AS (
    SELECT
        *,

        -- 5-period cumulative log return
        SUM(LOG_RETURN) OVER (
            PARTITION BY TS_CODE
            ORDER BY TRADE_DATE
            ROWS BETWEEN 4 PRECEDING AND CURRENT ROW
        ) AS LOG_RET_5D,

        -- 20-period cumulative log return
        SUM(LOG_RETURN) OVER (
            PARTITION BY TS_CODE
            ORDER BY TRADE_DATE
            ROWS BETWEEN 19 PRECEDING AND CURRENT ROW
        ) AS LOG_RET_20D,

        -- Historical volatility
        STDDEV_SAMP(RETURN_1D) OVER (
            PARTITION BY TS_CODE
            ORDER BY TRADE_DATE
            ROWS BETWEEN 19 PRECEDING AND CURRENT ROW
        ) AS STD_20D,

        -- Moving average of raw close
        AVG(CLOSE) OVER (
            PARTITION BY TS_CODE
            ORDER BY TRADE_DATE
            ROWS BETWEEN 19 PRECEDING AND CURRENT ROW
        ) AS MA_20D,

        -- Historical average volume
        AVG(VOL) OVER (
            PARTITION BY TS_CODE
            ORDER BY TRADE_DATE
            ROWS BETWEEN 20 PRECEDING AND 1 PRECEDING
        ) AS AVG_VOL_20D,

        -- Valid observation counts
        COUNT(LOG_RETURN) OVER (
            PARTITION BY TS_CODE
            ORDER BY TRADE_DATE
            ROWS BETWEEN 4 PRECEDING AND CURRENT ROW
        ) AS N_RET_5D,

        COUNT(LOG_RETURN) OVER (
            PARTITION BY TS_CODE
            ORDER BY TRADE_DATE
            ROWS BETWEEN 19 PRECEDING AND CURRENT ROW
        ) AS N_RET_20D,

        COUNT(CLOSE) OVER (
            PARTITION BY TS_CODE
            ORDER BY TRADE_DATE
            ROWS BETWEEN 19 PRECEDING AND CURRENT ROW
        ) AS N_PRICE_20D,

        COUNT(VOL) OVER (
            PARTITION BY TS_CODE
            ORDER BY TRADE_DATE
            ROWS BETWEEN 20 PRECEDING AND 1 PRECEDING
        ) AS N_VOL_20D

    FROM BASE
)

SELECT
    TS_CODE,
    TRADE_DATE,
    CLOSE,
    VOL,
    AMOUNT,
    RETURN_1D,

    CASE
        WHEN N_RET_5D = 5
        THEN EXP(LOG_RET_5D) - 1
    END AS MOM_5D,

    CASE
        WHEN N_RET_20D = 20
        THEN EXP(LOG_RET_20D) - 1
    END AS MOM_20D,

    CASE
        WHEN N_RET_20D = 20
        THEN STD_20D
    END AS VOL_20D,

    CASE
        WHEN N_RET_20D = 20
        THEN STD_20D * SQRT(252)
    END AS VOL_20D_ANNUALIZED,

    CASE
        WHEN N_PRICE_20D = 20
        THEN CLOSE / NULLIF(MA_20D, 0) - 1
    END AS MA_RATIO_20D_RAW,

    CASE
        WHEN N_VOL_20D = 20
        THEN VOL / NULLIF(AVG_VOL_20D, 0)
    END AS VOLUME_RATIO_20D,

    N_RET_5D,
    N_RET_20D,
    N_PRICE_20D,
    N_VOL_20D

FROM ROLLING_FEATURES;

-- Screen for the latest high-momentum stocks
SELECT
    TS_CODE,
    TRADE_DATE,
    MOM_20D,
    VOL_20D_ANNUALIZED,
    VOLUME_RATIO_20D

FROM RESEARCH.V_FACTOR_FEATURES

WHERE TRADE_DATE = (
    SELECT MAX(TRADE_DATE)
    FROM RESEARCH.V_FACTOR_FEATURES
)

AND MOM_20D IS NOT NULL
ORDER BY MOM_20D DESC
LIMIT 20;