import re
from pathlib import Path

import duckdb
import pandas as pd

HERE = Path(__file__).resolve().parent


def load_queries() -> dict[str, str]:
    """Read queries.sql and split it into {name: sql} using the '-- name:' lines."""
    text = (HERE / "queries.sql").read_text(encoding="utf-8")
    parts = re.split(r"^-- name:\s*(\S+)\s*$", text, flags=re.MULTILINE)
    return {parts[i]: parts[i + 1].strip().rstrip(";") for i in range(1, len(parts), 2)}


def connect() -> duckdb.DuckDBPyConnection:
    """Open DuckDB and load the data by running the setup_* queries."""
    if not (HERE / "data").exists():
        raise FileNotFoundError("No ./data folder yet. Run `python get_data.py` first.")
    con = duckdb.connect()
    # Lets queries.sql use short paths like 'data/file.csv' from any folder.
    con.execute(f"SET file_search_path = '{HERE.as_posix()}'")
    for name, sql in load_queries().items():
        if name.startswith("setup_"):
            con.execute(sql)
    return con


def run(con: duckdb.DuckDBPyConnection, name: str) -> pd.DataFrame:
    """Run one named query and return the result as a DataFrame."""
    return con.execute(load_queries()[name]).df()


if __name__ == "__main__":
    con = connect()
    pd.set_option("display.width", 160)
    for name in load_queries():
        if name.startswith("setup_"):
            continue
        print(f"\n=== {name} ===")
        print(run(con, name).head(15).to_string(index=False))
