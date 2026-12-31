table 50100 "R4 Head"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Txt; Text[30]) { }
        field(3; Grp; Code[10]) { }
    }
    keys { key(PK; "No.") { } }
}

table 50101 "R4 Line"
{
    fields
    {
        field(1; "Head No."; Code[10]) { }
        field(2; "Line No."; Integer) { }
    }
    keys { key(PK; "Head No.", "Line No.") { } }
}

codeunit 50100 "R4 Log"
{
    SingleInstance = true;
    var
        T: Text;

    procedure Add(S: Text)
    begin
        T += S + ' ';
    end;

    procedure Take() R: Text
    begin
        R := T.TrimEnd();
        T := '';
    end;
}

page 50101 "R4 Line1"
{
    PageType = ListPart;
    SourceTable = "R4 Line";
    layout { area(Content) { repeater(R) { field("Head No."; Rec."Head No.") { ApplicationArea = All; } } } }
    var
        Log: Codeunit "R4 Log";
    trigger OnAfterGetRecord()
    begin
        Log.Add('1G' + Rec."Head No.");
    end;
    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('1C' + Rec."Head No.");
    end;
}

page 50102 "R4 Line2"
{
    PageType = ListPart;
    SourceTable = "R4 Line";
    layout { area(Content) { repeater(R) { field("Head No."; Rec."Head No.") { ApplicationArea = All; } } } }
    var
        Log: Codeunit "R4 Log";
    trigger OnAfterGetRecord()
    begin
        Log.Add('2G' + Rec."Head No.");
    end;
    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('2C' + Rec."Head No.");
    end;
}

page 50103 "R4 Line3"
{
    PageType = ListPart;
    SourceTable = "R4 Line";
    layout { area(Content) { repeater(R) { field("Head No."; Rec."Head No.") { ApplicationArea = All; } } } }
    var
        Log: Codeunit "R4 Log";
    trigger OnAfterGetRecord()
    begin
        Log.Add('3G' + Rec."Head No.");
    end;
    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('3C' + Rec."Head No.");
    end;
}

page 50104 "R4 Line4"
{
    PageType = ListPart;
    SourceTable = "R4 Line";
    layout { area(Content) { repeater(R) { field("Head No."; Rec."Head No.") { ApplicationArea = All; } } } }
    var
        Log: Codeunit "R4 Log";
    trigger OnAfterGetRecord()
    begin
        Log.Add('4G' + Rec."Head No.");
    end;
    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('4C' + Rec."Head No.");
    end;
}

page 50105 "R4 Own1"
{
    PageType = ListPart;
    SourceTable = "R4 Head";
    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { ApplicationArea = All; } } } }
    var
        Log: Codeunit "R4 Log";
    trigger OnAfterGetRecord()
    begin
        Log.Add('uG' + Rec."No.");
    end;
    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('uC' + Rec."No.");
    end;
}

page 50106 "R4 Own2"
{
    PageType = ListPart;
    SourceTable = "R4 Head";
    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { ApplicationArea = All; } } } }
    var
        Log: Codeunit "R4 Log";
    trigger OnAfterGetRecord()
    begin
        Log.Add('vG' + Rec."No.");
    end;
    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('vC' + Rec."No.");
    end;
}

page 50110 "R4 P0"
{
    PageType = List;
    SourceTable = "R4 Head";
    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { ApplicationArea = All; } } } }
    var
        Log: Codeunit "R4 Log";
    trigger OnAfterGetRecord()
    begin
        Log.Add('G' + Rec."No.");
    end;
    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."No.");
    end;
}

page 50111 "R4 P1"
{
    PageType = List;
    SourceTable = "R4 Head";
    layout
    {
        area(Content)
        {
            repeater(R) { field("No."; Rec."No.") { ApplicationArea = All; } }
            part(A; "R4 Line1") { ApplicationArea = All; SubPageLink = "Head No." = field("No."); }
        }
    }
    var
        Log: Codeunit "R4 Log";
    trigger OnAfterGetRecord()
    begin
        Log.Add('G' + Rec."No.");
    end;
    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."No.");
    end;
}

