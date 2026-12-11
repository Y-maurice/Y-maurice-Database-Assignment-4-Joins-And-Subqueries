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


-- task 05


SELECT 

	sp.StudentNumber AS [Student No],
	i.InvoiceNumber AS Invoice,
	i.TotalAmount AS Total,
	i.PaidAmount AS Paid,
	i.TotalAmount - i.PaidAmount AS Remaining,
	 CONVERT(VARCHAR(16), i.DueAtUtc, 120)  AS [Due(UTC)],
	DATEDIFF(DAY, SYSUTCDATETIME(), i.DueATUtc) AS  [Days Until Due]

FROM finance.Invoices AS i
JOIN [identity].StudentProfiles AS sp
ON i.StudentId = sp.Id
WHERE i.PaidAmount < i.TotalAmount
ORDER BY Remaining DESC, Invoice

-- task 06

select * from finance.Payments

SELECT

i.InvoiceNumber AS Invoice,
i.TotalAmount AS [Invoice Total],
COALESCE(p.Amount,0) AS Payment,
p.PaidAtUtc AS [Paid At(UTC)],

Status = CASE 
			WHEN p.id is NULL THEN 'No Qualifying Payment'
			ELSE 'Payment Recorded'
			END
FROM finance.Invoices AS i
LEFT JOIN finance.Payments AS p
ON i.Id = p.InvoiceId AND p.Amount >= 500

-- task 07

SELECT

	c.Title AS Course,
	c.Code+'-'+s.SectionCode AS Section,
	t.Name AS Term,
	s.Capacity AS Seats,
	DATEDIFF(DAY, t.StartDate,t.EndDate) AS [Term Length(days)]


FROM delivery.Sections AS S
JOIN academic.Courses AS c
ON s.CourseId = c.Id
JOIN delivery.AcademicTerms AS t
ON s.TermId = t.Id
WHERE c.IsActive = 1                              -- only open courses
ORDER BY t.StartDate DESC,Section ASC;  

-- task 08

SELECT

	sp.StudentNumber AS [Student No],
	u.FirstName + ' ' + u.LastName AS [Full Name],
	s.SectionCode AS Section,
	e.EnrolledAtUtc AS [Enrolled At (UTC)],
	e.FinalScore AS [Final Score],
	COALESCE(e.FinalGrade, 'Pending') AS Grade

FROM delivery.Enrollments AS e
JOIN delivery.Sections AS s
ON e.SectionId = s.Id
JOIN [identity].StudentProfiles AS sp
ON e.StudentId = sp.Id
JOIN [identity].Users AS u
ON u.Id = sp.UserId
ORDER BY [Final Score] DESC, [Student No]


-- task 09

SELECT

c.Title AS Course,
cm.Title AS Module,
l.Title AS Lesson,
COALESCE(l.EstimatedMinutes,0) AS Minutes,
	CASE
		WHEN cm.id IS NULL THEN 'Module Missing'
		WHEN l.id IS NULL THEN 'Lesson Missing'
		WHEN l.IsPublished = 0 THEN 'Draft'
		ELSE 'Ready'
	END AS Status

FROM academic.Courses AS c
LEFT JOIN content.CourseModules AS cm
ON c.id = cm.CourseId
LEFT JOIN content.Lessons AS l
ON l.ModuleId = cm.Id
ORDER BY c.Title, c.Id, cm.SortOrder, l.SortOrder


-- task 10

SELECT 

	ip.EmployeeNumber AS [Employee No],
	u.FirstName + ' ' + u.LastName AS Instructor,
	ip.AcademicTitle AS Title,
	c.Title AS Course,
	s.SectionCode  AS Section,
	DATEDIFF(MONTH, ip.HireDate, SYSUTCDATETIME()) AS MonthsOfService,
	CASE WHEN si.IsPrimary = 1 THEN N'lead Instructor'
		 ELSE 'Supporting Instructor' END AS Responsiblity

