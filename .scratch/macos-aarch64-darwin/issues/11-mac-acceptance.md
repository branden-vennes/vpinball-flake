# 11: Mac acceptance run

**What to build:** The owner runs the built application on a real Mac against the acceptance tables. Done means it launches, renders and plays each table, with PinMAME sound and DMD output. DOF hardware, OpenXR and the frontend are best-effort. Anything that fails becomes a new ticket. The list of table names and versions must be filled in first.

**Blocked by:** 08

**Status:** ready-for-human

- [ ] `acceptance-tables.md` lists the tables (names and versions)
- [ ] Each table launches, renders and plays on a Mac, or a ticket exists for the failure
- [ ] PinMAME sound and DMD output confirmed on at least one ROM table
- [ ] Best-effort items (DOF, OpenXR, frontend) are recorded as working or not
