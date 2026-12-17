-- ============================================================
-- Project: Cloud-Based Equity Research Pipeline
-- Module: 00_setup_environment.sql
-- Author: Di Fu
-- Created: 2026-12-16
--
-- Purpose:
-- Initialize the Snowflake research environment,
-- including database, schemas, virtual warehouse,
-- file format, stage, and raw equity price table.
--
-- Architecture:
-- RAW      : Original source data
-- CLEAN    : Validated and standardized data
-- RESEARCH : Model-ready features and research outputs
--
-- Prerequisite:
-- A Snowflake account with appropriate SYSADMIN privileges.
--
-- Note:
-- This script is designed to be rerunnable using
-- CREATE IF NOT EXISTS.
-- ============================================================

-- 1. Set role
USE ROLE SYSADMIN;

-- 2. Create database
CREATE DATABASE IF NOT EXISTS EQUITY_RESEARCH;
USE DATABASE EQUITY_RESEARCH;

-- 3. Create schemas
CREATE SCHEMA IF NOT EXISTS RAW;
CREATE SCHEMA IF NOT EXISTS CLEAN;
CREATE SCHEMA IF NOT EXISTS RESEARCH;

-- 4. Create computing resources
CREATE WAREHOUSE IF NOT EXISTS RESEARCH_WH
    WAREHOUSE_SIZE = 'XSMALL'
    AUTO_SUSPEND = 60
    AUTO_RESUME = TRUE
    INITIALLY_SUSPENDED = TRUE;

-- 5. Set session context
USE WAREHOUSE RESEARCH_WH;
USE SCHEMA RAW;

-- 6. Create file format
CREATE FILE FORMAT IF NOT EXISTS PARQUET_FORMAT
    TYPE = PARQUET
    USE_LOGICAL_TYPE = TRUE;

-- 7. Create stage
CREATE STAGE IF NOT EXISTS EQUITY_DATA_STAGE
    FILE_FORMAT = PARQUET_FORMAT;

-- 8. Create raw daily prices table
CREATE TABLE IF NOT EXISTS DAILY_PRICES_RAW (
    TS_CODE       VARCHAR(20) NOT NULL,
    TRADE_DATE    TIMESTAMP_NTZ(9) NOT NULL,
    OPEN          DOUBLE,
    HIGH          DOUBLE,
    LOW           DOUBLE,
    CLOSE         DOUBLE,
    PRE_CLOSE     DOUBLE,
    CHANGE        DOUBLE,
    PCT_CHG       DOUBLE,
    VOL           DOUBLE,
    AMOUNT        DOUBLE,

    PRIMARY KEY (TS_CODE, TRADE_DATE)
);

-- 9. environment check
SELECT
    CURRENT_ACCOUNT(),
    CURRENT_USER(),
    CURRENT_ROLE(),
    CURRENT_WAREHOUSE(),
    CURRENT_DATABASE(),
    CURRENT_SCHEMA();

SHOW SCHEMAS IN DATABASE EQUITY_RESEARCH;
SHOW STAGES IN SCHEMA EQUITY_RESEARCH.RAW;
SHOW TABLES IN SCHEMA EQUITY_RESEARCH.RAW;

-- 10. save
SELECT
    CURRENT_ORGANIZATION_NAME(),
    CURRENT_ACCOUNT_NAME(),
    CURRENT_ACCOUNT(),
    CURRENT_REGION(),
    CURRENT_USER();