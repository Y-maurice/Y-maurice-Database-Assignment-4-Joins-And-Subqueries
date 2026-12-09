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



