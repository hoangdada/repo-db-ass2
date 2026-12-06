USE bk_db_ass2;
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;

IF EXISTS (SELECT 1 FROM Department)
BEGIN
    PRINT N'Database bk_db_ass2 already contains seed data. Skipping.';
    RETURN;
END

BEGIN TRANSACTION;

SET IDENTITY_INSERT Department ON;

INSERT INTO Department (ID, Name, Hotline)
VALUES
    (1, N'Faculty of Computer Science and Engineering', '02838647256'),
    (2, N'Faculty of Applied Science', '02838637773'),
    (3, N'Faculty of Electrical and Electronics Engineering', '02838654357'),
    (4, N'School of Industrial Management', '02838647257'),
    (5, N'Faculty of Mechanical Engineering', '02873014183'),
    (6, N'Faculty of Chemical Engineering', '02822146888');

SET IDENTITY_INSERT Department OFF;

SET IDENTITY_INSERT Person ON;

INSERT INTO Person (
    ID, Email, Password_Hash, Phone_Number,
    First_Name, Middle_Name, Last_Name,
    Specialty, Country, Birthday, Department_ID
)
VALUES
    (1,  'ttanh@hcmut.edu.vn',           '$2b$10$hcmutSeedHashTeacher01aBcDeFgHiJkLmNoPqRsTuVwXyZ01234', '0901000001', N'Anh',    N'Tuấn',      N'Trương',   N'Database Systems',                     N'Vietnam', '1975-03-15', 1),
    (2,  'dhaduc@hcmut.edu.vn',          '$2b$10$hcmutSeedHashTeacher02aBcDeFgHiJkLmNoPqRsTuVwXyZ01234', '0901000002', N'Đức',    N'Huỳnh Anh', N'Dương',    N'Software Engineering',                 N'Vietnam', '1990-08-20', 1),
    (3,  'ptan@hcmut.edu.vn',            '$2b$10$hcmutSeedHashTeacher03aBcDeFgHiJkLmNoPqRsTuVwXyZ01234', '0901000003', N'An',     N'Thành',     N'Phan',     N'Applied Calculus',                     N'Vietnam', '1972-11-10', 2),
    (4,  'nddung@hcmut.edu.vn',          '$2b$10$hcmutSeedHashTeacher04aBcDeFgHiJkLmNoPqRsTuVwXyZ01234', '0901000004', N'Dũng',   N'Đức',       N'Nguyễn',   N'Computer Science',                     N'Vietnam', '1974-05-05', 1),
    (5,  'fbaldacci@hcmut.edu.vn',       '$2b$10$hcmutSeedHashTeacher05aBcDeFgHiJkLmNoPqRsTuVwXyZ01234', '0901000005', N'Fabien', NULL,         N'Baldacci', N'Artificial Intelligence',              N'France',  '1982-06-18', 1),
    (6,  'nbnguyen@hcmut.edu.vn',        '$2b$10$hcmutSeedHashTeacher06aBcDeFgHiJkLmNoPqRsTuVwXyZ01234', '0901000006', N'Nguyên', N'Bắc',       N'Nguyễn',   N'Industrial Systems Management',        N'Vietnam', '1980-01-25', 4),
    (7,  'hoang.luong240101@hcmut.edu.vn', '$2b$10$hcmutSeedHashStudent07aBcDeFgHiJkLmNoPqRsTuVwXyZ01234', '0351000001', N'Hoàng',  N'Thế',       N'Lương',    N'Computer Science',                     N'Vietnam', '2006-02-01', 1),
    (8,  'khoi.hoang240202@hcmut.edu.vn',  '$2b$10$hcmutSeedHashStudent08aBcDeFgHiJkLmNoPqRsTuVwXyZ01234', '0351000002', N'Khôi',   N'Lâm Đăng',  N'Hoàng',    N'Computer Science',                     N'Vietnam', '2006-04-12', 1),
    (9,  'viet.nguyen240303@hcmut.edu.vn', '$2b$10$hcmutSeedHashStudent09aBcDeFgHiJkLmNoPqRsTuVwXyZ01234', '0351000003', N'Việt',   N'Quốc',      N'Nguyễn',   N'Computer Engineering',                 N'Vietnam', '2006-05-19', 1),
    (10, 'tuan.van230404@hcmut.edu.vn',    '$2b$10$hcmutSeedHashStudent10aBcDeFgHiJkLmNoPqRsTuVwXyZ01234', '0351000004', N'Tuấn',   N'Lộc',       N'Văn',      N'Electrical and Electronics Engineering', N'Vietnam', '2005-08-22', 3),
    (11, 'lan.tran240505@hcmut.edu.vn',    '$2b$10$hcmutSeedHashStudent11aBcDeFgHiJkLmNoPqRsTuVwXyZ01234', '0351000005', N'Lan',    N'Thị',       N'Trần',     N'Computer Science',                     N'Vietnam', '2006-03-14', 1),
    (12, 'quan.pham240606@hcmut.edu.vn',   '$2b$10$hcmutSeedHashStudent12aBcDeFgHiJkLmNoPqRsTuVwXyZ01234', '0351000006', N'Quân',   N'Minh',      N'Phạm',     N'Computer Engineering',                 N'Vietnam', '2006-07-08', 1),
    (13, 'tram.le240707@hcmut.edu.vn',     '$2b$10$hcmutSeedHashStudent13aBcDeFgHiJkLmNoPqRsTuVwXyZ01234', '0351000007', N'Trâm',   N'Ngọc Bảo',  N'Lê',       N'Computer Science',                     N'Vietnam', '2006-09-25', 1),
    (14, 'huy.do240808@hcmut.edu.vn',      '$2b$10$hcmutSeedHashStudent14aBcDeFgHiJkLmNoPqRsTuVwXyZ01234', '0351000008', N'Huy',    N'Gia',       N'Đỗ',       N'Chemical Engineering',                 N'Vietnam', '2006-11-03', 6),
    (15, 'vy.vu240909@hcmut.edu.vn',       '$2b$10$hcmutSeedHashStudent15aBcDeFgHiJkLmNoPqRsTuVwXyZ01234', '0351000009', N'Vy',     N'Thảo',      N'Vũ',       N'Mechanical Engineering',               N'Vietnam', '2006-06-17', 5),
    (16, 'khanh.bui241010@hcmut.edu.vn',   '$2b$10$hcmutSeedHashStudent16aBcDeFgHiJkLmNoPqRsTuVwXyZ01234', '0351000010', N'Khánh',  N'Quốc',      N'Bùi',      N'Applied Mathematics',                  N'Vietnam', '2006-09-02', 2);

SET IDENTITY_INSERT Person OFF;

INSERT INTO Teacher (ID, Academic_Rank, Qualification)
VALUES
    (1, N'Associate Professor', N'PhD'),
    (2, N'None',                N'Master'),
    (3, N'Associate Professor', N'PhD'),
    (4, N'Professor',           N'PhD'),
    (5, N'None',                N'PhD'),
    (6, N'None',                N'PhD');

INSERT INTO Student (ID, Academic_Year)
VALUES
    (7,  2024),
    (8,  2024),
    (9,  2024),
    (10, 2023),
    (11, 2024),
    (12, 2024),
    (13, 2024),
    (14, 2024),
    (15, 2024),
    (16, 2024);

