# Task 20 — Developer A vs. Developer B

## 1. Same result?
- Rows returned by A: 419,597   
- Rows returned by B: 419,597

so both return the same number of rows



## 2. Actual execution plans
![Developer A plan](screenshots/01-dev-a-actual-plan.png)
![Developer B plan](screenshots/02-dev-b-actual-plan.png)

Both plans have the same shape: two index scans, an Adaptive Join (Left Semi Join), a Sort and a Gather Streams. Developer A wrote `DISTINCT` + `INNER JOIN`, but SQL Server did not run it as an inner join followed by a distinct step.

## 3. Operators

| Operator | Logical operation | Physical operation | What it does here | Why SQL Server chose it |
|---|---|---|---|---|
| Index Scan on `StudentProfiles` (`UQ_Studen…`) | Index Scan | Index Scan (NonClustered) | Reads all 419,597 students (11% of the cost) | There is no WHERE, so every student must be checked. This narrow unique index already holds `Id` and `StudentNumber`, so it is cheaper than the whole table |
| Index Scan on `Enrollments` (`UQ_Enrollm…`) | Index Scan | Index Scan (NonClustered) | Reads all 2,038,870 enrollments (81% of the cost) | The query only needs `StudentId` of each enrollment, and a narrow index that contains it is cheaper than the clustered index |
| Index Seek on `Enrollments` (`IX_Enroll…`) | Index Seek | Index Seek (NonClustered) | **Never executed** (Number of Executions = 0) | It is the nested-loops alternative of the adaptive join. Its 96% cost is an estimate for a branch that was not used |
| Adaptive Join | Left Semi Join | Adaptive Join, ran as **Hash Match** (Actual Join Type = HashMatch), batch mode | Builds a hash table from `StudentProfiles.Id` and probes it with `Enrollments.StudentId`. A student with at least one match is output once | 419,597 rows are far above the adaptive threshold (53,193 rows for A, 48,959 for B), so it used the hash branch. Nested loops would need hundreds of thousands of seeks |
| Sort | Sort | Sort (batch mode, parallel) | Sorts 419,597 rows by `StudentNumber, Id` | The `ORDER BY`. A parallel hash join does not return rows in order |
| Parallelism | Gather Streams | Parallelism | Merges the 8 parallel streams into one and keeps the order (Order By `StudentNumber`) | The plan ran in parallel (degree of parallelism 8) and the result must come out as one sorted stream |
| SELECT | | | Returns the rows. Memory grant 160 MB | |

SQL Server estimated 116,375 rows after the join and the sort, but 419,597 arrived (360%). The estimate was too low, but the memory grant was still large enough: the Worktable lines in STATISTICS IO show 0 reads, so there was no spill.

## 4. Duplicate enrollments
**Developer A (`DISTINCT` + `INNER JOIN`):** an inner join could return one row per enrollment (2,038,870 rows), and `DISTINCT` would normally remove the repeats with an aggregate or a distinct sort. The actual plan has no such operator. SQL Server ran the query as a **Left Semi Join** in the Adaptive Join. The hash table is built from the students, each enrollment row only probes it and marks that the student has a match, and the student is output once. So the join already outputs 419,597 rows (one per student) and not 2,038,870. I believe SQL Server can do this because `s.Id` is the primary key of `StudentProfiles` and it is in the select list: a student can only appear once in the `DISTINCT` result anyway, so "distinct students that join" means the same as "students that have at least one enrollment".

**Developer B (`EXISTS`):** the same operator, the Adaptive Join (Left Semi Join). `EXISTS` only asks whether at least one enrollment exists, so extra enrollments of the same student are ignored and the rows are never multiplied.

## 5. Seek / Scan / Sort / Aggregate

| | Developer A | Developer B |
|---|---|---|
| Index Scan | `StudentProfiles` (`UQ_Studen…`) and `Enrollments` (`UQ_Enrollm…`) | the same two |
| Index Seek | on `Enrollments` (`IX_Enroll…`), but never executed (0 executions) | the same |
| Table Scan | none (all tables have a clustered index) | none |
| Sort | one Sort by `StudentNumber, Id` on 419,597 rows | the same |
| Aggregate | none (no Hash Match Aggregate, no Stream Aggregate, no distinct sort) | none |

## 6. STATISTICS IO and TIME
![Developer A statistics](screenshots/03-dev-a-statistics-io-time.png)
![Developer B statistics](screenshots/04-dev-b-statistics-io-time.png)

These two screenshots are from a cold run (`CHECKPOINT; DBCC DROPCLEANBUFFERS;` before each query).

