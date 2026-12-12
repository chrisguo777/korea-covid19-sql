-- Create the database and load the Kaggle CSV files.
-- Run from the repo root with the CSV files in data/:
--   mysql --local-infile=1 -u <user> -p < sql/01_schema_and_load.sql
-- The server also needs: SET GLOBAL local_infile = 1;

CREATE DATABASE IF NOT EXISTS covid19_korea CHARACTER SET utf8mb4;
USE covid19_korea;

DROP VIEW IF EXISTS province_confirmed_total, top20_super_spreaders, age_group_monthly_p,
                    age_threshold_date, high_risk_public_place;
DROP TABLE IF EXISTS patientinfo, timeage, timegender, timeprovince, `case`, region, `time`;

CREATE TABLE `time` (
    `date` DATE PRIMARY KEY, `time` INT, test INT, negative INT,
    confirmed INT, released INT, deceased INT
);
CREATE TABLE timeage (
    `date` DATE, `time` INT, age VARCHAR(10), confirmed INT, deceased INT,
    PRIMARY KEY (`date`, age)
);
CREATE TABLE timegender (
    `date` DATE, `time` INT, sex VARCHAR(10), confirmed INT, deceased INT,
    PRIMARY KEY (`date`, sex)
);
CREATE TABLE timeprovince (
    `date` DATE, `time` INT, province VARCHAR(50), confirmed INT, released INT, deceased INT,
    PRIMARY KEY (`date`, province)
);
CREATE TABLE region (
    code INT PRIMARY KEY, province VARCHAR(50), city VARCHAR(100),
    latitude DOUBLE, longitude DOUBLE,
    elementary_school_count INT, kindergarten_count INT, university_count INT,
    academy_ratio DOUBLE, elderly_population_ratio DOUBLE, elderly_alone_ratio DOUBLE,
    nursing_home_count INT
);
CREATE TABLE `case` (
    case_id INT PRIMARY KEY, province VARCHAR(50), city VARCHAR(100), is_group VARCHAR(10),
    infection_case VARCHAR(200), confirmed INT, latitude DOUBLE NULL, longitude DOUBLE NULL
);
-- Patient IDs go up to 7,000,000,000, so they need BIGINT. INT drops about a third of the rows.
CREATE TABLE patientinfo (
    patient_id BIGINT NOT NULL, sex VARCHAR(10), age VARCHAR(10), country VARCHAR(50),
    province VARCHAR(50), city VARCHAR(100), infection_case VARCHAR(200),
    infected_by BIGINT NULL, contact_number INT NULL,
    symptom_onset_date VARCHAR(20), confirmed_date VARCHAR(20),
    released_date VARCHAR(20), deceased_date VARCHAR(20), state VARCHAR(20)
);

LOAD DATA LOCAL INFILE 'data/Time.csv' INTO TABLE `time`
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\r\n' IGNORE 1 LINES;

LOAD DATA LOCAL INFILE 'data/TimeAge.csv' INTO TABLE timeage
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\r\n' IGNORE 1 LINES;

LOAD DATA LOCAL INFILE 'data/TimeGender.csv' INTO TABLE timegender
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\r\n' IGNORE 1 LINES;

LOAD DATA LOCAL INFILE 'data/TimeProvince.csv' INTO TABLE timeprovince
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\r\n' IGNORE 1 LINES;

LOAD DATA LOCAL INFILE 'data/Region.csv' INTO TABLE region
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\r\n' IGNORE 1 LINES;

-- Many clusters have '-' instead of coordinates. Keep the row and store NULL.
LOAD DATA LOCAL INFILE 'data/Case.csv' INTO TABLE `case`
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\r\n' IGNORE 1 LINES
(case_id, province, city, is_group, infection_case, confirmed, @lat, @lon)
SET latitude  = NULLIF(TRIM(@lat), '-'),
    longitude = NULLIF(TRIM(@lon), '-');

-- infected_by and contact_number: anything that is not a single number becomes NULL.
-- Two contact_number values are 10-digit patient IDs typed in the wrong column; they also become NULL.
-- (One patient has two infectors listed; that link is not used.)
LOAD DATA LOCAL INFILE 'data/PatientInfo.csv' INTO TABLE patientinfo
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\r\n' IGNORE 1 LINES
(patient_id, sex, age, country, province, city, infection_case, @infected_by, @contact_number,
 symptom_onset_date, confirmed_date, released_date, deceased_date, state)
SET infected_by    = IF(TRIM(@infected_by)    REGEXP '^[0-9]+$', TRIM(@infected_by), NULL),
    contact_number = IF(TRIM(@contact_number) REGEXP '^[0-9]{1,6}$', TRIM(@contact_number), NULL);

-- Row counts should match the CSV files.
SELECT 'time' AS table_name, COUNT(*) AS row_count FROM `time`
UNION ALL SELECT 'timeage', COUNT(*) FROM timeage
UNION ALL SELECT 'timegender', COUNT(*) FROM timegender
UNION ALL SELECT 'timeprovince', COUNT(*) FROM timeprovince
UNION ALL SELECT 'region', COUNT(*) FROM region
UNION ALL SELECT 'case', COUNT(*) FROM `case`
UNION ALL SELECT 'patientinfo', COUNT(*) FROM patientinfo;