INSERT INTO Course (Code, Title, Number_Of_Credits, Syllabus, Department_ID)
VALUES
    ('CO1005', N'Introduction to Computing', 3, N'Overview of computer systems, data representation, algorithmic thinking, and basic programming.', 1),
    ('CO1007', N'Discrete Structures for Computing', 4, N'Propositional logic, predicates, sets, relations, graphs, trees, and Boolean algebra in computing.', 1),
    ('CO1027', N'Programming Fundamentals', 3, N'C++ syntax, pointers, dynamic memory allocation, recursion, object-oriented programming, and modular design.', 1),
    ('CO2003', N'Data Structures and Algorithms', 4, N'Linked lists, stacks, queues, binary search trees, AVL trees, hash tables, graphs, and sorting algorithms.', 1),
    ('CO2013', N'Database Systems', 4, N'EERD modeling, relational model, relational algebra, normalization, SQL, stored procedures, triggers, and transaction management.', 1),
    ('CO2017', N'Operating Systems', 3, N'Processes, threads, CPU scheduling, synchronization, deadlocks, memory management, and file systems.', 1),
    ('CO3001', N'Software Engineering', 3, N'Software development lifecycle, requirements specification, system architecture, UML design, testing, and maintenance.', 1),
    ('CO3061', N'Introduction to Artificial Intelligence', 3, N'Informed search, constraint satisfaction problems, logic, probabilistic reasoning, and machine learning fundamentals.', 1),
    ('CO3093', N'Computer Networks', 3, N'TCP/IP network architecture, socket programming, application layer, transport layer, network layer, and data link layer.', 1),
    ('MT1003', N'Calculus 1', 4, N'Limits, derivatives, single-variable integrals, first-order and second-order differential equations.', 2),
    ('MT1005', N'Calculus 2', 4, N'Multivariable functions, multiple integrals, line integrals, surface integrals, and infinite series.', 2),
    ('CH1003', N'General Chemistry', 3, N'Atomic structure, chemical bonding, chemical thermodynamics, chemical kinetics, and electrolyte solutions.', 6);

INSERT INTO Is_Prerequisite_To (Pre_Course_Code, Post_Course_Code)
VALUES
    ('CO1005', 'CO1027'),
    ('CO1027', 'CO2003'),
    ('CO1007', 'CO2003'),
    ('CO2003', 'CO2013'),
    ('CO2003', 'CO3061'),
    ('CO2013', 'CO3001'),
    ('MT1003', 'MT1005');

INSERT INTO Session (Course_Code, Semester, Education_Program, Number_Order, Teacher_ID)
VALUES
    ('CO1005', '241', 'CLC',  'CC01', 4),
    ('MT1003', '241', 'CLC',  'CC01', 3),
    ('CO1005', '242', 'CLC',  'CC02', 4),
    ('CO1027', '242', 'CLC',  'CC01', 4),
    ('CO1007', '242', 'CLC',  'CC01', 6),
    ('MT1005', '242', 'DT',   'DT01', 3),
    ('CO1027', '251', 'CLC',  'CC01', 4),
    ('CO1007', '251', 'CLC',  'CC01', 6),
    ('CO2003', '251', 'CLC',  'CC03', 4),
    ('CO2003', '252', 'CLC',  'CC01', 4),
    ('CO2013', '252', 'CLC',  'CC01', 1),
    ('CO2017', '252', 'CLC',  'CC01', 5),
    ('CO2013', '261', 'CLC',  'CC01', 1),
    ('CO2013', '261', 'CLC',  'CC06', 1),
    ('CO3001', '261', 'CLC',  'CC01', 2),
    ('CO3061', '261', 'CLC',  'CC01', 5),
    ('CO3093', '261', 'CQ',   'L01',  4),
    ('CH1003', '261', 'KSTN', 'TN01', 6);

INSERT INTO Weekly_Schedule (
    Course_Code, Semester, Education_Program, Number_Order,
    Day, Start_Time, Duration, Classroom
)
VALUES
    ('CO1005', '241', 'CLC',  'CC01', 'Monday',    '07:00:00', 100, 'B4-201'),
    ('MT1003', '241', 'CLC',  'CC01', 'Tuesday',   '07:00:00', 150, 'H1-201'),
    ('CO1005', '242', 'CLC',  'CC02', 'Monday',    '09:00:00', 100, 'B4-201'),
    ('CO1027', '242', 'CLC',  'CC01', 'Wednesday', '07:00:00', 150, 'C6-302'),
    ('CO1007', '242', 'CLC',  'CC01', 'Thursday',  '12:00:00', 150, 'H6-305'),
    ('MT1005', '242', 'DT',   'DT01', 'Friday',    '07:00:00', 150, 'H1-201'),
    ('CO1027', '251', 'CLC',  'CC01', 'Tuesday',   '07:00:00', 150, 'C6-302'),
    ('CO1007', '251', 'CLC',  'CC01', 'Wednesday', '12:00:00', 150, 'H6-305'),
    ('CO2003', '251', 'CLC',  'CC03', 'Thursday',  '09:00:00', 150, 'B1-306'),
    ('CO2003', '252', 'CLC',  'CC01', 'Monday',    '14:00:00', 150, 'B1-306'),
    ('CO2013', '252', 'CLC',  'CC01', 'Wednesday', '07:00:00', 150, 'C4-304'),
    ('CO2017', '252', 'CLC',  'CC01', 'Tuesday',   '14:00:00', 110, 'C4-304'),
    ('CO2013', '261', 'CLC',  'CC01', 'Monday',    '07:00:00', 120, 'C4-304'),
    ('CO2013', '261', 'CLC',  'CC06', 'Monday',    '09:00:00', 100, 'C6-PM1'),
    ('CO3001', '261', 'CLC',  'CC01', 'Tuesday',   '12:00:00', 150, 'B4-201'),
    ('CO3061', '261', 'CLC',  'CC01', 'Wednesday', '14:00:00', 150, 'B1-306'),
    ('CO3093', '261', 'CQ',   'L01',  'Thursday',  '16:00:00', 150, 'C6-302'),
    ('CH1003', '261', 'KSTN', 'TN01', 'Friday',    '18:00:00', 120, 'H1-201');

