--create database MedSynoraDW 
--Financial Analysis by Insurance Plan
select*
from [dbo].[FactCostcleaned]
select Insurance_Plan_Name , count (distinct e.Encounter_ID) as TotalEncounters ,
sum (f.RevenueAmount) as TotalGrossRevenue,
avg (f.RevenueAmount) as AvgGrossRevenue
from FactEncounter as e
join DimInsurance as d
on e.InsuranceKey = d.InsuranceKey
join FactCostcleaned as f
on f.Encounter_ID = e.Encounter_ID
where f.RevenueType = 'totalRevenue'
group by Insurance_Plan_Name
order by TotalGrossRevenue desc

--The Comprehensive Encounter Report
SELECT e.Encounter_ID ,p.First_Name + ' ' + p.Last_Name as Patient_Name,
d.Admission_Diagnosis,dr.Doctor_Name + ' ' + dr.Doctor_Surname as Lead_Doctor,
r.Room_Type,e.Patient_Severity_Score,
round(avg(cast(datediff(day , CheckinDate ,CheckoutDate)as float)),2) as Duration_Days
from FactEncounter as e
JOIN DimPatient as p 
ON e.Patient_ID = p.Patient_ID
JOIN DimDisease d 
ON e.Disease_ID = d.Disease_ID
JOIN DimDoctor dr 
ON e.ResponsibleDoctorID = dr.Doctor_ID
JOIN [DimRoom cleaned] r 
ON e.RoomKey = r.RoomKey
group by e.Encounter_ID ,p.First_Name + ' ' + p.Last_Name ,
d.Admission_Diagnosis,dr.Doctor_Name + ' ' + dr.Doctor_Surname ,
r.Room_Type,e.Patient_Severity_Score

--High-Cost Disease Identification
SELECT 
    d.Admission_Diagnosis,
    d.Medical_Unit,
    ROUND(AVG(c.RevenueAmount), 2) as AvgCost,
    sum (c.RevenueAmount) as TotalGrossCost
FROM FactEncounter e
JOIN DimDisease d 
ON e.Disease_ID = d.Disease_ID
JOIN FactCostcleaned c 
ON e.Encounter_ID = c.Encounter_ID
WHERE c.RevenueType = 'TotalRevenue'
GROUP BY d.Admission_Diagnosis ,  d.Medical_Unit
having sum (c.RevenueAmount) >100000000
ORDER BY AvgCost DESC



-- Top 5 Nationalities of patients
SELECT Top (5)
    Nationality, 
    COUNT(*) AS PatientCount
FROM DimPatient
GROUP BY Nationality
ORDER BY PatientCount DESC

----Disease and Medical Unit Analysis
-- Average disease severity by Medical Unit
SELECT 
  Medical_Unit, 
  AVG (Disease_Severity) AS AvgSeverity,
  COUNT(*) AS DiseaseVariantCount
FROM DimDisease
GROUP BY Medical_Unit
ORDER BY AvgSeverity DESC;
 --Number of doctors by Medical Unit and their average patient capacity
SELECT Medical_Unit,
    COUNT(Doctor_ID) AS TotalDoctors,
    AVG(Max_Patient_Count) AS AvgMaxCapacity
FROM DimDoctor
GROUP BY Medical_Unit
ORDER BY TotalDoctors DESC;

--Additional Service Popularity
-- Most frequently used additional services
SELECT 
    S.ServiceName, 
    COUNT(B.Encounter_ID) AS TotalUsage
FROM BridgeEncounterAdditionalService B
JOIN DimAdditionalService S 
ON B.AdditionalServiceID = S.AdditionalServiceID
GROUP BY S.ServiceName
ORDER BY TotalUsage DESC;
--Encounter Complexity (Doctors per Case)
-- Average number of doctors assigned per encounter
WITH DoctorsPerEncounter AS (
    SELECT Encounter_ID, COUNT(Doctor_ID) as DoctorCount
    FROM BridgeEncounterDoctor
    GROUP BY Encounter_ID
)
SELECT 
    AVG(DoctorCount) AS AvgDoctorsPerEncounter,
    MAX(DoctorCount) AS MaxDoctorsForSingleCase
