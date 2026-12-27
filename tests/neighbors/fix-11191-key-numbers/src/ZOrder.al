// Last by path (see AOrder.al).
tableextension 76580 "LT RKN O1GL Live" extends "LT RKN O1GL"
{
    fields { field(50100; B; Integer) { } }
    keys { key(KB; B) { } }
}
tableextension 76581 "LT RKN O2GL Live" extends "LT RKN O2GL"
{
    fields { field(50100; B; Integer) { } }
    keys { key(KB; B) { } }
}
tableextension 76582 "LT RKN O1LG Gone" extends "LT RKN O1LG"
{
    fields { field(50102; C; Integer) { } }
    keys { key(KC; C) { ObsoleteState = Removed; } }
}
tableextension 76583 "LT RKN O2LG Gone" extends "LT RKN O2LG"
{
    fields { field(50102; C; Integer) { } }
    keys { key(KC; C) { ObsoleteState = Removed; } }
}
