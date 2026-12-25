table 61000 "RAC Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
        field(3; Grp; Code[10]) { }
        field(4; Num; Integer) { InitValue = 7; }
        field(5; Pic; Blob) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

page 61000 "RAC List"
{
    PageType = List;
    SourceTable = "RAC Row";
    ApplicationArea = All;
    layout { area(Content) { repeater(Rows) { field("Code"; Rec."Code") { ApplicationArea = All; } field(Grp; Rec.Grp) { ApplicationArea = All; } } } }
}

page 61001 "RAC Card"
{
    PageType = Card;
    SourceTable = "RAC Row";
    ApplicationArea = All;
    layout { area(Content) { field("Code"; Rec."Code") { ApplicationArea = All; } field(Grp; Rec.Grp) { ApplicationArea = All; } } }
}

page 61002 "RAC Sets On Close"
{
    PageType = Card;
    SourceTable = "RAC Row";
    ApplicationArea = All;
    layout { area(Content) { field("Code"; Rec."Code") { ApplicationArea = All; } field(Grp; Rec.Grp) { ApplicationArea = All; } } }

    trigger OnClosePage()
    var
        Other: Record "RAC Row";
    begin
        Other."Code" := 'SET';
        CurrPage.SetRecord(Other);
    end;
}

page 61003 "RAC List Sets On Close"
{
    PageType = List;
    SourceTable = "RAC Row";
    ApplicationArea = All;
    layout { area(Content) { repeater(Rows) { field("Code"; Rec."Code") { ApplicationArea = All; } field(Grp; Rec.Grp) { ApplicationArea = All; } } } }

    trigger OnClosePage()
    var
        Other: Record "RAC Row";
    begin
        Other."Code" := 'SET';
        CurrPage.SetRecord(Other);
    end;
}

page 61004 "RAC Sets On Query Close"
{
    PageType = Card;
    SourceTable = "RAC Row";
    ApplicationArea = All;
    layout { area(Content) { field("Code"; Rec."Code") { ApplicationArea = All; } field(Grp; Rec.Grp) { ApplicationArea = All; } } }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Other: Record "RAC Row";
    begin
        Other."Code" := 'SET';
        CurrPage.SetRecord(Other);
        exit(true);
    end;
}

codeunit 61000 "RAC Data"
{
    // All rows are in group C; R is row A with a view on the group.
    procedure Rows(var R: Record "RAC Row"; Codes: Text)
    var
        Row: Record "RAC Row";
        I: Integer;
    begin
        Row.DeleteAll();
        for I := 1 to StrLen(Codes) do begin
            Row.Init();
            Row."Code" := CopyStr(Codes, I, 1);
            Row.Name := 'stored' + Row."Code";
            Row.Grp := 'C';
            Row.Num := 3;
            Row.Insert();
        end;
        Commit();
        R.Get('A');
        R.SetRange(Grp, 'C');
    end;

    procedure LeaveView(Which: Code[10])
    var
        Row: Record "RAC Row";
    begin
        Row.Get(Which);
        Row.Grp := 'X';
        Row.Modify();
    end;

    procedure Show(R: Record "RAC Row"): Text
    begin
        exit(R."Code" + '/' + R.Name + '/' + R.Grp + '/' + Format(R.Num));
    end;
}