| | Developer A | Developer B |
|---|---|---|
| `Enrollments`: scan count / logical / physical / read-ahead | 9 / 17,919 / 1 / 17,737 | 9 / 17,919 / 1 / 17,727 |
| `StudentProfiles`: scan count / logical / physical / read-ahead | 9 / 2,343 / 2 / 2,208 | 9 / 2,343 / 2 / 2,208 |
| Worktable | 0 | 0 |
| CPU time (cold) | 1,656 ms | 1,643 ms |
| Elapsed time (cold) | 2,284 ms | 2,274 ms |

- **Scan count 9:** the tables were scanned by 8 parallel threads plus the coordinator thread.
- **Logical reads:** 8 KB pages read from memory. Both queries read 20,262 pages (17,919 + 2,343).
- **Physical and read-ahead reads:** pages read from disk. They appear only on the cold run. SQL Server prefetched almost all of them in big chunks (read-ahead), which is why physical reads are only 1 and 2.
- **Worktable = 0:** no temporary work space was used.
- **CPU and elapsed time:** the two queries are within 10 ms of each other. Elapsed time is higher than CPU time because part of it is waiting (for disk on the cold run and for sending 419,597 rows to the client).

## 7. Five runs after warm-up
Conditions: same query window, actual execution plan off, results discarded, nothing else running. The cache was already warm (physical reads = 0 in all ten runs).

| Run | Order | A elapsed (ms) | B elapsed (ms) |
|-----|-------|----------------|----------------|
| 1 | A → B | 2,206 | 2,276 |
| 2 | B → A | 2,229 | 2,194 |
| 3 | A → B | 2,235 | 2,247 |
| 4 | B → A | 2,250 | 2,421 |
| 5 | A → B | 2,323 | 2,410 |
| Avg | | 2,248.6 | 2,309.6 |

CPU time in the same runs:

| Run | A CPU (ms) | B CPU (ms) |
|-----|------------|------------|
| 1 | 1,609 | 1,705 |
| 2 | 1,515 | 1,517 |
| 3 | 1,766 | 1,610 |
| 4 | 1,610 | 1,655 |
| 5 | 1,529 | 1,484 |
| Avg | 1,605.8 | 1,594.2 |

![Five runs](screenshots/05-five-runs-results.png)

## 8. Comparison

| Metric | Developer A | Developer B |
|---------------------------|-------------|-------------|
| Returned rows | 419,597 | 419,597 |
| Logical reads | 20,262 (17,919 + 2,343) | 20,262 (17,919 + 2,343) |
| Physical reads (cold run) | 3 (1 + 2), read-ahead 19,945 | 3 (1 + 2), read-ahead 19,935 |
| Average CPU time (ms) | 1,605.8 | 1,594.2 |
| Average elapsed time (ms) | 2,248.6 | 2,309.6 |
| Main logical operators | Index Scan x2, Left Semi Join, Sort, Gather Streams | the same |
| Main physical operators | Index Scan (NonClustered) x2, Adaptive Join (ran as Hash Match), Sort, Parallelism | the same |
| Estimated subtree cost | 16.6917 | 16.6914 |
| Final conclusion | Same speed | Same speed |

## 9. Conclusion
On my database **neither query is faster**. Both returned the same 419,597 rows, read the same 20,262 pages, used the same operators and ran in about the same time (average elapsed 2,249 ms for A and 2,310 ms for B, average CPU 1,606 ms and 1,594 ms). The 61 ms elapsed difference (2.7%) is smaller than the variation between runs (A: 2,206 to 2,323 ms, B: 2,194 to 2,421 ms), B was faster in one of the five pairs, and the CPU averages point the other way. I treat it as noise.

The reason is that SQL Server rewrote Developer A's `DISTINCT` + `INNER JOIN` into the same Left Semi Join that Developer B's `EXISTS` uses. A's plan has no aggregate or distinct operator, which supports this. The plan hashes are different, so the plans are not byte-for-byte identical (the estimated costs differ in the fourth decimal, and the adaptive threshold is 53,193 against 48,959 rows), but the operators, row counts and reads are the same.

It will not always stay this way. A depends on the optimizer being able to prove that the rewrite is safe, while B states "does a match exist" directly. The result could flip if:
- The unique key were missing or not selected (for example, `DISTINCT` on columns that can repeat). Then A would have to join all 2,038,870 enrollments and remove duplicates with a Hash Match (Aggregate) or a distinct sort, using more CPU and memory, while B would still use a semi join and be faster.
- A needed a column from `Enrollments`, in which case the two queries would no longer return the same thing.
- The indexes or the data changed. For example, fewer rows reaching the join (a filter on students) would make the adaptive join use the nested-loops branch, or dropping the indexes on `Enrollments` would change the scans.
- The statistics became out of date. Even now the estimate was 116,375 rows against 419,597 actual (360%), and a bigger error could cause a smaller memory grant and a spill to tempdb.

I would still write the `EXISTS` form, because it says exactly what is needed and does not depend on a rewrite.