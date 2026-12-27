# Database Views for QoWrite and QoqoroSheet

Turns a table in a document into a small database with views, in the manner of Notion and Obsidian.
Inspired by [bgarciamoura/obsidian-notion-bases-plugin](https://github.com/bgarciamoura/obsidian-notion-bases-plugin);
written from scratch in Luau, QoWrite's sandboxed programs. Not affiliated with Notion or Obsidian.

- **Source data** is a table named `Base_Data` (a header row, then one row per record); formulas start with `=`.
- **Views** are drawn in the document by programs: table, board, gallery and list, calendar and timeline, chart.
  Running a view again replaces it, so views never pile up.
- **Relations, lookups and rollups** between `Base_Data` and `Base_Related`.
- **Vault notes** as a table: every note in a folder is a row, its named fields the columns.
- **QoqoroSheet**: open the table in the spreadsheet editor, push to it and pull from it.

Right-click a table in QoWrite for the menu *Database Views*; three templates (*Project & Task Tracker*,
*Research & Reading Hub*, *Vault Folder Index*) are under Misc → Templates.

## Settings, as custom fields in the document

| Field | Example | Meaning |
|---|---|---|
| `BaseName` | `Product Roadmap` | The database's title and sheet name |
| `BaseFolder` | `Projects` | Folder of notes for *Vault notes* |
| `BaseSheetPath` | `bases/projects.xlsx` | The linked spreadsheet (`.xlsx` or `.csv`) |
| `BaseGroupBy` | `Status` | Column the board and the chart group by |
| `BaseFilter` | `Status!=Done AND Priority=High` | Filter (`=`, `!=`, `>`, `>=`, `<`, `<=`, `~`, `is_empty`, `is_not_empty`) |
| `BaseSort` | `Priority:desc,Due:asc` | Sort order |
| `BaseSubtaskCol` | `Parent` | Column naming a record's parent (three levels) |
| `BaseChartX` / `BaseChartY` / `BaseChartAgg` | `Status` / `Budget` / `sum` | The chart (`count`, `sum`, `avg`, `min`, `max`) |
| `BaseCalendarMonth` | `2026-12` | Month of the calendar (default: the first due date's) |
| `BaseColumns` | `Status,Owner,Due` | Fields shown by *Vault notes* |

The programs are built from `src/` with `python3 src/build.py`.