FROM DoctorsPerEncounter;

--Clinical Efficiency: Length of Stay (LOS) vs. Severity
SELECT 
    CASE 
        WHEN Patient_Severity_Score < 30 THEN 'Low (0-30)'
        WHEN Patient_Severity_Score < 60 THEN 'Medium (30-60)'
        ELSE 'High (60+)' 
    END AS SeverityBucket,
    count (*) as CaseCount,
    round (avg (cast(datediff (day ,CheckinDate,CheckoutDate) as float)), 2) as AvgLOS
 from FactEncounter
 group by CASE 
        WHEN Patient_Severity_Score < 30 THEN 'Low (0-30)'
        WHEN Patient_Severity_Score < 60 THEN 'Medium (30-60)'
        ELSE 'High (60+)' 
    END 
order by AvgLOS desc;

 
with DoctorTable as (
     SELECT 
           Encounter_ID,
           COUNT(Doctor_ID) as DoctorCount
     FROM BridgeEncounterDoctor
     GROUP BY Encounter_ID
 ) 
SELECT 
    AVG(DoctorCount) AS AvgDoctorsPerEncounter,
    MAX(DoctorCount) AS MaxDoctorsForSingleCase
FROM DoctorTable;
SELECT TOP (10) *
FROM (
SELECT 
   Encounter_ID,
   COUNT(Doctor_ID) as DoctorCount
  FROM BridgeEncounterDoctor
  GROUP BY Encounter_ID
 ) AS DoctorTable



--Room Type Utilization & Complexity
select r.Room_Type,count (e.Encounter_ID) as UsageCount,
round(avg(cast(datediff(day , CheckinDate ,CheckoutDate)as float)),2) as AvgLOS
from FactEncounter as e
join [DimRoom cleaned] as r
on e.RoomKey = r.RoomKey
group by r.Room_Type
order by AvgLOS desc

--Clinical Interventions: Treatment Mix
SELECT 
    Treatment_Type,
    COUNT(*) as TotalPerformed,
    AVG(Drug_Boxes_Used) as AvgDrugBoxes,
    AVG(Therapy_Sessions) as AvgTherapySessions
FROM [DimTreatmentcleaned ]
GROUP BY Treatment_Type
ORDER BY TotalPerformed DESC;


--Financial Performance by Clinical Seniority
SELECT 
    dr."Medical_Unit",
    dr."Doctor_Title",
    COUNT(e.Encounter_ID) as Total_Encounters,
    ROUND(AVG(c.RevenueAmount), 2) as Avg_Total_Cost
FROM FactEncounter e
JOIN DimDoctor dr ON e.ResponsibleDoctorID = dr.Doctor_ID
JOIN FactCostcleaned c ON e.Encounter_ID = c.Encounter_ID
WHERE c.RevenueType = 'TotalRevenue'
GROUP BY dr."Medical_Unit", dr."Doctor_Title"
ORDER BY Avg_Total_Cost DESC;

SELECT 
    Doctor_Count,
    COUNT(e.Encounter_ID) as Number_of_Cases,
    ROUND(AVG(e.Patient_Severity_Score), 2) as Avg_Severity,
    ROUND(AVG(c.RevenueAmount), 2) as Avg_Cost
FROM FactEncounter e
JOIN (
    SELECT Encounter_ID, COUNT(Doctor_ID) as Doctor_Count
    FROM BridgeEncounterDoctor
    GROUP BY Encounter_ID
) b ON e.Encounter_ID = b.Encounter_ID
JOIN FactCostcleaned c ON e.Encounter_ID = c.Encounter_ID
WHERE c.RevenueType = 'TotalRevenue'
GROUP BY Doctor_Count;

