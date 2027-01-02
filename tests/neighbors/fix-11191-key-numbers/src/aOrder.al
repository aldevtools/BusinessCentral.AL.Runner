// First by path: the Removed-only extensions of the GL tables, the live extensions of the LG tables. The object ids run the
// other way round, so object order and path order differ.
tableextension 76590 "LT RKN O1GL Gone" extends "LT RKN O1GL"
{
    fields { field(50102; C; Integer) { } }
    keys { key(KC; C) { ObsoleteState = Removed; } }
}
tableextension 76591 "LT RKN O2GL Gone" extends "LT RKN O2GL"
{
    fields { field(50102; C; Integer) { } }
    keys { key(KC; C) { ObsoleteState = Removed; } }
}
tableextension 76592 "LT RKN O1LG Live" extends "LT RKN O1LG"
{
    fields { field(50100; B; Integer) { } }
    keys { key(KB; B) { } }
}
tableextension 76593 "LT RKN O2LG Live" extends "LT RKN O2LG"
{
    fields { field(50100; B; Integer) { } }
    keys { key(KB; B) { } }
}
