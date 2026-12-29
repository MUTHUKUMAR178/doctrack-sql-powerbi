import json
from getpass import getpass

import mysql.connector
from openpyxl import Workbook

# 1. Connect
connection = mysql.connector.connect(
    host="localhost",
    user="analyst_user",
    password=getpass("Password: "),
    database="doctrack_db"
)

# 2. Read pending cases
cursor = connection.cursor(dictionary=True)
cursor.execute("""
    SELECT merchant_name, ticket_id, doc_type, pending_reason, hrs_waiting
    FROM v_pending_followups
    ORDER BY hrs_waiting DESC
""")
rows = cursor.fetchall()
connection.close()
print("Total pending:", len(rows))

# 3. Write reminders
def reminder(row):
    if row["pending_reason"].startswith("Shared"):
        return "No reminder. Our team must review."
    if row["pending_reason"].startswith("Rejected"):
        return f"Hi {row['merchant_name']}, please re-upload the {row['doc_type']} for {row['ticket_id']}."
    return f"Hi {row['merchant_name']}, please share the {row['doc_type']} for {row['ticket_id']}."

# 4. Save Excel
book = Workbook()
sheet = book.active
sheet.append(["Merchant", "Ticket", "Document", "Reason", "Hours waiting", "Message"])
for row in rows:
    sheet.append([row["merchant_name"], row["ticket_id"], row["doc_type"],
                  row["pending_reason"], row["hrs_waiting"], reminder(row)])
book.save("followups.xlsx")
print("Excel report saved")

# 5. Save data for the web page
data = []
for row in rows:
    data.append({
        "merchant": row["merchant_name"],
        "ticket": row["ticket_id"],
        "hours": float(row["hrs_waiting"])
    })
with open("data.js", "w") as file:
    file.write("const followups = " + json.dumps(data) + ";")
print("data.js saved")