FROM [identity].InstructorProfiles AS ip
JOIN [identity].Users AS u
ON ip.UserId = u.Id
JOIN delivery.SectionInstructors AS si
ON u.Id = InstructorId
JOIN delivery.Sections AS s 
ON s.Id = si.SectionId
JOIN academic.Courses AS c
ON c.Id = s.CourseId
ORDER BY MonthsOfService DESC, Instructor DESC


-- task 11

SELECT

	sp.StudentNumber AS [Student No],
	u.FirstName + ' ' + u.LastName AS Name,
	c.Code AS Code,
	c.Title AS Course,
	s.SectionCode AS Section,
	c.PassingScore AS [Pass Mark],
	e.FinalScore AS Score,
	e.FinalScore - c.PassingScore AS [Difference],

	    CASE WHEN e.FinalScore IS NULL               THEN 'Pending'
             WHEN e.FinalScore >= c.PassingScore     THEN 'Passed'  
             ELSE 'Failed'
        END    AS Result

FROM delivery.Enrollments AS e
INNER JOIN [identity].StudentProfiles AS sp ON sp.Id = e.StudentId     
INNER JOIN [identity].Users AS u            ON u.Id  = sp.UserId
INNER JOIN delivery.Sections AS s           ON s.Id  = e.SectionId
INNER JOIN academic.Courses AS c            ON c.Id  = s.CourseId
ORDER BY Course, Score DESC

-- task 12

SELECT  
		c.Title   AS Course,
        s.SectionCode AS Section,
        s.Capacity AS Capacity,
        COUNT(*) AS SeatsTaken,
        s.Capacity - COUNT(*)  AS SeatsLeft,
       CAST(100.0 * COUNT(*) / NULLIF(s.Capacity, 0) AS DECIMAL(10,2)) AS OccupancyPercent
FROM    delivery.Sections      AS s
JOIN    academic.Courses       AS c  ON c.Id = s.CourseId
JOIN    delivery.Enrollments   AS e  ON e.SectionId = s.Id
JOIN    ref.EnrollmentStatuses AS st ON st.Id = e.EnrollmentStatusId
                                    AND st.CountsTowardCapacity = 1
WHERE   c.IsActive = 1
GROUP BY s.Id, c.Title, s.SectionCode, s.Capacity
HAVING  COUNT(*) >= 20
ORDER BY OccupancyPercent DESC, s.SectionCode ASC, c.Title ASC

-- Task 13
SELECT  c.Code AS Code,
        c.Title  AS Course,
        COUNT(*) AS Graded,
        MAX(e.FinalScore) AS Highest,
        MIN(e.FinalScore) AS Lowest,
        CAST(AVG(e.FinalScore) AS decimal(10,2)) AS Average,
        SUM(CASE WHEN e.FinalScore >= c.PassingScore THEN 1 ELSE 0 END) AS Passed,
        SUM(CASE WHEN e.FinalScore <  c.PassingScore THEN 1 ELSE 0 END) AS Failed
FROM academic.Courses AS c
INNER JOIN delivery.Sections AS s    ON s.CourseId  = c.Id
INNER JOIN delivery.Enrollments AS e ON e.SectionId = s.Id
WHERE e.FinalScore IS NOT NULL                         
GROUP BY c.Id, c.Code, c.Title, c.PassingScore
HAVING COUNT(*) >= 10 AND AVG(e.FinalScore) >= 85     
ORDER BY Average DESC, Code ASC;

-- task 14

SELECT 
		YEAR(e.EnrolledAtUtc) AS Year,
        MONTH(e.EnrolledAtUtc) AS MonthNumber,
        FORMAT(DATEFROMPARTS(YEAR(e.EnrolledAtUtc), MONTH(e.EnrolledAtUtc), 1), 'MMMM', 'en-US') AS Month,
        COUNT(*) AS Enrollments,
        COUNT(DISTINCT e.StudentId) AS Students,
        COUNT(DISTINCT s.CourseId)  AS Courses

