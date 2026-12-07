-- task 01
SELECT

	C.Code,
	UPPER(C.Title) AS Title,
	d.Name AS department,
	CAST(C.CreditHours AS INT) AS [Credit Hours],
	c.Price

FROM academic.Courses AS C
JOIN academic.Departments AS d
ON c.DepartmentId = d.Id

WHERE C.IsActive = 1

ORDER BY c.Price DESC , c.Code 


-- task 02
SELECT 

	d.Code AS [Dept Code]
	,d.Name AS Department,
	c.Code AS [Course Code]
	, COALESCE(c.Title, N'NO Courses Available') AS [Course]

FROM academic.Departments AS d
LEFT JOIN academic.Courses AS c
ON d.Id = c.DepartmentId

ORDER BY d.Code , c.Title 

-- task 03

SELECT 

sp.StudentNumber AS [Student No],
u.FirstName + N' ' + u.LastName AS [Full Name],
u.Email,
COALESCE(u.PhoneNumber, N'Not Provided') AS Phone,
sp.AdmissionDate AS Admitted,
DATEDIFF(DAY,sp.AdmissionDate,SYSUTCDATETIME()) AS [Days Since Admission],
sp.CurrentGpa AS GPA

FROM [identity].StudentProfiles AS sp
LEFT JOIN [identity].Users AS u
ON sp.UserId = u.UserId 
ORDER BY sp.AdmissionDate DESC, sp.StudentNumber 


-- task 04

SELECT  c.Code AS Code,
		c.Title AS Course,
        CAST(c.CreditHours AS INT) AS CreditHours,
		c.Price AS Price
FROM academic.Courses AS c
LEFT JOIN content.CourseModules AS cm ON cm.CourseId = c.Id   -- keeps every course; no module = NULLs in cm
WHERE c.IsActive = 1
  AND cm.Id IS NULL
ORDER BY CreditHours DESC, Course 