INSERT INTO Enrolls (
    Student_ID, Course_Code, Semester, Education_Program, Number_Order, Final_Score
)
VALUES
    (7,  'CO1005', '241', 'CLC',  'CC01', 8.50),
    (7,  'MT1003', '241', 'CLC',  'CC01', 8.50),
    (7,  'CO1027', '242', 'CLC',  'CC01', 8.80),
    (7,  'CO1007', '242', 'CLC',  'CC01', 8.20),
    (7,  'MT1005', '242', 'DT',   'DT01', 8.00),
    (7,  'CO2003', '251', 'CLC',  'CC03', 9.00),
    (7,  'CO2017', '252', 'CLC',  'CC01', 8.60),
    (7,  'CO2013', '261', 'CLC',  'CC06', NULL),
    (7,  'CO3093', '261', 'CQ',   'L01',  NULL),
    (8,  'CO1005', '241', 'CLC',  'CC01', 8.00),
    (8,  'CO1027', '242', 'CLC',  'CC01', 8.20),
    (8,  'CO1007', '242', 'CLC',  'CC01', 7.80),
    (8,  'CO2003', '251', 'CLC',  'CC03', 8.40),
    (8,  'CO2017', '252', 'CLC',  'CC01', 7.90),
    (8,  'CO2013', '261', 'CLC',  'CC06', NULL),
    (8,  'CO3061', '261', 'CLC',  'CC01', NULL),
    (8,  'CO3093', '261', 'CQ',   'L01',  NULL),
    (9,  'CO1005', '241', 'CLC',  'CC01', 7.60),
    (9,  'CO1027', '242', 'CLC',  'CC01', 7.40),
    (9,  'CO1007', '242', 'CLC',  'CC01', 7.00),
    (9,  'CO2003', '251', 'CLC',  'CC03', 7.50),
    (9,  'CO2017', '252', 'CLC',  'CC01', NULL),
    (9,  'CO2013', '261', 'CLC',  'CC06', NULL),
    (10, 'CO1005', '241', 'CLC',  'CC01', 8.90),
    (10, 'CO1027', '242', 'CLC',  'CC01', 8.60),
    (10, 'CO1007', '242', 'CLC',  'CC01', 8.40),
    (10, 'CO2003', '251', 'CLC',  'CC03', 8.70),
    (10, 'CO2013', '252', 'CLC',  'CC01', 8.25),
    (10, 'CO2013', '261', 'CLC',  'CC06', NULL),
    (10, 'CO3001', '261', 'CLC',  'CC01', NULL),
    (11, 'CO1005', '241', 'CLC',  'CC01', 3.50),
    (11, 'MT1003', '241', 'CLC',  'CC01', 4.00),
    (11, 'CO1005', '242', 'CLC',  'CC02', 7.50),
    (11, 'CO1027', '251', 'CLC',  'CC01', 7.20),
    (11, 'CO1007', '251', 'CLC',  'CC01', 6.80),
    (11, 'CO2003', '252', 'CLC',  'CC01', 7.00),
    (11, 'CO2013', '261', 'CLC',  'CC06', NULL),
    (12, 'CO1005', '241', 'CLC',  'CC01', 5.50),
    (12, 'MT1003', '241', 'CLC',  'CC01', 5.20),
    (12, 'CO1027', '242', 'CLC',  'CC01', 6.00),
    (12, 'CO1007', '242', 'CLC',  'CC01', 5.80),
    (12, 'CO2003', '251', 'CLC',  'CC03', 6.20),
    (12, 'CO2013', '261', 'CLC',  'CC06', NULL),
    (13, 'CO1005', '241', 'CLC',  'CC01', 8.20),
    (13, 'CO1027', '242', 'CLC',  'CC01', 8.40),
    (13, 'CO1007', '242', 'CLC',  'CC01', 8.10),
    (13, 'CO2003', '251', 'CLC',  'CC03', 8.30),
    (13, 'CO2013', '261', 'CLC',  'CC01', NULL),
    (14, 'CO1007', '242', 'CLC',  'CC01', 7.50),
    (14, 'CH1003', '261', 'KSTN', 'TN01', NULL),
    (15, 'CO1005', '241', 'CLC',  'CC01', 7.80),
    (15, 'CO1027', '242', 'CLC',  'CC01', 7.60),
    (15, 'CO1007', '242', 'CLC',  'CC01', 7.90),
    (15, 'CO2003', '251', 'CLC',  'CC03', 7.70),
    (15, 'CO2013', '261', 'CLC',  'CC06', NULL);

SET IDENTITY_INSERT Resource ON;

INSERT INTO Resource (ID, Open_Date, Description, Upload_Time, Title)
VALUES
    (1,  '2026-09-15', N'Practice quiz covering Chapters 1 and 2 on Entity-Relationship (ERD/EERD) modeling.', '2026-09-14T08:00:00', N'Quiz 1: Chapter 1-2 ERD Revision'),
    (2,  '2026-10-01', N'Quiz on relational algebra, join operations, and fundamental SQL queries.', '2026-09-30T09:00:00', N'Quiz 2: Relational Algebra & SQL'),
    (3,  '2026-02-03', N'Assessment on process management, threads, and CPU scheduling.', '2026-02-02T10:00:00', N'Quiz 3: Process & Thread'),
    (4,  '2026-03-01', N'Assessment on process synchronization, mutexes, semaphores, and deadlocks.', '2026-02-28T10:00:00', N'Quiz 4: Synchronization'),
    (5,  '2025-09-10', N'Unlimited-attempt practice quiz on Data Structures and Algorithms.', '2025-09-09T08:30:00', N'Practice Quiz: DSA Review'),
    (6,  '2026-10-15', N'Quiz on the network layer, IP routing, and ICMP protocol.', '2026-10-14T14:00:00', N'Quiz 1: Network Layer'),
    (7,  '2026-09-20', N'Major Assignment Part 1: Designing an EERD model and mapping to a 3NF relational schema.', '2026-09-19T09:00:00', N'Assignment 1: EERD & Relational Mapping'),
    (8,  '2026-11-01', N'Major Assignment Part 2: Implementing database tables, stored procedures, triggers, and functions in SQL Server.', '2026-10-31T10:00:00', N'Assignment 2: SQL Server Database Implementation'),
    (9,  '2026-09-18', N'Lab 1: Drawing an ERD diagram for the BK-LMS learning management system.', '2026-09-17T08:00:00', N'Lab 1: ERD Modeling'),
    (10, '2026-10-10', N'Lab 2: Extended EERD modeling and relational schema mapping.', '2026-10-09T08:00:00', N'Lab 2: EERD & Relational Model'),
    (11, '2026-11-05', N'Lab 4: Building a client-server application using TCP/UDP sockets.', '2026-11-04T15:00:00', N'Lab 4: Socket Programming'),
    (12, '2026-10-01', N'Project planning and software requirements specification following IEEE SRS.', '2026-09-30T11:00:00', N'Project Plan: Software Requirements'),
    (13, '2026-09-05', N'Detailed course syllabus for Database Systems (CO2013), Semester 261.', '2026-09-04T08:00:00', N'Course Syllabus - CO2013'),
    (14, '2026-09-07', N'Lecture Chapter 1: Overview of Database Management Systems.', '2026-09-06T09:00:00', N'Chap 1. Overview'),
    (15, '2026-09-14', N'Lecture Chapter 2b: Extended Entity-Relationship (EERD) Model.', '2026-09-13T09:00:00', N'Chap 2b. EERD'),
    (16, '2026-09-21', N'Lecture Chapter 3: Relational Data Model and Integrity Constraints.', '2026-09-20T09:00:00', N'Chap 3. Relational Data Model'),
    (17, '2026-10-05', N'Lecture Chapter 4: SQL and Advanced SQL Queries.', '2026-10-04T09:00:00', N'Chap 4. SQL & Advanced SQL'),
    (18, '2026-09-10', N'Laboratory manual for General Chemistry (CH1003).', '2026-09-09T13:00:00', N'Lab Guide: General Chemistry');

SET IDENTITY_INSERT Resource OFF;

INSERT INTO Quiz (ID, Attempt_Limit, Time_Limit, Grade_To_Pass, Deadline)
VALUES
    (1, 3,    1800,  5.00, '2026-12-20T23:59:00'),
    (2, 3,    900,   6.00, '2026-11-10T23:59:00'),
    (3, 2,    900,   5.00, '2026-05-15T23:59:00'),
    (4, 3,    1200,  5.00, '2026-06-05T23:59:00'),
    (5, NULL, 86400, 0.00, NULL),
    (6, 2,    600,   5.00, '2026-12-28T23:59:00');

