import re
import uuid
from datetime import datetime, timezone
from pathlib import Path

import gspread
import pandas as pd
from google.oauth2.service_account import Credentials

SCOPES = [
    "https://www.googleapis.com/auth/spreadsheets.readonly",
    "https://www.googleapis.com/auth/drive.readonly",
]
KEY_FILE = "service_account.json"


def clean_column_name(name):
    """' Shift ID ' -> 'shift_id'"""
    name = re.sub(r"[^a-z0-9]+", "_", name.strip().lower())
    return name.strip("_")


def extract_sheet(spreadsheet, batch_id, loaded_at):
    for tab in spreadsheet.worksheets():
        rows = tab.get_all_values()
        if len(rows) < 2:
            continue  # empty tab

        columns = [clean_column_name(h) for h in rows[0]]
        df = pd.DataFrame(rows[1:], columns=columns)

        df["_source"] = f"google_sheets.{spreadsheet.title}.{tab.title}"
        df["_loaded_at"] = loaded_at
        df["_batch_id"] = batch_id

        out_dir = Path(f"data/raw/sheets/{spreadsheet.title}")
        out_dir.mkdir(parents=True, exist_ok=True)
        out_file = out_dir / f"{spreadsheet.title}.parquet"
        df.to_parquet(out_file, index=False)

        print(f"{spreadsheet.title}: {len(df)} rows -> {out_file}")


if __name__ == "__main__":
    creds = Credentials.from_service_account_file(KEY_FILE, scopes=SCOPES)
    client = gspread.authorize(creds)

    batch_id = uuid.uuid4().hex[:8]
    loaded_at = datetime.now(timezone.utc)

    for spreadsheet in client.openall():
        extract_sheet(spreadsheet, batch_id, loaded_at)