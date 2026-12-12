import gspread
from google.oauth2.service_account import Credentials

SCOPES = [
    "https://www.googleapis.com/auth/spreadsheets.readonly",
    "https://www.googleapis.com/auth/drive.readonly",
]

creds = Credentials.from_service_account_file("service_account.json", scopes=SCOPES)
client = gspread.authorize(creds)

for spreadsheet in client.openall():
    print("\n==========", spreadsheet.title, "==========")
    for tab in spreadsheet.worksheets():
        rows = tab.get_all_values()
        print(f"\nTab: {tab.title}  ({len(rows)} rows)")
        for row in rows[:4]:
            print(row)