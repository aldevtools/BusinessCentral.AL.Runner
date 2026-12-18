tableextension 50883 "NFI Several C" extends "NFI Several"
{
    fields
    {
        field(50882; "NFI Second"; Integer) { }
    }

    keys
    {
        key(BySecond; "NFI Second") { }
    }
}

tableextension 50882 "NFI Several B" extends "NFI Several"
{
    fields
    {
        field(50881; "NFI First"; Integer) { }
    }

    keys
    {
        key(ByFirst; "NFI First") { }
    }
}
