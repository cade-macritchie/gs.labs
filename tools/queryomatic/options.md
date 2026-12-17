# Queryomatic Options

> Parameter reference used by Queryomatic.

## academic_interests

### Context

These are filled out during RFIs and simply represent the interests that the inquirer expressed.

### Valid Values

<!-- VALUES:academic_interests START -->

- Adult Ministry
- Biblical Studies
- Christian Counseling
- Church History
- Intercultural Studies
- Leadership
- Missions
- New Testament
- Old Testament
- Student Ministry
- Theology

<!-- VALUES:academic_interests END -->

## academic_term

### Context

These are the three main options for schooling periods at our institution. They happen once a year in order. The order goes Fall - Summer - Spring. When the query prompt asks for the next or previous or upcoming term. 

### Valid Values

<!-- VALUES:academic_term START -->

- Fall
- January
- Spring
- Summer

<!-- VALUES:academic_term END -->

## academic_year

### Context

These are valid academic year periods. The first year represents the year that the fall term lands in, the second year represents the year that the spring term falls in. These values should never be separated; they are paired together. Example - if the date is 8/1/26 then "next spring" would be the year code 2026-2027. 

### Valid Values

<!-- VALUES:academic_year START -->

- 1980-1981
- 1981-1982
- 1982-1983
- 1983-1984
- 1984-1985
- 1985-1986
- 1986-1987
- 1987-1988
- 1988-1989
- 1989-1990
- 1990-1991
- 1990-2000
- 1991-1992
- 1992-1993
- 1993-1994
- 1994-1995
- 1995-1996
- 1996-1997
- 1997-1998
- 1998-1999
- 2000-2001
- 2001-2002
- 2002-2003
- 2003-2004
- 2004-2005
- 2005-2006
- 2006-2007
- 2007-2008
- 2008-2009
- 2009-2010
- 2010-2011
- 2011-2012
- 2012-2013
- 2013-2014
- 2014-2015
- 2015-2016
- 2016-2017
- 2017-2018
- 2018-2019
- 2019-2020
- 2020-2021
- 2021-2022
- 2022-2023
- 2023-2024
- 2024-2025
- 2025-2026
- 2026-2027
- 2027-2028
- 2028-2029
- 2029-2030
- 2030-2031
- 2031-2032
- 2032-2033
- 2033-2034
- 2034-2035
- 2035-2036
- 2036-2037
- 2037-2038
- 2038-2039
- 2039-2040
- 2040-2041
- 2041-2042
- 2042-2043
- 2043-2044
- 2044-2045
- 2045-2046
- 2046-2047
- 2047-2048
- 2048-2049
- 2049-2050
- 2050-2051
- 2051-2052
- 2052-2053
- 2053-2054
- 2054-2055
- 2055-2056
- 2056-2057
- 2057-2058
- 2058-2059
- 2059-2060
- 2060-2061
- 2061-2062
- 2062-2063
- 2063-2064
- 2064-2065
- 2065-2066
- 2066-2067
- 2067-2068
- 2068-2069
- 2069-2070
- 2070-2071
- 2071-2072
- 2072-2073
- 2073-2074
- 2074-2075
- 2075-2076
- 2076-2077
- 2077-2078
- 2078-2079
- 2079-2080

<!-- VALUES:academic_year END -->

## alt_form_type

### Context

Use this parameter to select the alternate Slate form population. Requests for people associated with recruiting events or event registrations use `Event`. Leave it empty for ordinary person and application searches.

### Valid Values

<!-- VALUES:alt_form_type START -->

- Event

<!-- VALUES:alt_form_type END -->

## campus

### Context

These are the campuses assigned to person records. Queryomatic sends the selected value through the `campus_assigned` Slate query parameter. A shortened location name should resolve to the one campus value containing that location.

### Valid Values

<!-- VALUES:campus START -->

