# pubinfo-tools
Tools for managing and loading the California “pubinfo” legislative dataset into a MySQL database.

The pubinfo dataset is very large (180k+ files).
It is not stored in this repository — only the scripts, schema, and support tooling are tracked.

pubinfo-tools/
│
├── README.md     (after we add it)
├── .gitignore
│
├── scripts/
│   ├── loadData.sh
│   ├── loadLOB.sh
│   ├── sanitize-files.sh
│   ├── cleanup.sh
│   ├── full-refresh.sh
│   ├── smart-update.sh
│   ├── verify-refresh.sh
│   └── verify-refresh-diff.sh
│
├── python/
│   (empty for now, we’ll add extractors later)
│
└── schema/
    ├── capublic.sql
    ├── … all table sql …
    ├── tables_lc.lst
    └── tables_uc.lst


Tools for downloading, normalizing, loading, and diffing the 
California Legislature "pubinfo" data into a MySQL database.

This project creates a reproducible, automatable ETL pipeline for:

- California Codes (with XML section text)
- Bills, bill versions, history, committees, votes, etc.

## Project Structure

- `scripts/` — All shell automation scripts (download, load, cleanup, verify)
- `python/` — XML parsing utilities (plain text, markdown, diffing)
- `schema/` — All SQL table definitions + table lists

## Requirements

- macOS or Linux
- zsh or bash
- MySQL 8+ (local)
- Python 3.10+
- `dos2unix`, `curl`, `unzip`

## Typical Workflow

### 1. Download & Update Data
scripts/smart-update.sh
scripts/full-refresh.sh
scripts/sanitize-files.sh
### 2. Load Database Schema + Base Tables
scripts/loadData.sh
### 3. Load XML-based section text (.lob)
scripts/loadLOB.sh
### 4. Cleanup temporary files
### 5. Verify database contents
scripts/verify-refresh.sh
scripts/verify-refresh-diff.sh

## FUTURE TASKS

This section exists to ensure important follow-up work is not forgotten.

### 1. Script polish & reliability
- Improve progress indicators in long-running scripts (better spinners, percentages).
- Add centralized logging (e.g., a `logs/` folder with timestamped files).
- Improve error handling for partial downloads or corrupt ZIP files.
- Auto-detect current pubinfo ZIP name/year rather than hardcoding values.
- Standardize environment variable usage and reduce duplicated code across scripts.

### 2. XML → plain text / markdown extraction (Python)
Add Python utilities in `python/` to extract clean, usable text from `content_xml`:

- `extract_plain_text.py`
  - Strip CAML namespaces.
  - Convert `<p>` blocks to plain paragraphs.
  - Preserve enumerations: `(a)`, `(1)`, `(A)`, etc.
  - Collapse spans (like `EnSpace`) into normal whitespace.
  - Output either:
    - a new DB column (`content_plain`), or
    - standalone `.txt` files per section.

- `extract_markdown.py`
  - Add light Markdown formatting for headings, subparagraphs, and numbering.

- `diff_versions.py`
  - Show differences in section text across refreshes.
  - Generate unified diffs and/or summary CSV outputs.

### 3. End-to-end pipeline script
Create a `run-all.sh` that performs the full refresh sequence:

1. Download or smart-update the pubinfo ZIP.
2. Run `sanitize-files.sh`.
3. Run `loadData.sh`.
4. Run `loadLOB.sh`.
5. Run verification scripts.
6. Optionally run Python extraction scripts.

This will allow a full refresh with a single command.

### 4. Version diffing & snapshots
- Store snapshots of important tables (e.g., `law_section_tbl`) in a `snapshots/` folder.
- Compare snapshots against current data to see:
  - New sections
  - Modified sections
  - Deleted sections
- Produce both machine-readable outputs (CSV/JSON) and human-readable summaries.

### 5. Schema drift detection
Add a validation tool that:

- Reads all `schema/*.sql` files.
- Compares them to the **actual** MySQL schema.
- Reports:
  - Missing indexes
  - Type mismatches
  - Extra columns/tables in DB
  - Schema files that need updating

Useful to prevent unnoticed drift between the upstream dataset and our expected structure.

### 6. Documentation & reproducibility improvements
- Add a “Quick Start” guide with copy/paste commands.
- Provide example queries for exploring law text, bills, committees, etc.
- Document environment setup (MySQL config, enabling `local_infile`, etc.).
- Add guidance for handling and storing extremely large numbers of `.lob` files.

