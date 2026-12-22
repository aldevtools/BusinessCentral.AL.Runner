// An object of a dependency app: the runner's program holds it as the Base Application's objects are held in the probe.
report 50150 "NGD Report" { ProcessingOnly = true; dataset { dataitem(Row; Integer) { } } }
table 50151 "NGD Row" { fields { field(1; "No."; Code[20]) { } } keys { key(PK; "No.") { Clustered = true; } } }