- Arizona Campus
- Bay Area Campus
- Boston
- Doctor of Ministry
- Hawaii Campus
- Online Campus
- Ontario Campus
- Pacific Northwest Campus
- Rocky Mountain Campus

<!-- VALUES:campus END -->

## degree

### Context

These are the various degree options which applicants may have applied for. 

### Valid Values

<!-- VALUES:degree START -->

- Associate Degree
- Bachelor of Arts
- Bachelor of Fine Arts
- Bachelor of Science
- Basic Church Revitalization Certificate
- Basic Missions Studies Certificate
- Bible Teaching Certificate
- Biblical Counseling Certificate
- Children's Ministry Certificate
- Christian Counseling Certificate
- Church Planting Certificate
- Collegiate Ministry Certificate
- Concurrent Undergraduate Enrollment
- Diploma in Biblical Counseling
- Diploma in Christian Counseling
- Diploma in Christian Education
- Diploma in Christian Ministry
- Diploma in Church Planting
- Diploma in Divinity
- Diploma in Educational Leadership
- Diploma in Global Engagement
- Diploma in Intercultural Studies
- Diploma in Missiological Essentials
- Diploma in Theological Essentials
- Diploma in Theological Studies
- Diploma in Theology
- Doctor of Education (EdD)
- Doctor of Ministry
- Doctor of Ministry (DMin)
- Doctor of Philosophy
- Doctor of Philosophy (PhD)
- Global Engagement Certificate
- High School Diploma
- IMB Qualification Certificate
- Intercultural Studies Certificate
- Juris Doctor (JD)
- Limited Student Status
- Master of Arts (MA)
- Master of Arts in Christian Counseling
- Master of Arts in Educational Leadership
- Master of Arts in Intercultural Studies
- Master of Biblical and Theological Studies
- Master of Biblical Counseling
- Master of Business Administration (MBA)
- Master of Divinity
- Master of Fine Arts (MFA)
- Master of Global Engagement
- Master of Missiological Essentials
- Master of Science (MS)
- Master of Theological Essentials
- Master of Theological Studies
- Master of Theological Studies - Biblical Studies Concentration
- Master of Theological Studies - Theology Concentration
- Master of Theology
- Ministry to Women Certificate
- Missions Studies Certificate
- Pastoral Care Certificate
- Religious Education Certificate
- Special Student
- Spiritual Formation Certificate
- Women's Ministry Certificate
- Youth Ministry Certificate

<!-- VALUES:degree END -->

## degree_types

### Context

These are the different types of degrees.

### Valid Values

<!-- VALUES:degree_types START -->

- Certificate
- Diploma
- Doctoral
- Graduate
- Non-Degree Seeking Status

<!-- VALUES:degree_types END -->

## entry_term

### Context

The term a person said they plan to start, from an inquiry or RFI. Sent as `entry_term`; pair it with `entry_year` (an academic_year value) for "starting Fall 2027". For applications use `term` instead.

### Valid Values

<!-- VALUES:entry_term START -->

- Fall
- January
- Spring
- Summer

<!-- VALUES:entry_term END -->

## marital_status

### Context

The person's marital status. Sent as `marital_status`.

### Valid Values

<!-- VALUES:marital_status START -->

- Divorced
- Married
- Separated
- Single
- Widowed

<!-- VALUES:marital_status END -->

## person_status

### Context

These are the enrollment stages for person records. People with applications are applicants, people without applications are inquiries, prospects are people from specific recruiting sources or events, and students are admitted applications. Requests for admitted people or admitted applications therefore use `Student`, not `Applicant`.

### Valid Values

<!-- VALUES:person_status START -->

- Applicant
- Graduate
- Inquiry
- Prospect
- Student

<!-- VALUES:person_status END -->

## pipelines

### Context

These are various organizations, churches, or schools, that we expect inquires, applicants, and students to flow from. 

### Valid Values

<!-- VALUES:pipelines START -->