FROM    delivery.Enrollments AS e
JOIN    delivery.Sections    AS s ON s.Id = e.SectionId
WHERE   e.EnrolledAtUtc >= DATEFROMPARTS(YEAR(SYSUTCDATETIME()),     1, 1)
  AND   e.EnrolledAtUtc <  DATEFROMPARTS(YEAR(SYSUTCDATETIME()) + 1, 1, 1)
GROUP BY YEAR(e.EnrolledAtUtc), MONTH(e.EnrolledAtUtc)
HAVING  COUNT(*) >= 20
ORDER BY Year ASC, MonthNUmber ASC;

-- task 15
SELECT 
		c.Code  AS Code,
        c.Title AS Course,
        c.Price AS Price,
		'EGP'   AS Currency

FROM    academic.Courses AS c
WHERE   c.IsActive = 1
  AND   c.Price > (SELECT AVG(Price) FROM academic.Courses WHERE IsActive = 1)
ORDER BY c.Price DESC, c.Code ASC;


-- Task 16
SELECT
		c.Code AS Code,
        c.Title AS Course,
        c.CreditHours AS [Credit Hours],
        CAST(c.Price AS INT) AS Price
FROM    academic.Courses AS c
WHERE   c.IsActive = 1
  AND   c.CreditHours IN (SELECT DISTINCT TOP (2) CreditHours   
                          FROM   academic.Courses
                          WHERE  IsActive = 1
                          ORDER BY CreditHours DESC)
ORDER BY c.CreditHours DESC, c.Price DESC, c.Code ASC;


-- Task 17
SELECT  c.Code                          AS Code,
        c.Title                         AS Course,
        CAST(c.CreditHours AS INT)      AS CreditHours,
        CAST(c.Price AS DECIMAL(10,2))  AS Price
FROM academic.Courses AS c
WHERE c.IsActive = 1
  AND c.Price = (SELECT MAX(c2.Price)                          
                 FROM academic.Courses AS c2
                 WHERE c2.IsActive = 1
                   AND c2.Price < (SELECT MAX(c3.Price)        
                                   FROM academic.Courses AS c3
                                   WHERE c3.IsActive = 1))
ORDER BY c.CreditHours DESC, c.Title ASC, c.Code ASC;


-- Task 18
SELECT  UPPER(d.Name)                   AS Department,   
        c.Code                          AS Code,
        c.Title                         AS Title,
        CAST(c.Price AS DECIMAL(10,2))  AS Price,
        'EGP'                           AS Currency
FROM academic.Courses AS c
INNER JOIN academic.Departments AS d ON d.Id = c.DepartmentId
WHERE c.IsActive = 1
  AND NOT EXISTS (SELECT 1
                  FROM academic.Courses AS c2
                  WHERE c2.DepartmentId = c.DepartmentId  
                    AND c2.IsActive = 1                    
                    AND c2.Price > c.Price)                
ORDER BY d.Name ASC, c.Title ASC, c.Code ASC;


-- Task 19
SELECT  d.Name AS Department,
        COUNT(*) AS GradedCourses,
        CAST(AVG(ca.CourseAverage) AS DECIMAL(10,2))  AS DepartmentAverage
FROM (SELECT s.CourseId,
             AVG(e.FinalScore) AS CourseAverage          -- one average per course
      FROM delivery.Enrollments AS e
      INNER JOIN delivery.Sections AS s ON s.Id = e.SectionId
      WHERE e.FinalScore IS NOT NULL                     
      GROUP BY s.CourseId) AS ca
INNER JOIN academic.Courses AS c     ON c.Id = ca.CourseId
INNER JOIN academic.Departments AS d ON d.Id = c.DepartmentId
GROUP BY d.Id, d.Name                                    -- average of the course averages
ORDER BY DepartmentAverage DESC, Department ASC;

