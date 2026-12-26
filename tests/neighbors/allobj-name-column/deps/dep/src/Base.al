// The objects the extension objects of the neighbor app extend.
table 50110 "AN Dep Row" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }
page 50110 "AN Dep Page" { SourceTable = "AN Dep Row"; layout { area(Content) { field(Id; Rec.Id) { } } } }
enum 50110 "AN Dep Enum" { Extensible = true; value(0; A) { } }
report 50110 "AN Dep Report" { ProcessingOnly = true; dataset { dataitem(R; "AN Dep Row") { } } }
permissionset 50110 "AN Dep PermSet" { Permissions = tabledata "AN Dep Row" = R; }