- Aspire Network
- Boston School of Ministry
- California Baptist University
- Calvary Baptist Church, Lake Havasu
- Charleston Southern University
- Cross Fellowship Church, Colorado Springs
- First Chinese Baptist Church of Fountain Valley
- Gateway Seminary Hawaii
- Gateway Seminary Northern Colorado
- Grace Church, San Diego
- HiWay Baptist Church, Mesa
- IMB Missionaries
- Kern County Southern Baptist Association
- Kwun Tong Swatow Baptist Church
- Nevada Baptist Convention
- Oklahoma Baptist University
- Resonate Church
- Saddleback Church, Hong Kong
- Salt Lake School of Theology
- SBC
- Spring of Life Church, Sacramento
- The Pillar Network
- Ukrainian Baptist Theological Seminary
- Valley Baptist Church, Bakersfield
- Valley Life Church, Phoenix
- Woodward Baptist Church, Fresno

<!-- VALUES:pipelines END -->

## program

### Context

This is a sister-value to degree but is more specific to the program. All programs relate to one degree, but each degree may have many programs. 

### Valid Values

<!-- VALUES:program START -->

- Basic Church Revitalization Certificate
- Bible Teaching Certificate
- Biblical Counseling Certificate
- Children's Ministry Certificate
- Chinese-English Bilingual Diploma in Divinity
- Chinese-English Bilingual Diploma in Theological Studies
- Chinese-English Bilingual Diploma of Theological Essentials
- Chinese-English Bilingual Master of Divinity
- Chinese-English Bilingual Master of Theological Essentials
- Chinese-English Bilingual Master of Theological Studies
- Chinese-English Bilingual Special Student
- Christian Counseling Certificate
- Church Planting Certificate
- Collegiate Ministry Certificate
- Concurrent Undergraduate Enrollment Status
- Diploma in Biblical Counseling
- Diploma in Christian Counseling
- Diploma in Divinity
- Diploma in Education Leadership
- Diploma in Global Engagement
- Diploma in Theological Essentials
- Diploma in Theological Studies
- Diploma of Missiological Essentials
- Doctor of Ministry
- Doctor of Philosophy
- English Special Student / Non-Degree Seeking Status
- Global Engagement Certificate
- IMB Qualification Certificate
- Intercultural Studies Certificate
- Korean-English Bilingual Diploma in Divinity
- Korean-English Bilingual Diploma in Educational Leadership
- Korean-English Bilingual Diploma in Global Engagement
- Korean-English Bilingual Diploma in Theological Studies
- Korean-English Bilingual Diploma of Theological Essentials
- Korean-English Bilingual Master of Arts in Educational Leadership
- Korean-English Bilingual Master of Divinity
- Korean-English Bilingual Master of Global Engagement
- Korean-English Bilingual Master of Theological Essentials
- Korean-English Bilingual Master of Theological Studies
- Korean-English Bilingual Special Student
- Limited Student Status
- Master of Arts in Christian Counseling
- Master of Arts in Educational Leadership
- Master of Arts in Intercultural Studies
- Master of Biblical and Theological Studies
- Master of Biblical Counseling
- Master of Divinity
- Master of Global Engagement
- Master of Missiological Essentials
- Master of Theological Essentials
- Master of Theological Studies
- Master of Theological Studies - Biblical Studies Concentration
- Master of Theological Studies - Theology Concentration
- Master of Theology
- Ministry to Women Certificate
- Pastoral Care Certificate
- Spanish-English Bilingual Diploma of Theological Essentials
- Spanish-English Bilingual Master of Theological Essentials
- Spiritual Formation Certificate
- Youth Ministry Certificate

<!-- VALUES:program END -->

## teachingsites

### Context

These are teaching sites where accepted students OR applicants may express interest in attending for some of their classes. 

### Valid Values

<!-- VALUES:teachingsites START -->