INSERT INTO Assignment (ID, Number_Of_Review_Require, Deadline)
VALUES
    (7,  2, '2026-10-18T23:59:00'),
    (8,  2, '2026-12-25T23:59:00'),
    (9,  0, '2026-10-05T11:50:00'),
    (10, 2, '2026-11-01T11:50:00'),
    (11, 1, '2026-12-20T23:59:00'),
    (12, 1, '2026-11-10T23:59:00');

INSERT INTO File_material (ID, File_Url)
VALUES
    (13, 'https://lms.hcmut.edu.vn/mod/resource/view.php?id=701001'),
    (14, 'https://lms.hcmut.edu.vn/mod/resource/view.php?id=701002'),
    (15, 'https://lms.hcmut.edu.vn/mod/resource/view.php?id=701003'),
    (16, 'https://lms.hcmut.edu.vn/mod/resource/view.php?id=701004'),
    (17, 'https://lms.hcmut.edu.vn/mod/resource/view.php?id=701005'),
    (18, 'https://lms.hcmut.edu.vn/mod/resource/view.php?id=701006');

INSERT INTO Creates (Teacher_ID, Resource_ID, Upload_Person)
VALUES
    (1, 1,  1),
    (1, 2,  1),
    (5, 3,  1),
    (5, 4,  1),
    (4, 5,  1),
    (4, 6,  1),
    (1, 7,  1),
    (1, 8,  1),
    (1, 9,  1),
    (1, 10, 1),
    (4, 11, 1),
    (2, 12, 1),
    (1, 13, 1),
    (1, 14, 1),
    (1, 15, 1),
    (1, 16, 1),
    (1, 17, 1),
    (6, 18, 1),
    (2, 7,  0),
    (2, 8,  0),
    (2, 13, 0);

INSERT INTO Includes (
    Resource_ID, Course_Code, Semester, Education_Program, Number_Order
)
VALUES
    (1,  'CO2013', '261', 'CLC',  'CC01'),
    (1,  'CO2013', '261', 'CLC',  'CC06'),
    (2,  'CO2013', '261', 'CLC',  'CC01'),
    (2,  'CO2013', '261', 'CLC',  'CC06'),
    (3,  'CO2017', '252', 'CLC',  'CC01'),
    (4,  'CO2017', '252', 'CLC',  'CC01'),
    (5,  'CO2003', '251', 'CLC',  'CC03'),
    (6,  'CO3093', '261', 'CQ',   'L01'),
    (7,  'CO2013', '261', 'CLC',  'CC01'),
    (7,  'CO2013', '261', 'CLC',  'CC06'),
    (8,  'CO2013', '261', 'CLC',  'CC01'),
    (8,  'CO2013', '261', 'CLC',  'CC06'),
    (9,  'CO2013', '261', 'CLC',  'CC06'),
    (10, 'CO2013', '261', 'CLC',  'CC06'),
    (11, 'CO3093', '261', 'CQ',   'L01'),
    (12, 'CO3001', '261', 'CLC',  'CC01'),
    (13, 'CO2013', '261', 'CLC',  'CC06'),
    (14, 'CO2013', '261', 'CLC',  'CC06'),
    (15, 'CO2013', '261', 'CLC',  'CC06'),
    (16, 'CO2013', '261', 'CLC',  'CC06'),
    (17, 'CO2013', '261', 'CLC',  'CC06'),
    (18, 'CH1003', '261', 'KSTN', 'TN01');

INSERT INTO Attempt (Student_ID, Quiz_ID, Start_Time, Score, Duration)
VALUES
    (7,  1, '2026-09-20T09:00:00', 5.00, 1200),
    (7,  1, '2026-09-25T10:00:00', NULL, 600),
    (8,  2, '2026-10-05T14:00:00', 3.50, 720),
    (8,  2, '2026-10-12T14:30:00', 8.50, 840),
    (8,  2, '2026-10-20T15:00:00', 6.00, 900),
    (13, 1, '2026-09-22T08:30:00', 8.00, 1500),
    (7,  3, '2026-03-10T10:00:00', 8.50, 780),
    (8,  3, '2026-03-12T11:00:00', 7.50, 810),
    (7,  4, '2026-04-05T09:30:00', 9.00, 1050),
    (8,  4, '2026-04-06T16:00:00', 8.00, 1100),
    (7,  5, '2025-10-01T20:00:00', 9.50, 2400),
    (7,  6, '2026-10-20T19:00:00', 7.50, 540);

SET IDENTITY_INSERT Submission ON;

INSERT INTO Submission (ID, Assignment_ID, Student_ID, Title, Submit_Time, Final_Score)
VALUES
    (1, 8,  7,  N'Assignment 2 Submission - SQL Server Schema and Procedures', '2026-11-18T14:30:00', NULL),
    (2, 7,  8,  N'Assignment 1 Report - EERD Design and 3NF Normalization', '2026-10-17T21:15:00', NULL),
    (3, 7,  9,  N'Assignment 1 - Entity-Relationship Model for BK-LMS', '2026-10-18T18:45:00', NULL),
    (4, 7,  10, N'Assignment 1 - Requirements Analysis and Relational Mapping', '2026-10-16T20:00:00', 8.75),
    (5, 7,  12, N'Assignment 1 - Complete EERD Resubmission', '2026-10-19T08:15:00', NULL),
    (6, 7,  13, N'Assignment 1 - EERD Diagram for Class CC01', '2026-10-18T23:59:00', NULL),
    (7, 9,  7,  N'Lab 1 - Basic ERD Diagram for Course Management', '2026-10-04T10:30:00', NULL),
    (8, 10, 7,  N'Lab 2 - Extended EERD and Relational Tables', '2026-10-30T11:00:00', NULL),
    (9, 10, 8,  N'Lab 2 - Subclass Hierarchy Design and Foreign Key Constraints', '2026-10-31T09:45:00', NULL);

SET IDENTITY_INSERT Submission OFF;

INSERT INTO Submission_file_url (Submission_ID, Assignment_ID, Student_ID, File_Url)
VALUES
    (1, 8,  7,  'https://lms.hcmut.edu.vn/pluginfile.php/718101/assignsubmission_file/2453471_01_create_table.sql'),
    (1, 8,  7,  'https://lms.hcmut.edu.vn/pluginfile.php/718101/assignsubmission_file/2453471_report_ass2.pdf'),
    (2, 7,  8,  'https://lms.hcmut.edu.vn/pluginfile.php/717174/assignsubmission_file/CC06_SV2_Assignment1.pdf'),
    (3, 7,  9,  'https://lms.hcmut.edu.vn/pluginfile.php/717175/assignsubmission_file/CC06_SV3_Assignment1.pdf'),
    (4, 7,  10, 'https://lms.hcmut.edu.vn/pluginfile.php/717176/assignsubmission_file/CC06_SV4_Assignment1.pdf'),
    (4, 7,  10, 'https://lms.hcmut.edu.vn/pluginfile.php/717176/assignsubmission_file/CC06_SV4_EERD_Diagram.png'),
    (6, 7,  13, 'https://lms.hcmut.edu.vn/pluginfile.php/717177/assignsubmission_file/CC01_SV7_Assignment1.pdf'),
    (7, 9,  7,  'https://lms.hcmut.edu.vn/pluginfile.php/707370/assignsubmission_file/2453471_database_lab1.zip'),
    (8, 10, 7,  'https://lms.hcmut.edu.vn/pluginfile.php/708410/assignsubmission_file/2453471_database_lab2.pdf'),
    (9, 10, 8,  'https://lms.hcmut.edu.vn/pluginfile.php/708411/assignsubmission_file/2453472_database_lab2.pdf');