page 50112 "R4 P2"
{
    PageType = List;
    SourceTable = "R4 Head";
    layout
    {
        area(Content)
        {
            repeater(R) { field("No."; Rec."No.") { ApplicationArea = All; } }
            part(B; "R4 Line2") { ApplicationArea = All; SubPageLink = "Head No." = field("No."); }
            part(A; "R4 Line1") { ApplicationArea = All; SubPageLink = "Head No." = field("No."); }
        }
    }
    var
        Log: Codeunit "R4 Log";
    trigger OnAfterGetRecord()
    begin
        Log.Add('G' + Rec."No.");
    end;
    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."No.");
    end;
}

page 50113 "R4 P3"
{
    PageType = List;
    SourceTable = "R4 Head";
    layout
    {
        area(Content)
        {
            repeater(R) { field("No."; Rec."No.") { ApplicationArea = All; } }
            part(C; "R4 Line3") { ApplicationArea = All; SubPageLink = "Head No." = field("No."); }
            part(A; "R4 Line1") { ApplicationArea = All; SubPageLink = "Head No." = field("No."); }
            part(B; "R4 Line2") { ApplicationArea = All; SubPageLink = "Head No." = field("No."); }
        }
    }
    var
        Log: Codeunit "R4 Log";
    trigger OnAfterGetRecord()
    begin
        Log.Add('G' + Rec."No.");
    end;
    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."No.");
    end;
}

page 50114 "R4 P4"
{
    PageType = List;
    SourceTable = "R4 Head";
    layout
    {
        area(Content)
        {
            repeater(R) { field("No."; Rec."No.") { ApplicationArea = All; } }
            part(C; "R4 Line3") { ApplicationArea = All; SubPageLink = "Head No." = field("No."); }
            part(A; "R4 Line1") { ApplicationArea = All; SubPageLink = "Head No." = field("No."); }
            part(D; "R4 Line4") { ApplicationArea = All; SubPageLink = "Head No." = field("No."); }
            part(B; "R4 Line2") { ApplicationArea = All; SubPageLink = "Head No." = field("No."); }
        }
    }
    var
        Log: Codeunit "R4 Log";
    trigger OnAfterGetRecord()
    begin
        Log.Add('G' + Rec."No.");
    end;
    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."No.");
    end;
}

page 50120 "R4 OwnNo"
{
    PageType = List;
    SourceTable = "R4 Head";
    layout
    {
        area(Content)
        {
            repeater(R) { field("No."; Rec."No.") { ApplicationArea = All; } }
            part(U; "R4 Own1") { ApplicationArea = All; SubPageLink = "No." = field("No."); }
        }
    }
    var
        Log: Codeunit "R4 Log";
    trigger OnAfterGetRecord()
    begin
        Log.Add('G' + Rec."No.");
    end;
    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."No.");
    end;
}

page 50121 "R4 OwnNone"
{
    PageType = List;
    SourceTable = "R4 Head";
    layout
    {
        area(Content)
        {
            repeater(R) { field("No."; Rec."No.") { ApplicationArea = All; } }
            part(U; "R4 Own1") { ApplicationArea = All; }
        }
    }
    var
        Log: Codeunit "R4 Log";
    trigger OnAfterGetRecord()
    begin
        Log.Add('G' + Rec."No.");
    end;
    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."No.");
    end;
}

page 50122 "R4 OwnGrp"
{
    PageType = List;
    SourceTable = "R4 Head";
    layout
    {
        area(Content)
        {
            repeater(R) { field("No."; Rec."No.") { ApplicationArea = All; } }
            part(U; "R4 Own1") { ApplicationArea = All; SubPageLink = Grp = field(Grp); }
        }
    }
    var
        Log: Codeunit "R4 Log";
    trigger OnAfterGetRecord()
    begin
        Log.Add('G' + Rec."No.");
    end;
    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."No.");
    end;
}

page 50123 "R4 OwnTwo"
{
    PageType = List;
    SourceTable = "R4 Head";
    layout
    {
        area(Content)
        {
            repeater(R) { field("No."; Rec."No.") { ApplicationArea = All; } }
            part(V; "R4 Own2") { ApplicationArea = All; }
            part(U; "R4 Own1") { ApplicationArea = All; }
        }
    }
    var
        Log: Codeunit "R4 Log";
    trigger OnAfterGetRecord()
    begin
        Log.Add('G' + Rec."No.");
    end;
    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."No.");
    end;
}