- Agricola in Finland
- Bakersfield Site at Kern County Southern Baptist Association
- Boston School of Ministry
- Burbank Site at Story City Church
- Colorado Springs Site at Cross Fellowship Church
- Fort Collins Site at Gateway Seminary Northern Colorado
- Fountain Valley Site at First Chinese Baptist Church
- Fresno Site at Woodward Park Baptist Church
- Honk Kong Site at Kwun Tong Swatow Baptist Church
- Honk Kong Site at Saddleback Church
- Honolulu Site at Hawaii Pacific School of Theology
- Lake Havasu Site at Calvary Baptist Church
- Las Vegas Site at Nevada Southern Baptist Convention
- Lviv Site at Ukrainian Baptist Theological Seminary
- Mesa Site at HiWay Baptist Church
- Milpitas Site at New Vision Church
- Phoenix Site at Valley Life Church
- Sacramento Site at SOL Bible Academy
- Salt Lake School of Theology
- San Diego Site at Grace Church
- Taipei Teaching Site
- Valley Baptist University, Bakersfield
- Wyoming Site in Casper

<!-- VALUES:teachingsites END -->

## standard_degree

### Context

The degree or program a person said they're interested in on an inquiry or RFI. Sent as `degree_interest`. For applications use `program` instead.

### Valid Values

<!-- VALUES:standard_degree START -->

- Bible Teaching Certificate
- Children's Ministry Certificate
- Chinese-English Bilingual Diploma in Divinity
- Chinese-English Bilingual Diploma in Theological Studies
- Chinese-English Bilingual Diploma of Theological Essentials
- Chinese-English Bilingual Master of Divinity
- Chinese-English Bilingual Master of Theological Essentials
- Chinese-English Bilingual Master of Theological Studies
- Chinese-English Bilingual Special Student
- Christian Counseling Certificate
- Concurrent Undergraduate Enrollment Status
- Diploma in Christian Counseling
- Diploma in Divinity
- Diploma in Education Leadership
- Diploma in Global Engagement
- Diploma in Theological Essentials
- Diploma in Theological Studies
- Doctor of Ministry
- Doctor of Philosophy
- Global Engagement Certificate
- IMB Qualification Certificate
- Intercultural Studies Certificate
- Korean-English Bilingual Diploma in Divinity
- Korean-English Bilingual Diploma in Educational Leadership
- Korean-English Bilingual Diploma in Global Engagement
- Korean-English Bilingual Diploma in Theological Studies
- Korean-English Bilingual Master of Arts in Educational Leadership
- Korean-English Bilingual Master of Divinity
- Korean-English Bilingual Master of Theological Essentials
- Korean-English Bilingual Master of Theological Studies
- Korean-English Bilingual Special Student
- LIST
- Master of Arts in Christian Counseling
- Master of Arts in Educational Leadership
- Master of Arts in Intercultural Studies
- Master of Biblical and Theological Studies
- Master of Biblical Counseling
- Master of Divinity
- Master of Global Engagement
- Master of Missiological Essentials
- Master of Theological Essentials
- Master of Theological Studies
- Master of Theological Studies - Biblical Studies Concentration
- Master of Theological Studies - Theology Concentration
- Master of Theology
- Ministry to Women Certificate
- MME
- Pastoral Care Certificate
- Spanish-English Bilingual Diploma of Theological Essentials
- Spanish-English Bilingual Master of Theological Essentials
- Special Student
- Spiritual Formation Certificate
- SPST
- Youth Ministry Certificate

<!-- VALUES:standard_degree END -->

## Decision Code

### Context

These values represent application decision stages, as set up in Slate (Database > Decision Codes, confirmed 2026-11-09):

- `AT` - Admit
- `ADP` - Admit - Provisional
- `AD` - Admit/Decline
- `AM` - Enroll (Admit/Matric)
- `DP` - Deposit Pending
- `DF` - Defer
- `DFI` - Defer - Incomplete
- `ADF` - Auto-Defer
- `ADF2` - Auto-Defer (2nd)
- `DN` - Deny
- `WL` - Waitlist
- `WA` - Waitlist Accept
- `WD` - Waitlist Decline
- `WT` - Withdraw
- `EXP` - Expired