INSERT INTO Peer_review (
    Student_ID_Review, Submission_ID, Assignment_ID, Student_ID_Submit, Review_Date, Comment
)
VALUES
    (8,  3, 7,  9,  '2026-10-20T09:15:00', N'The EERD model correctly identifies weak entities and cardinalities, though total completeness constraints need clearer annotations.'),
    (8,  4, 7,  10, '2026-10-20T10:00:00', N'Relational schema mapping is accurate, and primary/foreign keys are consistent with the EERD diagram.'),
    (9,  4, 7,  10, '2026-10-21T14:20:00', N'Well-structured report with very convincing business rule analysis and 3NF normalization.'),
    (9,  8, 10, 7,  '2026-11-03T08:45:00', N'Resource subclass hierarchy is mapped appropriately using table splitting while preserving disjointness.'),
    (9,  9, 10, 8,  '2026-11-03T09:30:00', N'Foreign key and domain constraints are complete; consider adding more illustrative examples for weak entities.'),
    (10, 2, 7,  8,  '2026-10-21T16:10:00', N'Solid EERD design; many-to-many relationships are properly decomposed into associative tables with suitable attributes.'),
    (10, 3, 7,  9,  '2026-10-21T16:40:00', N'Composite primary key structure for Submission is accurate; double-check naming conventions for derived attributes.'),
    (12, 2, 7,  8,  '2026-10-22T11:05:00', N'Clear relational schema that effectively represents the self-referencing prerequisite relationship in Course.'),
    (12, 6, 7,  13, '2026-10-22T11:40:00', N'Diagram for class CC01 includes all entities and key attributes, presented clearly and easy to follow.'),
    (13, 4, 7,  10, '2026-10-23T15:00:00', N'Good analysis of non-standard constraints and clear mapping table from EERD to the relational model.');

IF EXISTS (
    SELECT 1
    FROM dbo.Peer_review AS pr
    JOIN dbo.Assignment AS a ON a.ID = pr.Assignment_ID
    WHERE pr.Review_Date < a.Deadline
)
    THROW 50001, N'Seed peer reviews must be on or after the assignment deadline.', 1;

COMMIT TRANSACTION;

