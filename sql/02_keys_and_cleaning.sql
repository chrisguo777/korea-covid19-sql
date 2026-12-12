-- Add keys and clean province / city values that do not exist in the region table.
USE covid19_korea;

-- patient_id has one duplicate in the source file, so use a surrogate primary key.
ALTER TABLE patientinfo
ADD COLUMN patient_key INT NOT NULL AUTO_INCREMENT PRIMARY KEY FIRST,
ADD INDEX idx_patient_id (patient_id),
ADD INDEX idx_infected_by (infected_by);

ALTER TABLE timeage
ADD CONSTRAINT fk_timeage_time FOREIGN KEY (`date`) REFERENCES `time`(`date`);

ALTER TABLE timegender
ADD CONSTRAINT fk_timegender_time FOREIGN KEY (`date`) REFERENCES `time`(`date`);

ALTER TABLE timeprovince
ADD CONSTRAINT fk_timeprovince_time FOREIGN KEY (`date`) REFERENCES `time`(`date`);

ALTER TABLE region
ADD UNIQUE KEY uk_region_province_city (province, city);

-- How many patients have a province / city pair that is not in region?
SELECT COUNT(*) AS bad_rows
FROM patientinfo p
LEFT JOIN region r
  ON p.province = r.province
 AND p.city = r.city
WHERE r.province IS NULL;

SET SQL_SAFE_UPDATES = 0;

UPDATE patientinfo p
LEFT JOIN region r
  ON p.province = r.province
 AND p.city = r.city
SET p.province = NULL,
    p.city     = NULL
WHERE r.province IS NULL;

ALTER TABLE patientinfo
ADD CONSTRAINT fk_patient_region
FOREIGN KEY (province, city) REFERENCES region (province, city);
