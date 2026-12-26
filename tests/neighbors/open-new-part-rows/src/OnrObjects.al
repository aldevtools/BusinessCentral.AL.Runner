table 50102 "ONR Host"
{
    fields { field(1; "No."; Code[20]) { } field(2; Name; Text[30]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}
table 50103 "ONR Line"
{
    fields { field(1; "Code"; Code[10]) { } field(2; "Host No."; Code[20]) { } }
    keys { key(PK; "Code") { Clustered = true; } }
}
table 50104 "ONR Host Two"
{
    fields { field(1; "No."; Code[20]) { } field(2; Name; Text[30]) { } field(3; Kind; Code[10]) { } }
    keys { key(PK; "No.", Kind) { Clustered = true; } }
}
table 50105 "ONR Host Int"
{
    fields { field(1; "No."; Integer) { } field(2; Name; Text[30]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}
table 50106 "ONR Line Int"
{
    fields { field(1; "Code"; Code[10]) { } field(2; "Host No."; Integer) { } }
    keys { key(PK; "Code") { Clustered = true; } }
}
table 50107 "ONR Host Text"
{
    fields { field(1; "No."; Text[20]) { } field(2; Name; Text[30]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}
table 50108 "ONR Line Text"
{
    fields { field(1; "Code"; Code[10]) { } field(2; "Host No."; Text[20]) { } }
    keys { key(PK; "Code") { Clustered = true; } }
}
table 50109 "ONR Host Numbered"
{
    fields { field(1; "No."; Code[20]) { } field(2; Name; Text[30]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
    trigger OnInsert()
    begin
        "No." := 'N1';
    end;
}
table 50110 "ONR Host Fails"
{
    fields { field(1; "No."; Code[20]) { } field(2; Name; Text[30]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
    trigger OnInsert()
    begin
        Error('no insert');
    end;
}
table 50299 "ONR Host Init"
{
    fields { field(1; "No."; Code[20]) { InitValue = 'X'; } field(2; Name; Text[30]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}
table 50111 "ONR Line Keyed"
{
    fields { field(1; "Host No."; Code[20]) { } field(2; "Code"; Code[10]) { } }
    keys { key(PK; "Host No.", "Code") { Clustered = true; } }
}
page 50112 "ONR Edit"
{
    PageType = ListPart;
    SourceTable = "ONR Line";
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(CodeCtl; Rec."Code") { ApplicationArea = All; }
            }
        }
    }
}
page 50113 "ONR RO"
{
    PageType = ListPart;
    SourceTable = "ONR Line";
    Editable = false;
    InsertAllowed = false;
    ModifyAllowed = false;
    DeleteAllowed = false;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(CodeCtl; Rec."Code") { ApplicationArea = All; }
            }
        }
    }
}
page 50114 "ONR Trace"
{
    PageType = ListPart;
    SourceTable = "ONR Line";
    Editable = false;
    InsertAllowed = false;
    ModifyAllowed = false;
    DeleteAllowed = false;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(CodeCtl; Rec."Code") { ApplicationArea = All; }
            }
        }
    }
    trigger OnOpenPage()
    begin
    end;
    trigger OnAfterGetRecord()
    begin
    end;
    trigger OnAfterGetCurrRecord()
    begin
    end;
}
page 50115 "ONR Editable False"
{
    PageType = ListPart;
    SourceTable = "ONR Line";
    Editable = false;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(CodeCtl; Rec."Code") { ApplicationArea = All; }
            }
        }
    }
}
page 50116 "ONR RO Int"
{
    PageType = ListPart;
    SourceTable = "ONR Line Int";
    Editable = false;
    InsertAllowed = false;
    ModifyAllowed = false;
    DeleteAllowed = false;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(CodeCtl; Rec."Code") { ApplicationArea = All; }
            }
        }
    }
}
page 50117 "ONR RO Text"
{
    PageType = ListPart;
    SourceTable = "ONR Line Text";
    Editable = false;
    InsertAllowed = false;
    ModifyAllowed = false;
    DeleteAllowed = false;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(CodeCtl; Rec."Code") { ApplicationArea = All; }
            }
        }
    }
}
page 50118 "ONR RO Keyed"
{
    PageType = ListPart;
    SourceTable = "ONR Line Keyed";
    Editable = false;
    InsertAllowed = false;
    ModifyAllowed = false;
    DeleteAllowed = false;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(CodeCtl; Rec."Code") { ApplicationArea = All; }
            }
        }
    }
}
page 50119 "ONR Edit Keyed"
{
    PageType = ListPart;
    SourceTable = "ONR Line Keyed";
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(CodeCtl; Rec."Code") { ApplicationArea = All; }
            }
        }
    }
}
page 50120 "ONR RO View"
{
    PageType = ListPart;
    SourceTable = "ONR Line";
    Editable = false;
    InsertAllowed = false;
    ModifyAllowed = false;
    DeleteAllowed = false;
    SourceTableView = sorting("Code");
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(CodeCtl; Rec."Code") { ApplicationArea = All; }
            }
        }
    }
}
page 50121 "ONR RO Card"
{
    PageType = CardPart;
    SourceTable = "ONR Line";
    Editable = false;
    InsertAllowed = false;
    ModifyAllowed = false;
    DeleteAllowed = false;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(CodeCtl; Rec."Code") { ApplicationArea = All; }
            }
        }
    }
}
page 50122 "ONR RO Temp"
{
    PageType = ListPart;
    SourceTable = "ONR Line";
    Editable = false;
    InsertAllowed = false;
    ModifyAllowed = false;
    DeleteAllowed = false;
    SourceTableTemporary = true;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(CodeCtl; Rec."Code") { ApplicationArea = All; }
            }
        }
    }
    trigger OnOpenPage()
    begin
        Rec.Code := 'T';
        Rec.Insert();
    end;
}
page 50123 "ONR Nested"
{
    PageType = ListPart;
    SourceTable = "ONR Line";
    Editable = false;
    InsertAllowed = false;
    ModifyAllowed = false;
    DeleteAllowed = false;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(CodeCtl; Rec."Code") { ApplicationArea = All; }
            }
            part(Inner; "ONR Edit") { ApplicationArea = All; }
        }
    }
}
page 50124 "ONR H1"
{
    PageType = ListPlus;
    SourceTable = "ONR Host";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "ONR Edit") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
        }
    }
}
page 50125 "ONR H2"
{
    PageType = ListPlus;
    SourceTable = "ONR Host";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "ONR Edit") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
        }
    }
}
page 50126 "ONR H3"
{
    PageType = ListPlus;
    SourceTable = "ONR Host";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "ONR RO") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
        }
    }
}
page 50127 "ONR H4"
{
    PageType = ListPlus;
    SourceTable = "ONR Host";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "ONR Trace") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
        }
    }
    trigger OnOpenPage()
    begin
    end;
    trigger OnNewRecord(BelowxRec: Boolean)
    begin
    end;
    trigger OnAfterGetRecord()
    begin
    end;
    trigger OnAfterGetCurrRecord()
    begin
    end;
}
page 50128 "ONR H5"
{
    PageType = List;
    SourceTable = "ONR Host";
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "ONR RO") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
        }
    }
}
page 50129 "ONR H6"
{
    PageType = ListPlus;
    SourceTable = "ONR Host";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "ONR RO") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
        }
    }
    trigger OnOpenPage()
    begin
    end;
}
page 50130 "ONR H7"
{
    PageType = ListPlus;
    SourceTable = "ONR Host";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "ONR RO") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
        }
    }
}
page 50131 "ONR H8"
{
    PageType = ListPlus;
    SourceTable = "ONR Host";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "ONR Edit") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
        }
    }
}
page 50132 "ONR H9"
{
    PageType = ListPlus;
    SourceTable = "ONR Host";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "ONR RO") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Act) { ApplicationArea = All; trigger OnAction() begin end; }
        }
    }
}
page 50133 "ONR H10"
{
    PageType = ListPlus;
    SourceTable = "ONR Host";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
                field(V; Rec.Name) { ApplicationArea = All; trigger OnValidate() begin end; }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "ONR RO") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
        }
    }
}
page 50134 "ONR H11"
{
    PageType = ListPlus;
    SourceTable = "ONR Host";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
                field(Vv; MyText) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "ONR RO") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
        }
    }
    var
        MyText: Text;
}
page 50135 "ONR H12"
{
    PageType = ListPlus;
    SourceTable = "ONR Host";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "ONR RO") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
            systempart(Links; Links) { ApplicationArea = All; }
        }
    }
}
page 50136 "ONR H13"
{
    PageType = ListPlus;
    SourceTable = "ONR Host";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "ONR RO") { ApplicationArea = All; Caption = 'Rows'; ToolTip = 'Rows'; SubPageLink = "Host No." = field("No."); }
        }
    }
}
page 50137 "ONR H14"
{
    PageType = ListPlus;
    SourceTable = "ONR Host";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "ONR RO Keyed") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
        }
    }
}
page 50138 "ONR Calls"
{
    PageType = ListPlus;
    SourceTable = "ONR Host";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "ONR RO") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Act) { ApplicationArea = All; trigger OnAction() begin end; }
        }
    }
}
page 50139 "ONR R1"
{
    PageType = List;
    SourceTable = "ONR Host";
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "ONR Edit") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
        }
    }
}
page 50140 "ONR R2"
{
    PageType = List;
    SourceTable = "ONR Host";
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "ONR Edit") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
        }
    }
}
page 50141 "ONR R3"
{
    PageType = ListPlus;
    SourceTable = "ONR Host";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "ONR RO") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
        }
    }
}
page 50142 "ONR R4"
{
    PageType = ListPlus;
    SourceTable = "ONR Host";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "ONR Editable False") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
        }
    }
}
page 50143 "ONR R5"
{
    PageType = ListPlus;
    SourceTable = "ONR Host Two";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "ONR RO") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
        }
    }
}
page 50144 "ONR R6"
{
    PageType = ListPlus;
    SourceTable = "ONR Host Int";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "ONR RO Int") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
        }
    }
}
page 50145 "ONR R7"
{
    PageType = ListPlus;
    SourceTable = "ONR Host Text";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "ONR RO Text") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
        }
    }
}
page 50146 "ONR R8"
{
    PageType = ListPlus;
    SourceTable = "ONR Host Init";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "ONR RO") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
        }
    }
}
page 50147 "ONR R30"
{
    PageType = ListPlus;
    SourceTable = "ONR Host";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "ONR Trace") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
        }
    }
    trigger OnOpenPage()
    begin
    end;
    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Rec."No." := 'X';
    end;
}
page 50148 "ONR R9"
{
    PageType = ListPlus;
    SourceTable = "ONR Host Numbered";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "ONR Edit") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
        }
    }
}
page 50149 "ONR R10"
{
    PageType = ListPlus;
    SourceTable = "ONR Host Fails";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "ONR Edit") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
        }
    }
}
page 50150 "ONR R11"
{
    PageType = ListPlus;
    SourceTable = "ONR Host";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "ONR Edit") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
        }
    }
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        exit(true);
    end;
}
page 50151 "ONR R12"
{
    PageType = ListPlus;
    SourceTable = "ONR Host";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "ONR Edit") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
        }
    }
    trigger OnOpenPage()
    begin
    end;
}
page 50152 "ONR R13"
{
    PageType = List;
    SourceTable = "ONR Host";
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "ONR RO") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
        }
    }
    trigger OnOpenPage()
    begin
    end;
}
page 50153 "ONR R14"
{
    PageType = ListPlus;
    SourceTable = "ONR Host";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "ONR Edit") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
        }
    }
    trigger OnOpenPage()
    begin
    end;
}
page 50154 "ONR R15"
{
    PageType = ListPlus;
    SourceTable = "ONR Host";
    SourceTableView = sorting("No.");
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "ONR RO") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
        }
    }
}
page 50155 "ONR R16"
{
    PageType = ListPlus;
    SourceTable = "ONR Host";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "ONR RO View") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
        }
    }
}
page 50156 "ONR R17"
{
    PageType = ListPlus;
    SourceTable = "ONR Host";
    Editable = false;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "ONR RO") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
        }
    }
}
page 50157 "ONR R18"
{
    PageType = ListPlus;
    SourceTable = "ONR Host";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "ONR RO") { ApplicationArea = All; Visible = true; SubPageLink = "Host No." = field("No."); }
        }
    }
}
page 50158 "ONR R19"
{
    PageType = ListPlus;
    SourceTable = "ONR Host";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "ONR RO") { ApplicationArea = All; Editable = false; SubPageLink = "Host No." = field("No."); }
        }
    }
}
page 50159 "ONR R20"
{
    PageType = ListPlus;
    SourceTable = "ONR Host";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
            group(PG)
            {
                Visible = true;
            part(Lines; "ONR Edit") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
            }
        }
    }
}
page 50160 "ONR R21"
{
    PageType = ListPlus;
    SourceTable = "ONR Host";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "ONR RO") { ApplicationArea = All; SubPageView = sorting("Code"); SubPageLink = "Host No." = field("No."); }
        }
    }
}
page 50161 "ONR R22"
{
    PageType = ListPlus;
    SourceTable = "ONR Host";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "ONR RO") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
            part(Other; "ONR RO") { ApplicationArea = All; Provider = Lines; SubPageLink = Code = field(Code); }
        }
    }
}
page 50162 "ONR R23"
{
    PageType = ListPlus;
    SourceTable = "ONR Host";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "ONR RO") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
            part(Other; "ONR Edit") { ApplicationArea = All; }
        }
    }
}
page 50163 "ONR R24"
{
    PageType = ListPlus;
    SourceTable = "ONR Host";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "ONR RO Card") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
        }
    }
}
page 50164 "ONR R25"
{
    PageType = ListPlus;
    SourceTable = "ONR Host";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "ONR RO Temp") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
        }
    }
}
page 50165 "ONR R26"
{
    PageType = ListPlus;
    SourceTable = "ONR Host";
    SourceTableTemporary = true;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "ONR RO") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
        }
    }
}
page 50166 "ONR R27"
{
    PageType = ListPlus;
    SourceTable = "ONR Host";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "ONR RO") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
        }
    }
}
page 50168 "ONR R28"
{
    PageType = ListPlus;
    SourceTable = "ONR Host";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "ONR RO") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
        }
    }
}
page 50170 "ONR R29"
{
    PageType = ListPlus;
    SourceTable = "ONR Host";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "ONR Nested") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
        }
    }
}
page 50171 "ONR U Worksheet"
{
    PageType = Worksheet;
    SourceTable = "ONR Host";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "ONR RO") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
        }
    }
}
page 50172 "ONR U Card"
{
    PageType = Card;
    SourceTable = "ONR Host";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "ONR RO") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
        }
    }
}
page 50173 "ONR U Document"
{
    PageType = Document;
    SourceTable = "ONR Host";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "ONR RO") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
        }
    }
}
pageextension 50167 "ONR R27 Ext" extends "ONR R27"
{
}
codeunit 50169 "ONR Sub"
{
    [EventSubscriber(ObjectType::Page, Page::"ONR R28", 'OnOpenPageEvent', '', false, false)]
    local procedure OnOpenR28(var Rec: Record "ONR Host")
    begin
    end;
}