/*
Phase 3 demo edge cases (SSMS)
Run reset_db.bat -Database bk_db_ass2_demo_class to install scripts 01 through 07.
If you have only the SQL files, replace bk_db_ass2 with bk_db_ass2_demo_class in the
database setup statements in copies of scripts 01 through 07. Run those copies in order.
Open a query connected to the demo database in SSMS.
Copy the SQL between the BEGIN and END demo markers into a new query and execute it as one batch.
Fixture changes roll back. SQL Server can still consume identity values.

-- BEGIN PHASE 3 DEMO
IF DB_NAME() NOT LIKE 'bk[_]db[_]ass2[_]demo[_]%'
    THROW 51000, 'Select a separate bk_db_ass2_demo_* database in SSMS.', 1;
IF @@TRANCOUNT <> 0
    THROW 51000, 'Open a new query window with no active transaction.', 1;
IF EXISTS (SELECT 1 FROM dbo.Submission WHERE Student_ID = 15 AND Assignment_ID = 7)
   OR NOT EXISTS (SELECT 1 FROM dbo.Submission WHERE ID = 2 AND Student_ID = 8 AND Assignment_ID = 7 AND Final_Score IS NULL)
    THROW 51000, 'The demo requires the fresh seed. Run this file before the live UI walkthrough.', 1;

SET NOCOUNT ON;
SET XACT_ABORT OFF;

-- The expected error is checked directly against SQL Server's message.
DECLARE @Cases TABLE (Number INT IDENTITY(1, 1), Case_Name NVARCHAR(120), Sql_Text NVARCHAR(MAX), Expected NVARCHAR(200));
INSERT INTO @Cases (Case_Name, Sql_Text, Expected) VALUES
    (N'Insert: invalid assignment ID', N'EXEC dbo.sp_InsertSubmission 0,15,N''Demo'';', N'Assignment_ID is invalid'),
    (N'Insert: invalid student ID', N'EXEC dbo.sp_InsertSubmission 7,NULL,N''Demo'';', N'Student_ID is invalid'),
    (N'Insert: student does not exist', N'EXEC dbo.sp_InsertSubmission 7,32767,N''Demo'';', N'does not exist in the system'),
    (N'Insert: assignment does not exist', N'EXEC dbo.sp_InsertSubmission 32767,15,N''Demo'';', N'does not exist in the system'),
    (N'Insert: blank title', N'EXEC dbo.sp_InsertSubmission 7,15,N''   '';', N'Title cannot be empty'),
    (N'Insert: two attachment arguments', N'EXEC dbo.sp_InsertSubmission 7,15,N''Demo'', @File_Url=''https://example.com/a'', @File_Urls=N''[]'';', N'Provide either File_Url or File_Urls'),
    (N'Insert: malformed attachment JSON', N'EXEC dbo.sp_InsertSubmission 7,15,N''Demo'', @File_Urls=N''['';', N'must be a JSON array'),
    (N'Insert: JSON object instead of array', N'EXEC dbo.sp_InsertSubmission 7,15,N''Demo'', @File_Urls=N''{"url":"https://example.com/a"}'';', N'must be a JSON array'),
    (N'Insert: array contains a number', N'EXEC dbo.sp_InsertSubmission 7,15,N''Demo'', @File_Urls=N''[1]'';', N'must be a non-empty string'),
    (N'Insert: array contains an empty URL', N'EXEC dbo.sp_InsertSubmission 7,15,N''Demo'', @File_Urls=N''[" "]'';', N'must be a non-empty string'),
    (N'Insert: bad URL scheme', N'EXEC dbo.sp_InsertSubmission 7,15,N''Demo'', @File_Urls=N''["abc.pdf"]'';', N'must start with http:// or https://'),
    (N'Insert: URL with internal whitespace', N'EXEC dbo.sp_InsertSubmission 7,15,N''Demo'', @File_Urls=N''["https://example.com/a b"]'';', N'and contain no whitespace'),
    (N'Insert: URL longer than 300 bytes', N'DECLARE @u NVARCHAR(MAX) = N''["https://example.com/'' + REPLICATE(N''a'',301) + N''"]''; EXEC dbo.sp_InsertSubmission 7,15,N''Demo'', @File_Urls=@u;', N'must fit in 300 bytes'),
    (N'Insert: duplicate URL after trimming', N'EXEC dbo.sp_InsertSubmission 7,15,N''Demo'', @File_Urls=N''["https://example.com/a"," https://example.com/a "]'';', N'must be unique'),
    (N'Insert: student not enrolled', N'EXEC dbo.sp_InsertSubmission 7,16,N''Demo'';', N'has not enrolled'),
    (N'Insert: enrolled in the course but in another section', N'EXEC dbo.sp_InsertSubmission 10,13,N''Demo'';', N'has not enrolled'),
    (N'Insert: day before open date', N'EXEC dbo.sp_InsertSubmission 7,15,N''Demo'',''2026-09-19T23:59:00'';', N'not open for submission yet'),
    (N'Resubmit: graded row', N'EXEC dbo.sp_InsertSubmission 7,10,N''Demo'';', N'Final_Score already exists'),
    (N'Resubmit: row has received peer reviews', N'EXEC dbo.sp_InsertSubmission 7,8,N''Demo'';', N'already has peer review data'),
    (N'Update: NULL key', N'EXEC dbo.sp_UpdateSubmission NULL,7,8,N''Demo'';', N'can not be NULL'),
    (N'Update: mismatched key', N'EXEC dbo.sp_UpdateSubmission 2,7,15,N''Demo'';', N'Submission does not exist'),
    (N'Update: graded row', N'EXEC dbo.sp_UpdateSubmission 4,7,10,N''Demo'';', N'Can not update graded Submission'),
    (N'Update: blank title', N'EXEC dbo.sp_UpdateSubmission 2,7,8,N''   '';', N'Invalid new title'),
    (N'Delete: NULL key', N'EXEC dbo.sp_DeleteSubmission 2,NULL,8;', N'cannot be NULL'),
    (N'Delete: mismatched key', N'EXEC dbo.sp_DeleteSubmission 2,7,15;', N'Submission does not exist'),
    (N'Delete: graded row', N'EXEC dbo.sp_DeleteSubmission 4,7,10;', N'Final_Score already exists'),
    (N'Delete: row has received peer reviews', N'EXEC dbo.sp_DeleteSubmission 2,7,8;', N'already has peer review data'),
    (N'Grade: NULL key', N'EXEC dbo.sp_GradeSubmission NULL,7,8,8.75;', N'cannot be NULL'),
    (N'Grade: NULL score', N'EXEC dbo.sp_GradeSubmission 2,7,8,NULL;', N'Final_Score cannot be NULL'),
    (N'Grade: negative score', N'EXEC dbo.sp_GradeSubmission 2,7,8,-0.01;', N'must be between 0.00 and 10.00'),
    (N'Grade: score above ten', N'EXEC dbo.sp_GradeSubmission 2,7,8,10.01;', N'must be between 0.00 and 10.00'),
    (N'Grade: mismatched key', N'EXEC dbo.sp_GradeSubmission 2,7,15,8.75;', N'No submission was found'),
    (N'Grade: received 2/2 but given only 1/2', N'EXEC dbo.sp_GradeSubmission 3,7,9,8.75;', N'only 1/2 required peer reviews'),
    (N'Prerequisite graph: same course', N'INSERT dbo.Is_Prerequisite_To VALUES (''CO2013'',''CO2013'');', N'CK_IsPrerequisiteTo_NoSelfLoop'),
    (N'Prerequisite graph: direct cycle', N'INSERT dbo.Is_Prerequisite_To VALUES (''CO2013'',''CO2003'');', N'Circular prerequisite dependency'),
    (N'Prerequisite graph: indirect cycle via update', N'UPDATE dbo.Is_Prerequisite_To SET Pre_Course_Code=''CO2013'',Post_Course_Code=''CO1005'' WHERE Pre_Course_Code=''MT1003'' AND Post_Course_Code=''MT1005'';', N'Circular prerequisite dependency'),
    (N'Prerequisite graph: mixed valid and cyclic rows', N'INSERT dbo.Is_Prerequisite_To VALUES (''CH1003'',''CO2017''),(''CO2013'',''CO1005'');', N'Circular prerequisite dependency'),
    (N'Enrollment: missing prerequisites', N'INSERT dbo.Enrolls VALUES (16,''CO2013'',''261'',''CLC'',''CC06'',NULL);', N'was not passed with a score above 4.00 in an earlier semester'),
    (N'Enrollment: prerequisite exactly 4.00', N'INSERT dbo.Enrolls VALUES (11,''MT1005'',''242'',''DT'',''DT01'',NULL);', N'prerequisite course MT1003 was not passed'),
    (N'Enrollment: prerequisite passed in the same semester', N'BEGIN TRAN; INSERT dbo.Session VALUES (''MT1003'',''242'',''CLC'',''CC01'',3); INSERT dbo.Enrolls VALUES (16,''MT1003'',''242'',''CLC'',''CC01'',9); INSERT dbo.Enrolls VALUES (16,''MT1005'',''242'',''DT'',''DT01'',NULL);', N'prerequisite course MT1003 was not passed'),
    (N'Enrollment: decrease sole qualifying prerequisite', N'UPDATE dbo.Enrolls SET Final_Score=4.00 WHERE Student_ID=7 AND Course_Code=''CO2003'' AND Semester=''251'';', N'this would invalidate the prerequisite'),
    (N'Enrollment: delete sole qualifying prerequisite', N'DELETE dbo.Enrolls WHERE Student_ID=7 AND Course_Code=''CO2003'' AND Semester=''251'';', N'this would invalidate the prerequisite');

DECLARE @Number INT = 1, @Case_Name NVARCHAR(120), @Sql_Text NVARCHAR(MAX), @Expected NVARCHAR(200), @Actual NVARCHAR(4000);
DECLARE @Results TABLE (Number INT, Case_Name NVARCHAR(120), Result VARCHAR(4), Sql_Message NVARCHAR(4000));
WHILE EXISTS (SELECT 1 FROM @Cases WHERE Number = @Number)
BEGIN
    SELECT @Case_Name = Case_Name, @Sql_Text = Sql_Text, @Expected = Expected FROM @Cases WHERE Number = @Number;
    SET @Actual = NULL;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC sys.sp_executesql @Sql_Text;
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    END TRY
    BEGIN CATCH
        SET @Actual = ERROR_MESSAGE();
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    END CATCH;
    INSERT @Results VALUES (@Number, @Case_Name, CASE WHEN CHARINDEX(@Expected, @Actual) > 0 THEN 'PASS' ELSE 'FAIL' END, @Actual);
    SET @Number += 1;
END;
SELECT * FROM @Results ORDER BY Number;
IF EXISTS (SELECT 1 FROM @Results WHERE Result = 'FAIL')
    THROW 51001, 'An error case did not return the expected SQL Server message.', 1;

-- Positive flows and result rows. Independent transactions keep them repeatable.
BEGIN TRY
    BEGIN TRANSACTION;
    EXEC dbo.sp_InsertSubmission 7,15,N'  Phase 3 demo  ','2026-09-20T00:00:00', @File_Url='https://example.com/legacy.pdf';
    DECLARE @Old_ID SMALLINT = (SELECT ID FROM dbo.Submission WHERE Student_ID=15 AND Assignment_ID=7);
    EXEC dbo.sp_InsertSubmission 7,15,N'Phase 3 demo v2','2026-10-18T23:59:00', @File_Urls=N'["https://example.com/a.pdf","https://example.com/b.pdf"]';
    DECLARE @New_ID SMALLINT = (SELECT ID FROM dbo.Submission WHERE Student_ID=15 AND Assignment_ID=7);
    IF @New_ID = @Old_ID OR EXISTS (SELECT 1 FROM dbo.Submission_file_url WHERE Submission_ID=@Old_ID)
       OR (SELECT COUNT(*) FROM dbo.Submission_file_url WHERE Submission_ID=@New_ID) <> 2
        THROW 51002, 'Resubmission did not replace the old links with two new links.', 1;
    EXEC dbo.sp_SearchSubmissions @Student_ID=15, @Assignment_ID=7, @Submit_Status='ON_TIME';
    EXEC dbo.sp_UpdateSubmission @New_ID,7,15,N'Phase 3 demo renamed';
    IF (SELECT COUNT(*) FROM dbo.Submission_file_url WHERE Submission_ID=@New_ID) <> 2
        THROW 51002, 'Title update unexpectedly changed the attachment count.', 1;
    EXEC dbo.sp_DeleteSubmission @New_ID,7,15;
    IF EXISTS (SELECT 1 FROM dbo.Submission_file_url WHERE Submission_ID=@New_ID)
        THROW 51002, 'Deleting the submission left attachment rows behind.', 1;
    EXEC dbo.sp_InsertSubmission 7,15,N'Late without attachments','2026-10-19T00:00:00', @File_Urls=N'[]';
    EXEC dbo.sp_SearchSubmissions @Student_ID=15, @Assignment_ID=7, @Submit_Status='LATE';
    ROLLBACK TRANSACTION;

    BEGIN TRANSACTION;
    -- Keep the deadline error reproducible even after December 2026.
    UPDATE dbo.Assignment SET Deadline=DATEADD(DAY,1,SYSDATETIME()) WHERE ID=8;
    BEGIN TRY
        EXEC dbo.sp_GradeSubmission 1,8,7,9.00;
        THROW 51002, 'Expected a future-deadline error.', 1;
    END TRY
    BEGIN CATCH
        IF CHARINDEX(N'cannot be graded until its deadline has passed', ERROR_MESSAGE()) = 0 THROW;
        SELECT N'Grade blocked before deadline' AS Demo, ERROR_MESSAGE() AS Sql_Message;
    END CATCH;
    -- Negative finding: direct DML accepts an early review despite the seed guard.
    INSERT dbo.Peer_review (Student_ID_Review,Submission_ID,Assignment_ID,Student_ID_Submit,Review_Date,Comment)
    VALUES (8,1,8,7,SYSDATETIME(),N'Early review used to verify the runtime rule.');
    SELECT N'Early review accepted by runtime' AS Demo, p.Review_Date, a.Deadline
    FROM dbo.Peer_review AS p JOIN dbo.Assignment AS a ON a.ID=p.Assignment_ID
    WHERE p.Student_ID_Review=8 AND p.Submission_ID=1;
    ROLLBACK TRANSACTION;

    BEGIN TRANSACTION;
    -- One complete Student -> Reviews -> Instructor -> Student sequence.
    DECLARE @Student_Table TABLE (Stage INT, Demo NVARCHAR(80), Credits INT, Cumulative_GPA DECIMAL(4,2), Semester_GPA DECIMAL(4,2), Progress_Pct DECIMAL(5,2));
    INSERT @Student_Table SELECT 0,N'Fresh seed',Total_Credits,dbo.fn_CalculateStudentGPA(15,NULL),dbo.fn_CalculateStudentGPA(15,'261'),dbo.fn_EvaluateCourseProgress(15,'CO2013','261') FROM dbo.Student WHERE ID=15;
    EXEC dbo.sp_InsertSubmission 7,15,N'Peer review and grade demo','2026-10-18T23:59:00';
    SET @New_ID = (SELECT ID FROM dbo.Submission WHERE Student_ID=15 AND Assignment_ID=7);
    INSERT @Student_Table SELECT 1,N'Submitted, reviews given 0/2',Total_Credits,dbo.fn_CalculateStudentGPA(15,NULL),dbo.fn_CalculateStudentGPA(15,'261'),dbo.fn_EvaluateCourseProgress(15,'CO2013','261') FROM dbo.Student WHERE ID=15;
    INSERT dbo.Peer_review VALUES (15,2,7,8,'2026-10-19T09:00:00',N'Phase 3 demo review one.');
    INSERT @Student_Table SELECT 2,N'Reviews given 1/2',Total_Credits,dbo.fn_CalculateStudentGPA(15,NULL),dbo.fn_CalculateStudentGPA(15,'261'),dbo.fn_EvaluateCourseProgress(15,'CO2013','261') FROM dbo.Student WHERE ID=15;
    INSERT dbo.Peer_review VALUES (15,3,7,9,'2026-10-19T09:05:00',N'Phase 3 demo review two.');
    INSERT @Student_Table SELECT 3,N'Reviews given 2/2',Total_Credits,dbo.fn_CalculateStudentGPA(15,NULL),dbo.fn_CalculateStudentGPA(15,'261'),dbo.fn_EvaluateCourseProgress(15,'CO2013','261') FROM dbo.Student WHERE ID=15;
    EXEC dbo.sp_GradeSubmission @New_ID,7,15,9.00;
    INSERT @Student_Table SELECT 4,N'Assignment graded 9.00',Total_Credits,dbo.fn_CalculateStudentGPA(15,NULL),dbo.fn_CalculateStudentGPA(15,'261'),dbo.fn_EvaluateCourseProgress(15,'CO2013','261') FROM dbo.Student WHERE ID=15;
    SELECT * FROM @Student_Table ORDER BY Stage;
    IF NOT EXISTS (SELECT 1 FROM @Student_Table WHERE Stage=3 AND Credits=14 AND Progress_Pct=16.67)
       OR NOT EXISTS (SELECT 1 FROM @Student_Table WHERE Stage=4 AND Credits=18 AND Cumulative_GPA=8.03 AND Semester_GPA=9.00 AND Progress_Pct=16.67)
        THROW 51002, 'The observed progress and grade sequence did not match the seed.', 1;
    EXEC dbo.sp_ReportAssignmentSubmissionStats 1,'CO2013','261',1,1,8.87;
    EXEC dbo.sp_ReportAssignmentSubmissionStats 1,'CO2013','261',1,1,8.88;
    UPDATE dbo.Submission SET Final_Score=NULL WHERE ID=@New_ID;
    SELECT N'Only graded assignment set back to NULL' AS Demo, e.Final_Score, s.Total_Credits
    FROM dbo.Enrolls AS e JOIN dbo.Student AS s ON s.ID=e.Student_ID WHERE e.Student_ID=15 AND e.Course_Code='CO2013' AND e.Semester='261';
    ROLLBACK TRANSACTION;

    BEGIN TRANSACTION;
    EXEC dbo.sp_GradeSubmission 2,7,8,0.00;
    EXEC dbo.sp_GradeSubmission 2,7,8,10.00;
    EXEC dbo.sp_GradeSubmission 2,7,8,8.75;
    SELECT N'Quiz best is 8.50, assignment is 8.75' AS Demo, e.Final_Score, s.Total_Credits
    FROM dbo.Enrolls AS e JOIN dbo.Student AS s ON s.ID=e.Student_ID WHERE e.Student_ID=8 AND e.Course_Code='CO2013' AND e.Semester='261';
    UPDATE dbo.Course SET Number_Of_Credits=5 WHERE Code='CO2013';
    SELECT N'Course credits change, passing student and ungraded student' AS Demo, ID, Total_Credits FROM dbo.Student WHERE ID IN (8,15) ORDER BY ID;
    UPDATE dbo.Submission SET Final_Score=NULL WHERE ID=2;
    SELECT N'Assignment score removed, quiz score remains' AS Demo, Final_Score FROM dbo.Enrolls WHERE Student_ID=8 AND Course_Code='CO2013' AND Semester='261';
    ROLLBACK TRANSACTION;

    BEGIN TRANSACTION;
    INSERT dbo.Attempt VALUES (15,1,'2026-09-21T10:00:00',4.99,120), (15,1,'2026-09-21T11:00:00',NULL,120);
    SELECT N'Quiz 1: 4.99 and NULL' AS Demo, Final_Score, dbo.fn_EvaluateCourseProgress(15,'CO2013','261') AS Progress_Pct FROM dbo.Enrolls WHERE Student_ID=15 AND Course_Code='CO2013' AND Semester='261';
    UPDATE dbo.Attempt SET Score=5.00 WHERE Student_ID=15 AND Quiz_ID=1 AND Score=4.99;
    SELECT N'Quiz 1: equal to 5.00' AS Demo, Final_Score, dbo.fn_EvaluateCourseProgress(15,'CO2013','261') AS Progress_Pct FROM dbo.Enrolls WHERE Student_ID=15 AND Course_Code='CO2013' AND Semester='261';
    INSERT dbo.Attempt VALUES (15,1,'2026-09-21T12:00:00',8.00,120);
    SELECT N'Quiz 1: best attempt 8.00' AS Demo, Final_Score FROM dbo.Enrolls WHERE Student_ID=15 AND Course_Code='CO2013' AND Semester='261';
    DELETE dbo.Attempt WHERE Student_ID=15 AND Quiz_ID=1 AND Score=8.00;
    SELECT N'Quiz 1: after removing best attempt' AS Demo, Final_Score FROM dbo.Enrolls WHERE Student_ID=15 AND Course_Code='CO2013' AND Semester='261';
    DELETE dbo.Attempt WHERE Student_ID=15 AND Quiz_ID=1;
    SELECT N'Quiz 1: no attempts left' AS Demo, Final_Score, dbo.fn_EvaluateCourseProgress(15,'CO2013','261') AS Progress_Pct FROM dbo.Enrolls WHERE Student_ID=15 AND Course_Code='CO2013' AND Semester='261';
    ROLLBACK TRANSACTION;

    BEGIN TRANSACTION;
    EXEC dbo.sp_GradeSubmission 7,9,7,10.00;
    SELECT N'Lab 1 requires zero reviews and accepts grade 10.00' AS Demo, Final_Score FROM dbo.Submission WHERE ID=7;
    DELETE dbo.Submission WHERE ID=7;
    SELECT N'Direct DELETE: Lab 1 no longer counts toward progress' AS Demo, dbo.fn_EvaluateCourseProgress(7,'CO2013','261') AS Progress_Pct, Final_Score
    FROM dbo.Enrolls WHERE Student_ID=7 AND Course_Code='CO2013' AND Semester='261';
    ROLLBACK TRANSACTION;

    BEGIN TRANSACTION;
    INSERT dbo.Is_Prerequisite_To VALUES ('CH1003','CO2017');
    SELECT N'Acyclic edge saved' AS Demo, * FROM dbo.Is_Prerequisite_To WHERE Pre_Course_Code='CH1003' AND Post_Course_Code='CO2017';
    SELECT N'Exact 4.00 does not earn credits' AS Demo, Total_Credits FROM dbo.Student WHERE ID=11;
    UPDATE dbo.Enrolls SET Final_Score=4.01 WHERE Student_ID=11 AND Course_Code='MT1003' AND Semester='241';
    INSERT dbo.Enrolls VALUES (11,'MT1005','242','DT','DT01',NULL);
    SELECT N'4.01 in an earlier semester qualifies' AS Demo, e.Student_ID,e.Course_Code,e.Semester,s.Total_Credits
    FROM dbo.Enrolls AS e JOIN dbo.Student AS s ON s.ID=e.Student_ID WHERE e.Student_ID=11 AND e.Course_Code='MT1005';
    INSERT dbo.Enrolls VALUES (7,'CO2003','252','CLC','CC01',8.00);
    SELECT N'Passing the same course in two semesters' AS Demo, Total_Credits FROM dbo.Student WHERE ID=7;
    DELETE dbo.Enrolls WHERE Student_ID=7 AND Course_Code='CO2003' AND Semester='251';
    SELECT N'Alternative passing enrollment still qualifies' AS Demo, Total_Credits FROM dbo.Student WHERE ID=7;
    INSERT dbo.Enrolls VALUES (16,'CO1005','241','CLC','CC01',4.00);
    SELECT N'4.00 alone earns zero credits' AS Demo, Total_Credits FROM dbo.Student WHERE ID=16;
    UPDATE dbo.Enrolls SET Final_Score=4.01 WHERE Student_ID=16 AND Course_Code='CO1005';
    SELECT N'4.01 earns course credits' AS Demo, Total_Credits FROM dbo.Student WHERE ID=16;
    DELETE dbo.Enrolls WHERE Student_ID=16 AND Course_Code='CO1005';
    SELECT N'Deleting the only pass removes those credits' AS Demo, Total_Credits FROM dbo.Student WHERE ID=16;
    ROLLBACK TRANSACTION;

    SELECT N'Function return values and boundaries' AS Demo,
        dbo.fn_CalculateStudentGPA(32767,NULL) AS GPA_Unknown_Student,
        dbo.fn_CalculateStudentGPA(11,'260') AS GPA_Invalid_Semester,
        dbo.fn_CalculateStudentGPA(11,'261') AS GPA_No_Grades,
        dbo.fn_CalculateStudentGPA(11,NULL) AS GPA_With_Retake,
        dbo.fn_EvaluateCourseProgress(NULL,'CO2013','261') AS Progress_Null_Input,
        dbo.fn_EvaluateCourseProgress(16,'CO2013','261') AS Progress_Not_Enrolled,
        dbo.fn_EvaluateCourseProgress(7,'CO1005','241') AS Progress_No_Quiz_Or_Assignment,
        dbo.fn_EvaluateCourseProgress(7,'CO2013','261') AS Progress_Quiz_At_Threshold_And_Zero_Review_Lab;
    EXEC dbo.sp_SearchSubmissions @Course_Code='CO2013', @Semester='261', @Assignment_ID=7, @Submit_Status='LATE', @Grade_Status='UNGRADED';
    EXEC dbo.sp_SearchSubmissions @Course_Code='CO2013', @Semester='261', @Assignment_ID=7, @Keyword=N'BK-LMS', @Sort_By='TITLE_ASC';
    EXEC dbo.sp_SearchSubmissions @Course_Code='CO2013', @Semester='261', @Assignment_ID=7, @Keyword=N'No candidate matches this';
    EXEC dbo.sp_ReportAssignmentSubmissionStats @Course_Code='CO3093', @Semester='261';
    EXEC dbo.sp_ReportAssignmentSubmissionStats @Department_ID=1,@Course_Code='CO2013',@Semester='261',@Min_Submissions=1,@Min_Late_Count=1,@Min_Avg_Score=8.75;
    EXEC dbo.sp_ReportAssignmentSubmissionStats @Department_ID=1,@Course_Code='CO2013',@Semester='261',@Min_Submissions=6,@Min_Late_Count=1;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
-- END PHASE 3 DEMO
*/
GO