"Admitted" means `AT`; "provisionally admitted" means `ADP`. `WT` is Withdraw and `WD` is Waitlist Decline, not the other way round.

### Valid Values

<!-- VALUES:app_code START -->

- AT
- ADP
- AD
- AM
- DP
- DF
- DFI
- ADF
- ADF2
- DN
- WL
- WA
- WD
- WT
- EXP

<!-- VALUES:app_code END -->

## Application Created Date (Start/End)

### Context

Use this to filter on when an application was created. A date range is sent as `app_createddate_start` for the inclusive beginning and `app_createddate_end` for the inclusive end. Dates must use `YYYY-MM-DD`. Leave either parameter empty when the request provides only one boundary.

## app_status

### Context

The application's funnel stage, sent as `app_status`. "Incomplete" or "missing materials" means `Awaiting Materials`; "ready to review" or "waiting on a decision" means `Awaiting Decision`; "started but not submitted" means `Awaiting Submission`.

### Valid Values

<!-- VALUES:app_status START -->

- Awaiting Submission
- Awaiting Materials
- Awaiting Payment
- Awaiting Decision
- Decided

<!-- VALUES:app_status END -->

## app_round

### Context

Which application an applicant used, sent as `app_round`. Master's, diploma and certificate programs use the first; "PhD" or "ThM" means the second; "DMin" or "Doctor of Ministry" means the third.

### Valid Values

<!-- VALUES:app_round START -->

- Application for Masters, Diplomas, & Certificates
- Application for PhD & ThM
- Application for Doctor of Ministry (D.Min.)

<!-- VALUES:app_round END -->

## dmin_term

### Context

DMin applications have no Fall/Spring/Summer term. They belong to a cohort that starts in January or July, sent as `dmin_term` (the application field `dmin_term`). Use it with `dmin_year`. A cohort counts in the academic year that ends in its year: January 2027 and July 2027 are both `year` 2026-2027, so "Fall 2026 applications" including DMin means DMin with `year=2026-2027` and no `term`.

### Valid Values

<!-- VALUES:dmin_term START -->

- January
- July

<!-- VALUES:dmin_term END -->

## dmin_cohort

### Context

The DMin cohort track (application field `dmin_cohort_generic`), sent as `dmin_cohort`. `dmin_year` is the cohort's 4-digit start year (e.g. `2027`) and is free text.

### Valid Values

<!-- VALUES:dmin_cohort START -->

- Arizona
- Chinese Bilingual
- Executive Leadership
- Korean Bilingual
- Online
- Other
- Southern California

<!-- VALUES:dmin_cohort END -->

## app_f1

### Context

Whether the applicant needs an F-1 student visa, sent as `app_f1`. "International students", "F-1" or "visa students" means `1`; "domestic" or "not F-1" means `0`.

### Valid Values

<!-- VALUES:app_f1 START -->

- 1
- 0

<!-- VALUES:app_f1 END -->

## Application Submitted and Decision Dates (Start/End)

### Context

`app_submitted_start` / `app_submitted_end` filter on when the application was submitted. `app_decision_date_start` / `app_decision_date_end` filter on when its decision was made; pair them with `app_code` for "admitted this month". Both are inclusive `YYYY-MM-DD` ranges, and either boundary may be left empty.

## Events

### Context

Four filters that apply together. A person matches when at least one of their event registrations (cancelled, declined and saved-for-later registrations don't count) satisfies every event filter that is set.

- `event_title` matches when the event's title contains the text, e.g. `Bible Teaching Conference` or `SBC`.
- `event_date_start` / `event_date_end` are an inclusive `YYYY-MM-DD` range on the event's date. For "anyone who came to any event", set `event_date_start` to `2000-01-01`.
- `event_attended` set to `1` keeps only registrations marked Attended. Leave it empty for "registered".

The results' `event_titles` column lists each person's events, newest first.
