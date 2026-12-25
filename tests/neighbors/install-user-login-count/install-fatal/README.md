# The install that fails on BC: a shape the runner refuses that main answered
`CalcFields` with no company: `R4 Head."Shared With Line"` counts a `DataPerCompany = false` table by that table's own FlowField over a per-company table.
The files end in `.txt` so that the neighbor run does not compile them. In this folder: `d=$(mktemp -d); for f in *.txt; do cp "$f" "$d/${f%.txt}"; done`
Compile: `AL compile /project:$d /packagecachepath:<symbols of the BC version> /out:$d/app.app`
Install (from StefanMaron/MsDyn365Bc.On.Linux, container up): `. scripts/publish-app.sh; bc_publish_app $d/app.app http://localhost:7049/BC/dev`
Result on BC 27.5, 28.5 and 29.0: publish fails, "An unexpected error occurred after a database command was cancelled", stack `"R4 Reads".TryCalc` from `NoCompany`.
The `FieldRef.CalcField` form (`'CalcFields'` to `'FieldRef'` in `Reads.al`) fails on all three too (its 28.5 run had other row dates).
Field 21 ("SharedE With Line", the same condition over the empty `R4 Shared Empty`) is not read by the committed `Reads.al`. It was run apart, on BC 28.5 only, with `CalcFields` and `FieldRef.CalcField`: publish failed for both.
