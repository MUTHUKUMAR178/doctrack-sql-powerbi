# doctrack-sql-powerbi
Merchant document request tracker built with MySQL and Power BI: upload and review tracking, pending follow-ups and TAT breaches (prototype on dummy data).
[Dashboard](dashboard.png)

## How to run

1. Run the original setup SQL files in MySQL.
2. Run `01_sla_views.sql`, `02_seed_data_part1.sql`,
   `03_seed_data_part2.sql` and `04_deadline_check.sql` in order.
3. Set a password for the report user (run as root):
   ```sql
   ALTER USER 'analyst_user'@'localhost' IDENTIFIED BY 'choose_your_password';
   GRANT SELECT ON doctrack_db.v_pending_followups TO 'analyst_user'@'localhost';
   ```
4. `pip install mysql-connector-python openpyxl`
5. `python my_report.py` and enter the password you chose.

   
## Dashboard
![DocTrack dashboard](dashboard_final.jpeg)

## Features
- SQL views flag requests as Met, Submitted late, Breached, Due soon or Open
- Triggers block a document due date later than the case deadline
- Power BI dashboard for pending follow-ups and on-time rate
- Python script exports follow-ups with reminder messages to Excel

## Power BI file

`DocTrack.pbix` is the dashboard for this project. It shows total requests,
pending follow-ups, case TAT breaches, merchant on-time rate and average
review and response times, using made-up data.

Download it and open it in Power BI Desktop. Refreshing the data needs
your own local `doctrack_db` MySQL database.
