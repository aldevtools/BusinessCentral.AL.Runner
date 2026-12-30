// Activate() beside an own Activate(): the access modifier, the declaring object, a shown Card and a hosted part.
page 65382 "OPR2 APub" { PageType = Card; SourceTable = "OPR2 Row"; }
page 65383 "OPR2 AInt" { PageType = Card; SourceTable = "OPR2 Row"; }

pageextension 65382 "OPR2 APub Ext" extends "OPR2 APub"
{
    actions { addlast(Processing) { action(Go) { ApplicationArea = All; trigger OnAction() begin CurrPage.Activate(); end; } } }

    var
        Log: Codeunit "OPR2 Log";

    procedure Activate() begin Log.Add('own'); end;
}

pageextension 65383 "OPR2 AInt Ext" extends "OPR2 AInt"
{
    actions { addlast(Processing) { action(Go) { ApplicationArea = All; trigger OnAction() begin CurrPage.Activate(); end; } } }

    var
        Log: Codeunit "OPR2 Log";

    internal procedure Activate() begin Log.Add('own'); end;
}

page 65386 "OPR2 BPub"
{
    PageType = Card;
    SourceTable = "OPR2 Row";

    var
        Log: Codeunit "OPR2 Log";

    procedure Activate() begin Log.Add('own'); end;
}

pageextension 65386 "OPR2 BPub Ext" extends "OPR2 BPub"
{
    actions { addlast(Processing) { action(Go) { ApplicationArea = All; trigger OnAction() begin CurrPage.Activate(); end; } } }
}

page 65388 "OPR2 Part"
{
    PageType = CardPart;
    SourceTable = "OPR2 Row";
}

pageextension 65388 "OPR2 Part Ext" extends "OPR2 Part"
{
    actions { addlast(Processing) { action(Go) { ApplicationArea = All; trigger OnAction() begin CurrPage.Activate(); end; } } }

    var
        Log: Codeunit "OPR2 Log";

    local procedure Activate() begin Log.Add('own'); end;
}

page 65389 "OPR2 Host"
{
    PageType = Card;
    SourceTable = "OPR2 Row";

    layout { area(Content) { part(P; "OPR2 Part") { ApplicationArea = All; } } }
}
