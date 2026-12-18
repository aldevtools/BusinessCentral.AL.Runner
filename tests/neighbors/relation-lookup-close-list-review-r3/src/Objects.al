// Round 4 of the TableRelation lookup from a List: the pages are the fixtures of corpus PR 2059 (CemFixtures.al,
// CemLookupPageCodeFixtures.al) under NB3 names, and variants that change one fact of a fixture page. Handler modes: 0 returns,
// 1 OK, 2 Cancel, 3 Close(), 4 raises, 5 OK then raises, 6 Cancel then raises, 7 Close() then raises, 8 GoToKey to the second row
// then OK, 9 GoToKey to the second row, 10 GoToKey to the first row then OK. Source: veto, vetoonce, query (OnQueryClosePage raises),
// close (OnClosePage raises), confirm.

codeunit 52000 "NB3 Cfg"
{
    SingleInstance = true;

    var
        Source: Text;
        Scope: Text;
        HandlerMode: Integer;
        Lines: Text;
        VetoUsed: Boolean;

    procedure Set(NewSource: Text; NewScope: Text; NewMode: Integer)
    begin
        Source := NewSource;
        Scope := NewScope;
        HandlerMode := NewMode;
        Lines := '';
        VetoUsed := false;
    end;

    procedure Quiet()
    begin
        Source := 'none';
    end;

    procedure Mode(): Integer
    begin
        exit(HandlerMode);
    end;

    procedure Add(Line: Text)
    begin
        Lines += Line + '; ';
    end;

    procedure Peek(): Text
    begin
        exit(Lines);
    end;

    procedure Take() Result: Text
    begin
        Result := Lines;
        Lines := '';
    end;

    local procedure Active(Where: Text; What: Text): Boolean
    begin
        exit((Source = What) and (Scope = Where));
    end;

    procedure Query(Where: Text; CloseAction: Action): Boolean
    begin
        Add('Q-' + Where + ' ' + Format(CloseAction));
        if Active(Where, 'query') then
            Error('CEM query close error');
        if Active(Where, 'veto') then
            exit(false);
        if Active(Where, 'vetoonce') and not VetoUsed then begin
            VetoUsed := true;
            exit(false);
        end;
        exit(true);
    end;

    procedure Closed(Where: Text)
    var
        Answer: Boolean;
    begin
        Add('C-' + Where);
        if Active(Where, 'close') then
            Error('CEM close page error');
        if Active(Where, 'confirm') then begin
            Answer := Confirm('CEM close confirm?');
            Add('C-' + Where + ' confirm=' + Format(Answer));
        end;
    end;

    procedure ModRec(Where: Text; NameValue: Text)
    begin
        Add('M-' + Where + ' ' + NameValue);
        if Active(Where, 'modrec') then
            Error('CEM page modify error');
    end;

    procedure InsRec(Where: Text; NameValue: Text)
    begin
        Add('I-' + Where + ' ' + NameValue);
        if Active(Where, 'insrec') then
            Error('CEM page insert error');
    end;
}

table 52200 "NB3 Code P"
{
    DataClassification = SystemMetadata;
    LookupPageId = "NB3 Codes P";
    DrillDownPageId = "NB3 Codes P";

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Description; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

table 52201 "NB3 Code A"
{
    DataClassification = SystemMetadata;
    LookupPageId = "NB3 Codes A";
    DrillDownPageId = "NB3 Codes A";

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Description; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

table 52202 "NB3 Code D"
{
    DataClassification = SystemMetadata;
    LookupPageId = "NB3 Codes D";
    DrillDownPageId = "NB3 Codes D";

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Description; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

table 52203 "NB3 Code G"
{
    DataClassification = SystemMetadata;
    LookupPageId = "NB3 Codes G";
    DrillDownPageId = "NB3 Codes G";

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Description; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

table 52204 "NB3 Code E"
{
    DataClassification = SystemMetadata;
    LookupPageId = "NB3 Codes E";
    DrillDownPageId = "NB3 Codes E";

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Description; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

table 52205 "NB3 Code K"
{
    DataClassification = SystemMetadata;
    LookupPageId = "NB3 Codes K";
    DrillDownPageId = "NB3 Codes K";

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Description; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

table 52206 "NB3 Code B"
{
    DataClassification = SystemMetadata;
    LookupPageId = "NB3 Codes B";
    DrillDownPageId = "NB3 Codes B";

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Description; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

table 52207 "NB3 Code Pother"
{
    DataClassification = SystemMetadata;
    LookupPageId = "NB3 Codes Pother";
    DrillDownPageId = "NB3 Codes Pother";

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Description; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

table 52208 "NB3 Code Dmod"
{
    DataClassification = SystemMetadata;
    LookupPageId = "NB3 Codes Dmod";
    DrillDownPageId = "NB3 Codes Dmod";

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Description; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

table 52209 "NB3 Code Eother"
{
    DataClassification = SystemMetadata;
    LookupPageId = "NB3 Codes Eother";
    DrillDownPageId = "NB3 Codes Eother";

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Description; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

table 52210 "NB3 Code Pvar"
{
    DataClassification = SystemMetadata;
    LookupPageId = "NB3 Codes Pvar";
    DrillDownPageId = "NB3 Codes Pvar";

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Description; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

table 52211 "NB3 Code Nolog"
{
    DataClassification = SystemMetadata;
    LookupPageId = "NB3 Codes Nolog";
    DrillDownPageId = "NB3 Codes Nolog";

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Description; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

table 52212 "NB3 Code Bare"
{
    DataClassification = SystemMetadata;
    LookupPageId = "NB3 Codes Bare";
    DrillDownPageId = "NB3 Codes Bare";

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Description; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

table 52213 "NB3 Code Pext"
{
    DataClassification = SystemMetadata;
    LookupPageId = "NB3 Codes Pext";
    DrillDownPageId = "NB3 Codes Pext";

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Description; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

table 52214 "NB3 Code Dhelp"
{
    DataClassification = SystemMetadata;
    LookupPageId = "NB3 Codes Dhelp";
    DrillDownPageId = "NB3 Codes Dhelp";

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Description; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

table 52215 "NB3 Code Dprop"
{
    DataClassification = SystemMetadata;
    LookupPageId = "NB3 Codes Dprop";
    DrillDownPageId = "NB3 Codes Dprop";

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Description; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

table 52216 "NB3 Code Bareprop"
{
    DataClassification = SystemMetadata;
    LookupPageId = "NB3 Codes Bareprop";
    DrillDownPageId = "NB3 Codes Bareprop";

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Description; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

table 52217 "NB3 Code Kval"
{
    DataClassification = SystemMetadata;
    LookupPageId = "NB3 Codes Kval";
    DrillDownPageId = "NB3 Codes Kval";

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Description; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

table 52220 "NB3 Code C"
{
    DataClassification = SystemMetadata;
    LookupPageId = "NB3 Codes C";
    DrillDownPageId = "NB3 Codes C";

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Description; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

table 52221 "NB3 Code F"
{
    DataClassification = SystemMetadata;
    LookupPageId = "NB3 Codes F";
    DrillDownPageId = "NB3 Codes F";

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Description; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

table 52222 "NB3 Code H"
{
    DataClassification = SystemMetadata;
    LookupPageId = "NB3 Codes H";
    DrillDownPageId = "NB3 Codes H";

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Description; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

table 52223 "NB3 Code I"
{
    DataClassification = SystemMetadata;
    LookupPageId = "NB3 Codes I";
    DrillDownPageId = "NB3 Codes I";

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Description; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

page 52120 "NB3 Codes C"
{
    PageType = List;
    SourceTable = "NB3 Code C";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Description; Rec.Description) { ApplicationArea = All; }
            }
        }
    }

    var
        Cfg: Codeunit "NB3 Cfg";

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Cfg.Query('codesC', CloseAction));
    end;

    trigger OnClosePage()
    begin
        Cfg.Closed('codesC');
    end;
}

page 52121 "NB3 Codes F"
{
    PageType = List;
    SourceTable = "NB3 Code F";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Description; Rec.Description) { ApplicationArea = All; }
            }
        }
    }

    var
        Cfg: Codeunit "NB3 Cfg";

    trigger OnOpenPage()
    begin
        Cfg.Add('O-codesF');
        Rec.FindLast();
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Cfg.Query('codesF', CloseAction));
    end;

    trigger OnClosePage()
    begin
        Cfg.Closed('codesF');
    end;
}

page 52122 "NB3 Codes H"
{
    PageType = List;
    SourceTable = "NB3 Code H";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Description; Rec.Description) { ApplicationArea = All; }
            }
        }
    }

    var
        Cfg: Codeunit "NB3 Cfg";

    trigger OnOpenPage()
    begin
        Cfg.Add('O-codesH');
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Cfg.Query('codesH', CloseAction));
    end;

    trigger OnClosePage()
    begin
        Cfg.Closed('codesH');
    end;
}

page 52123 "NB3 Codes I"
{
    PageType = List;
    SourceTable = "NB3 Code I";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Description; Rec.Description) { ApplicationArea = All; }
            }
        }
    }

    var
        Cfg: Codeunit "NB3 Cfg";

    trigger OnOpenPage()
    begin
        Cfg.Add('O-codesI');
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Cfg.Query('codesI', CloseAction));
    end;

    trigger OnClosePage()
    begin
        Cfg.Closed('codesI');
    end;
}

codeunit 52130 "NB3 Codes C Subscribers"
{
    EventSubscriberInstance = StaticAutomatic;

    [EventSubscriber(ObjectType::Page, Page::"NB3 Codes C", 'OnOpenPageEvent', '', false, false)]
    local procedure OnOpenCodesC()
    var
        Cfg: Codeunit "NB3 Cfg";
    begin
        Cfg.Add('O-subC');
    end;

    [EventSubscriber(ObjectType::Page, Page::"NB3 Codes C", 'OnClosePageEvent', '', false, false)]
    local procedure OnCloseCodesC()
    var
        Cfg: Codeunit "NB3 Cfg";
    begin
        Cfg.Closed('subC');
    end;
}

codeunit 52131 "NB3 Codes H Subscribers"
{
    EventSubscriberInstance = StaticAutomatic;

    [EventSubscriber(ObjectType::Page, Page::"NB3 Codes H", 'OnAfterGetRecordEvent', '', false, false)]
    local procedure OnGetRecordCodesH(var Rec: Record "NB3 Code H")
    var
        Cfg: Codeunit "NB3 Cfg";
    begin
        Cfg.Add('R-subH:' + Rec."Code");
    end;

    [EventSubscriber(ObjectType::Page, Page::"NB3 Codes H", 'OnAfterGetCurrRecordEvent', '', false, false)]
    local procedure OnGetCurrRecordCodesH(var Rec: Record "NB3 Code H")
    var
        Cfg: Codeunit "NB3 Cfg";
    begin
        Cfg.Add('C-subH:' + Rec."Code");
    end;
}

pageextension 52132 "NB3 Codes I Ext 1" extends "NB3 Codes I"
{
    var
        Cfg: Codeunit "NB3 Cfg";

    trigger OnOpenPage()
    begin
        Cfg.Add('O-extI1');
    end;

    trigger OnClosePage()
    begin
        Cfg.Closed('extI1');
    end;
}

pageextension 52133 "NB3 Codes I Ext 2" extends "NB3 Codes I"
{
    var
        Cfg: Codeunit "NB3 Cfg";

    trigger OnOpenPage()
    begin
        Cfg.Add('O-extI2');
    end;

    trigger OnClosePage()
    begin
        Cfg.Closed('extI2');
    end;
}

page 52090 "NB3 Code Card"
{
    PageType = Card;
    SourceTable = "NB3 Code P";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field("Code"; Rec."Code") { ApplicationArea = All; }
        }
    }
}

codeunit 52091 "NB3 Other"
{
    procedure Add(Line: Text)
    begin
    end;

    procedure Query(Where: Text; CloseAction: Action): Boolean
    begin
        exit(true);
    end;

    procedure Closed(Where: Text)
    begin
    end;
}

page 52099 "NB3 Card Trig"
{
    PageType = Card;
    SourceTable = "NB3 Code Kval";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field("Code"; Rec."Code") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Message('card');
    end;
}

codeunit 52097 "NB3 Del"
{
    procedure Add(Line: Text)
    var
        Rl: Record "NB3 Code Dhelp";
    begin
        if Rl.Get('C3') then
            Rl.Delete();
    end;

    procedure Query(Where: Text; CloseAction: Action): Boolean
    begin
        exit(true);
    end;

    procedure Closed(Where: Text)
    begin
    end;
}

page 52100 "NB3 Codes P"
{
    PageType = List;
    SourceTable = "NB3 Code P";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Description; Rec.Description) { ApplicationArea = All; }
            }
        }
    }

    var
        Cfg: Codeunit "NB3 Cfg";

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Cfg.Query('codesP', CloseAction));
    end;

    trigger OnClosePage()
    begin
        Cfg.Closed('codesP');
    end;
}

page 52101 "NB3 Codes A"
{
    PageType = List;
    SourceTable = "NB3 Code A";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Description; Rec.Description) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(CemPing)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Cfg.Add('A-ping');
                end;
            }
        }
    }

    var
        Cfg: Codeunit "NB3 Cfg";

    trigger OnOpenPage()
    begin
        Cfg.Add('O-codesA');
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Cfg.Query('codesA', CloseAction));
    end;

    trigger OnClosePage()
    begin
        Cfg.Closed('codesA');
    end;
}

page 52102 "NB3 Codes D"
{
    PageType = List;
    SourceTable = "NB3 Code D";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Description; Rec.Description) { ApplicationArea = All; }
            }
        }
    }

    var
        Cfg: Codeunit "NB3 Cfg";

    trigger OnOpenPage()
    begin
        Cfg.Add('O-codesD');
    end;

    trigger OnAfterGetRecord()
    begin
        Cfg.Add('R:' + Rec."Code");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Cfg.Add('C:' + Rec."Code");
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Cfg.Query('codesD', CloseAction));
    end;

    trigger OnClosePage()
    begin
        Cfg.Closed('codesD');
    end;
}

page 52103 "NB3 Codes G"
{
    PageType = List;
    SourceTable = "NB3 Code G";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Description; Rec.Description) { ApplicationArea = All; }
            }
        }
    }

    var
        Cfg: Codeunit "NB3 Cfg";

    trigger OnOpenPage()
    begin
        Cfg.Add('O-codesG');
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Cfg.Query('codesG', CloseAction));
    end;

    trigger OnClosePage()
    begin
        Cfg.Closed('codesG');
    end;
}

pageextension 52093 "NB3 Codes G Ext" extends "NB3 Codes G"
{
    var
        Cfg: Codeunit "NB3 Cfg";

    trigger OnAfterGetRecord()
    begin
        Cfg.Add('R-extG:' + Rec."Code");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Cfg.Add('C-extG:' + Rec."Code");
    end;
}

page 52104 "NB3 Codes E"
{
    PageType = List;
    SourceTable = "NB3 Code E";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Description; Rec.Description) { ApplicationArea = All; }
            }
        }
    }

    var
        Cfg: Codeunit "NB3 Cfg";

    trigger OnOpenPage()
    begin
        Cfg.Add('O-codesE');
        Rec.FilterGroup(2);
        Rec.SetFilter("Code", 'E2..');
        Rec.FilterGroup(0);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Cfg.Query('codesE', CloseAction));
    end;

    trigger OnClosePage()
    begin
        Cfg.Closed('codesE');
    end;
}

page 52105 "NB3 Codes K"
{
    PageType = List;
    SourceTable = "NB3 Code K";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;
    CardPageID = "NB3 Code Card";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Description; Rec.Description) { ApplicationArea = All; }
            }
        }
    }

    var
        Cfg: Codeunit "NB3 Cfg";

    trigger OnOpenPage()
    begin
        Cfg.Add('O-codesK');
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Cfg.Query('codesK', CloseAction));
    end;

    trigger OnClosePage()
    begin
        Cfg.Closed('codesK');
    end;
}

page 52106 "NB3 Codes B"
{
    PageType = List;
    SourceTable = "NB3 Code B";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Description; Rec.Description) { ApplicationArea = All; }
            }
        }
    }

    var
        Cfg: Codeunit "NB3 Cfg";

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Cfg.Query('codesB', CloseAction));
    end;

    trigger OnClosePage()
    begin
        Cfg.Closed('codesB');
    end;
}

pageextension 52094 "NB3 Codes B Ext" extends "NB3 Codes B"
{
    var
        Cfg: Codeunit "NB3 Cfg";

    trigger OnOpenPage()
    begin
        Cfg.Add('O-extB');
    end;

    trigger OnClosePage()
    begin
        Cfg.Closed('extB');
    end;
}

page 52107 "NB3 Codes Pother"
{
    PageType = List;
    SourceTable = "NB3 Code Pother";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Description; Rec.Description) { ApplicationArea = All; }
            }
        }
    }

    var
        Cfg: Codeunit "NB3 Other";

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Cfg.Query('codesPother', CloseAction));
    end;

    trigger OnClosePage()
    begin
        Cfg.Closed('codesPother');
    end;
}

page 52108 "NB3 Codes Dmod"
{
    PageType = List;
    SourceTable = "NB3 Code Dmod";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Description; Rec.Description) { ApplicationArea = All; }
            }
        }
    }

    var
        Cfg: Codeunit "NB3 Cfg";

    trigger OnOpenPage()
    begin
        Cfg.Add('O-codesDmod');
    end;

    trigger OnAfterGetRecord()
    begin
        Cfg.Add('R:' + Rec."Code");
        Rec.Description := 'changed';
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Cfg.Add('C:' + Rec."Code");
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Cfg.Query('codesDmod', CloseAction));
    end;

    trigger OnClosePage()
    begin
        Cfg.Closed('codesDmod');
    end;
}

page 52109 "NB3 Codes Eother"
{
    PageType = List;
    SourceTable = "NB3 Code Eother";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Description; Rec.Description) { ApplicationArea = All; }
            }
        }
    }

    var
        Cfg: Codeunit "NB3 Cfg";

    trigger OnOpenPage()
    begin
        Cfg.Add('O-codesEother');
        Rec.FilterGroup(2);
        Rec.SetFilter(Description, 'x*');
        Rec.FilterGroup(0);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Cfg.Query('codesEother', CloseAction));
    end;

    trigger OnClosePage()
    begin
        Cfg.Closed('codesEother');
    end;
}

page 52110 "NB3 Codes Pvar"
{
    PageType = List;
    SourceTable = "NB3 Code Pvar";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Shown; Shown) { ApplicationArea = All; }
                field(Description; Rec.Description) { ApplicationArea = All; }
            }
        }
    }

    var
        Shown: Text;
        Cfg: Codeunit "NB3 Cfg";

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Cfg.Query('codesPvar', CloseAction));
    end;

    trigger OnClosePage()
    begin
        Cfg.Closed('codesPvar');
    end;
}

page 52111 "NB3 Codes Nolog"
{
    PageType = List;
    SourceTable = "NB3 Code Nolog";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Description; Rec.Description) { ApplicationArea = All; }
            }
        }
    }

    var
        Cfg: Codeunit "NB3 Cfg";

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Cfg.Query('codesNolog', CloseAction));
    end;
}

page 52112 "NB3 Codes Bare"
{
    PageType = List;
    SourceTable = "NB3 Code Bare";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;
    CardPageID = "NB3 Code Card";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Description; Rec.Description) { ApplicationArea = All; }
            }
        }
    }
}

page 52113 "NB3 Codes Pext"
{
    PageType = List;
    SourceTable = "NB3 Code Pext";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Description; Rec.Description) { ApplicationArea = All; }
            }
        }
    }

    var
        Cfg: Codeunit "NB3 Cfg";

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Cfg.Query('codesPext', CloseAction));
    end;

    trigger OnClosePage()
    begin
        Cfg.Closed('codesPext');
    end;
}

tableextension 52098 "NB3 Code Pext Ext" extends "NB3 Code Pext"
{
    fields
    {
        field(52098; Extra; Text[10]) { }
    }
}

page 52114 "NB3 Codes Dhelp"
{
    PageType = List;
    SourceTable = "NB3 Code Dhelp";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Description; Rec.Description) { ApplicationArea = All; }
            }
        }
    }

    var
        Cfg: Codeunit "NB3 Del";

    trigger OnOpenPage()
    begin
        Cfg.Add('O-codesDhelp');
    end;

    trigger OnAfterGetRecord()
    begin
        Cfg.Add('R:' + Rec."Code");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Cfg.Add('C:' + Rec."Code");
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Cfg.Query('codesDhelp', CloseAction));
    end;

    trigger OnClosePage()
    begin
        Cfg.Closed('codesDhelp');
    end;
}

page 52115 "NB3 Codes Dprop"
{
    PageType = List;
    SourceTable = "NB3 Code Dprop";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; CaptionClass = GetCap(); }
                field(Description; Rec.Description) { ApplicationArea = All; }
            }
        }
    }

    var
        Cfg: Codeunit "NB3 Cfg";

    trigger OnOpenPage()
    begin
        Cfg.Add('O-codesDprop');
    end;

    trigger OnAfterGetRecord()
    begin
        Cfg.Add('R:' + Rec."Code");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Cfg.Add('C:' + Rec."Code");
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Cfg.Query('codesDprop', CloseAction));
    end;

    trigger OnClosePage()
    begin
        Cfg.Closed('codesDprop');
    end;

    local procedure GetCap(): Text
    begin
        Cfg.Add('cap');
        exit('x');
    end;
}

page 52116 "NB3 Codes Bareprop"
{
    PageType = List;
    SourceTable = "NB3 Code Bareprop";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;
    CardPageID = "NB3 Code Card";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; CaptionClass = GetCap(); }
                field(Description; Rec.Description) { ApplicationArea = All; }
            }
        }
    }

    var
        Cfg: Codeunit "NB3 Cfg";

    local procedure GetCap(): Text
    begin
        Cfg.Add('cap');
        exit('x');
    end;
}

page 52117 "NB3 Codes Kval"
{
    PageType = List;
    SourceTable = "NB3 Code Kval";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;
    CardPageID = "NB3 Card Trig";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Description; Rec.Description) { ApplicationArea = All; }
            }
        }
    }

    var
        Cfg: Codeunit "NB3 Cfg";

    trigger OnOpenPage()
    begin
        Cfg.Add('O-codesKval');
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Cfg.Query('codesKval', CloseAction));
    end;

    trigger OnClosePage()
    begin
        Cfg.Closed('codesKval');
    end;
}

table 52095 "NB3 Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; RefP; Code[10]) { TableRelation = "NB3 Code P"; }
        field(3; RefA; Code[10]) { TableRelation = "NB3 Code A"; }
        field(4; RefD; Code[10]) { TableRelation = "NB3 Code D"; }
        field(5; RefG; Code[10]) { TableRelation = "NB3 Code G"; }
        field(6; RefE; Code[10]) { TableRelation = "NB3 Code E"; }
        field(7; RefK; Code[10]) { TableRelation = "NB3 Code K"; }
        field(8; RefB; Code[10]) { TableRelation = "NB3 Code B"; }
        field(9; RefPother; Code[10]) { TableRelation = "NB3 Code Pother"; }
        field(10; RefDmod; Code[10]) { TableRelation = "NB3 Code Dmod"; }
        field(11; RefEother; Code[10]) { TableRelation = "NB3 Code Eother"; }
        field(12; RefPvar; Code[10]) { TableRelation = "NB3 Code Pvar"; }
        field(13; RefNolog; Code[10]) { TableRelation = "NB3 Code Nolog"; }
        field(14; RefBare; Code[10]) { TableRelation = "NB3 Code Bare"; }
        field(15; RefPext; Code[10]) { TableRelation = "NB3 Code Pext"; }
        field(16; RefDhelp; Code[10]) { TableRelation = "NB3 Code Dhelp"; }
        field(17; RefDprop; Code[10]) { TableRelation = "NB3 Code Dprop"; }
        field(18; RefBareprop; Code[10]) { TableRelation = "NB3 Code Bareprop"; }
        field(19; RefKval; Code[10]) { TableRelation = "NB3 Code Kval"; }
        field(20; RefC; Code[10]) { TableRelation = "NB3 Code C"; }
        field(21; RefF; Code[10]) { TableRelation = "NB3 Code F"; }
        field(22; RefH; Code[10]) { TableRelation = "NB3 Code H"; }
        field(23; RefI; Code[10]) { TableRelation = "NB3 Code I"; }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

page 52096 "NB3 List"
{
    PageType = List;
    SourceTable = "NB3 Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(RefP; Rec.RefP) { ApplicationArea = All; }
                field(RefA; Rec.RefA) { ApplicationArea = All; }
                field(RefD; Rec.RefD) { ApplicationArea = All; }
                field(RefG; Rec.RefG) { ApplicationArea = All; }
                field(RefE; Rec.RefE) { ApplicationArea = All; }
                field(RefK; Rec.RefK) { ApplicationArea = All; }
                field(RefB; Rec.RefB) { ApplicationArea = All; }
                field(RefPother; Rec.RefPother) { ApplicationArea = All; }
                field(RefDmod; Rec.RefDmod) { ApplicationArea = All; }
                field(RefEother; Rec.RefEother) { ApplicationArea = All; }
                field(RefPvar; Rec.RefPvar) { ApplicationArea = All; }
                field(RefNolog; Rec.RefNolog) { ApplicationArea = All; }
                field(RefBare; Rec.RefBare) { ApplicationArea = All; }
                field(RefPext; Rec.RefPext) { ApplicationArea = All; }
                field(RefDhelp; Rec.RefDhelp) { ApplicationArea = All; }
                field(RefDprop; Rec.RefDprop) { ApplicationArea = All; }
                field(RefBareprop; Rec.RefBareprop) { ApplicationArea = All; }
                field(RefKval; Rec.RefKval) { ApplicationArea = All; }
                field(RefC; Rec.RefC) { ApplicationArea = All; }
                field(RefF; Rec.RefF) { ApplicationArea = All; }
                field(RefH; Rec.RefH) { ApplicationArea = All; }
                field(RefI; Rec.RefI) { ApplicationArea = All; }
            }
        }
    }

    var
        Cfg: Codeunit "NB3 Cfg";

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Cfg.Query('list', CloseAction));
    end;

    trigger OnClosePage()
    begin
        Cfg.Closed('list');
    end;
}

page 52097 "NB3 List Rec"
{
    PageType = List;
    SourceTable = "NB3 Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(RefP; Rec.RefP) { ApplicationArea = All; }
                field(RefA; Rec.RefA) { ApplicationArea = All; }
                field(RefD; Rec.RefD) { ApplicationArea = All; }
                field(RefG; Rec.RefG) { ApplicationArea = All; }
                field(RefE; Rec.RefE) { ApplicationArea = All; }
                field(RefK; Rec.RefK) { ApplicationArea = All; }
                field(RefB; Rec.RefB) { ApplicationArea = All; }
                field(RefPother; Rec.RefPother) { ApplicationArea = All; }
                field(RefDmod; Rec.RefDmod) { ApplicationArea = All; }
                field(RefEother; Rec.RefEother) { ApplicationArea = All; }
                field(RefPvar; Rec.RefPvar) { ApplicationArea = All; }
                field(RefNolog; Rec.RefNolog) { ApplicationArea = All; }
                field(RefBare; Rec.RefBare) { ApplicationArea = All; }
                field(RefPext; Rec.RefPext) { ApplicationArea = All; }
                field(RefDhelp; Rec.RefDhelp) { ApplicationArea = All; }
                field(RefDprop; Rec.RefDprop) { ApplicationArea = All; }
                field(RefBareprop; Rec.RefBareprop) { ApplicationArea = All; }
                field(RefKval; Rec.RefKval) { ApplicationArea = All; }
                field(RefC; Rec.RefC) { ApplicationArea = All; }
                field(RefF; Rec.RefF) { ApplicationArea = All; }
                field(RefH; Rec.RefH) { ApplicationArea = All; }
                field(RefI; Rec.RefI) { ApplicationArea = All; }
            }
        }
    }

    var
        Cfg: Codeunit "NB3 Cfg";

    trigger OnAfterGetRecord()
    begin
        Cfg.Add('list-agr');
    end;
}

page 52098 "NB3 Card"
{
    PageType = Card;
    SourceTable = "NB3 Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field("Code"; Rec."Code") { ApplicationArea = All; }
            field(RefP; Rec.RefP) { ApplicationArea = All; }
            field(RefA; Rec.RefA) { ApplicationArea = All; }
            field(RefD; Rec.RefD) { ApplicationArea = All; }
            field(RefG; Rec.RefG) { ApplicationArea = All; }
            field(RefE; Rec.RefE) { ApplicationArea = All; }
            field(RefK; Rec.RefK) { ApplicationArea = All; }
            field(RefB; Rec.RefB) { ApplicationArea = All; }
            field(RefPother; Rec.RefPother) { ApplicationArea = All; }
            field(RefDmod; Rec.RefDmod) { ApplicationArea = All; }
            field(RefEother; Rec.RefEother) { ApplicationArea = All; }
            field(RefPvar; Rec.RefPvar) { ApplicationArea = All; }
            field(RefNolog; Rec.RefNolog) { ApplicationArea = All; }
            field(RefBare; Rec.RefBare) { ApplicationArea = All; }
            field(RefPext; Rec.RefPext) { ApplicationArea = All; }
            field(RefDhelp; Rec.RefDhelp) { ApplicationArea = All; }
            field(RefDprop; Rec.RefDprop) { ApplicationArea = All; }
            field(RefBareprop; Rec.RefBareprop) { ApplicationArea = All; }
            field(RefKval; Rec.RefKval) { ApplicationArea = All; }
            field(RefC; Rec.RefC) { ApplicationArea = All; }
            field(RefF; Rec.RefF) { ApplicationArea = All; }
            field(RefH; Rec.RefH) { ApplicationArea = All; }
            field(RefI; Rec.RefI) { ApplicationArea = All; }
        }
    }
}

codeunit 52099 "NB3 Help"
{
    var
        Cfg: Codeunit "NB3 Cfg";

    local procedure Setup(M: Integer; Source: Text; Which: Text; Held: Text; Rows: Integer)
    var
        Row: Record "NB3 Row";
        CodeP: Record "NB3 Code P";
        CodeA: Record "NB3 Code A";
        CodeD: Record "NB3 Code D";
        CodeG: Record "NB3 Code G";
        CodeE: Record "NB3 Code E";
        CodeK: Record "NB3 Code K";
        CodeB: Record "NB3 Code B";
        CodePother: Record "NB3 Code Pother";
        CodeDmod: Record "NB3 Code Dmod";
        CodeEother: Record "NB3 Code Eother";
        CodePvar: Record "NB3 Code Pvar";
        CodeNolog: Record "NB3 Code Nolog";
        CodeBare: Record "NB3 Code Bare";
        CodePext: Record "NB3 Code Pext";
        CodeDhelp: Record "NB3 Code Dhelp";
        CodeDprop: Record "NB3 Code Dprop";
        CodeBareprop: Record "NB3 Code Bareprop";
        CodeKval: Record "NB3 Code Kval";
        CodeC: Record "NB3 Code C";
        CodeF: Record "NB3 Code F";
        CodeH: Record "NB3 Code H";
        CodeI: Record "NB3 Code I";
        i: Integer;
    begin
        CodeP.DeleteAll();
        for i := 1 to Rows do begin
            CodeP."Code" := 'C' + Format(i);
            CodeP.Insert();
        end;
        CodeA.DeleteAll();
        for i := 1 to Rows do begin
            CodeA."Code" := 'C' + Format(i);
            CodeA.Insert();
        end;
        CodeD.DeleteAll();
        for i := 1 to Rows do begin
            CodeD."Code" := 'C' + Format(i);
            CodeD.Insert();
        end;
        CodeG.DeleteAll();
        for i := 1 to Rows do begin
            CodeG."Code" := 'C' + Format(i);
            CodeG.Insert();
        end;
        CodeE.DeleteAll();
        for i := 1 to Rows do begin
            CodeE."Code" := 'E' + Format(i);
            CodeE.Insert();
        end;
        CodeK.DeleteAll();
        for i := 1 to Rows do begin
            CodeK."Code" := 'C' + Format(i);
            CodeK.Insert();
        end;
        CodeB.DeleteAll();
        for i := 1 to Rows do begin
            CodeB."Code" := 'C' + Format(i);
            CodeB.Insert();
        end;
        CodePother.DeleteAll();
        for i := 1 to Rows do begin
            CodePother."Code" := 'C' + Format(i);
            CodePother.Insert();
        end;
        CodeDmod.DeleteAll();
        for i := 1 to Rows do begin
            CodeDmod."Code" := 'C' + Format(i);
            CodeDmod.Insert();
        end;
        CodeEother.DeleteAll();
        for i := 1 to Rows do begin
            CodeEother."Code" := 'C' + Format(i);
            CodeEother.Insert();
        end;
        CodePvar.DeleteAll();
        for i := 1 to Rows do begin
            CodePvar."Code" := 'C' + Format(i);
            CodePvar.Insert();
        end;
        CodeNolog.DeleteAll();
        for i := 1 to Rows do begin
            CodeNolog."Code" := 'C' + Format(i);
            CodeNolog.Insert();
        end;
        CodeBare.DeleteAll();
        for i := 1 to Rows do begin
            CodeBare."Code" := 'C' + Format(i);
            CodeBare.Insert();
        end;
        CodePext.DeleteAll();
        for i := 1 to Rows do begin
            CodePext."Code" := 'C' + Format(i);
            CodePext.Insert();
        end;
        CodeDhelp.DeleteAll();
        for i := 1 to Rows do begin
            CodeDhelp."Code" := 'C' + Format(i);
            CodeDhelp.Insert();
        end;
        CodeDprop.DeleteAll();
        for i := 1 to Rows do begin
            CodeDprop."Code" := 'C' + Format(i);
            CodeDprop.Insert();
        end;
        CodeBareprop.DeleteAll();
        for i := 1 to Rows do begin
            CodeBareprop."Code" := 'C' + Format(i);
            CodeBareprop.Insert();
        end;
        CodeKval.DeleteAll();
        for i := 1 to Rows do begin
            CodeKval."Code" := 'C' + Format(i);
            CodeKval.Insert();
        end;
        CodeC.DeleteAll();
        for i := 1 to Rows do begin
            CodeC."Code" := 'C' + Format(i);
            CodeC.Insert();
        end;
        CodeF.DeleteAll();
        for i := 1 to Rows do begin
            CodeF."Code" := 'C' + Format(i);
            CodeF.Insert();
        end;
        CodeH.DeleteAll();
        for i := 1 to Rows do begin
            CodeH."Code" := 'C' + Format(i);
            CodeH.Insert();
        end;
        CodeI.DeleteAll();
        for i := 1 to Rows do begin
            CodeI."Code" := 'C' + Format(i);
            CodeI.Insert();
        end;
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Insert();
        if Held <> '' then begin
            Row.RefP := CopyStr(Held, 1, 10);
            Row.RefA := CopyStr(Held, 1, 10);
            Row.RefD := CopyStr(Held, 1, 10);
            Row.RefG := CopyStr(Held, 1, 10);
            Row.RefE := CopyStr(Held, 1, 10);
            Row.RefK := CopyStr(Held, 1, 10);
            Row.RefB := CopyStr(Held, 1, 10);
            Row.RefPother := CopyStr(Held, 1, 10);
            Row.RefDmod := CopyStr(Held, 1, 10);
            Row.RefEother := CopyStr(Held, 1, 10);
            Row.RefPvar := CopyStr(Held, 1, 10);
            Row.RefNolog := CopyStr(Held, 1, 10);
            Row.RefBare := CopyStr(Held, 1, 10);
            Row.RefPext := CopyStr(Held, 1, 10);
            Row.RefDhelp := CopyStr(Held, 1, 10);
            Row.RefDprop := CopyStr(Held, 1, 10);
            Row.RefBareprop := CopyStr(Held, 1, 10);
            Row.RefKval := CopyStr(Held, 1, 10);
            Row.RefC := CopyStr(Held, 1, 10);
            Row.RefF := CopyStr(Held, 1, 10);
            Row.RefH := CopyStr(Held, 1, 10);
            Row.RefI := CopyStr(Held, 1, 10);
            Row.Modify();
        end;
        Commit();
        Cfg.Set(Source, 'codes' + Which, M);
    end;

    local procedure RowsText() Result: Text
    var
        Row: Record "NB3 Row";
    begin
        if Row.FindSet() then
            repeat
                Result += Row."Code" + '=' + Row.RefP + Row.RefA + Row.RefD + Row.RefG + Row.RefE + Row.RefK + Row.RefB + Row.RefPother + Row.RefDmod + Row.RefEother + Row.RefPvar + Row.RefNolog + Row.RefBare + Row.RefPext + Row.RefDhelp + Row.RefDprop + Row.RefBareprop + Row.RefKval + Row.RefC + Row.RefF + Row.RefH + Row.RefI + ' ';
            until Row.Next() = 0;
        Result += '(' + Format(Row.Count()) + ')';
    end;

    local procedure LookList(var L: TestPage "NB3 List"; Which: Text): Text
    begin
        case Which of
            'P':
                begin
                    L.RefP.Lookup();
                    exit(L.RefP.Value());
                end;
            'A':
                begin
                    L.RefA.Lookup();
                    exit(L.RefA.Value());
                end;
            'D':
                begin
                    L.RefD.Lookup();
                    exit(L.RefD.Value());
                end;
            'G':
                begin
                    L.RefG.Lookup();
                    exit(L.RefG.Value());
                end;
            'E':
                begin
                    L.RefE.Lookup();
                    exit(L.RefE.Value());
                end;
            'K':
                begin
                    L.RefK.Lookup();
                    exit(L.RefK.Value());
                end;
            'B':
                begin
                    L.RefB.Lookup();
                    exit(L.RefB.Value());
                end;
            'Pother':
                begin
                    L.RefPother.Lookup();
                    exit(L.RefPother.Value());
                end;
            'Dmod':
                begin
                    L.RefDmod.Lookup();
                    exit(L.RefDmod.Value());
                end;
            'Eother':
                begin
                    L.RefEother.Lookup();
                    exit(L.RefEother.Value());
                end;
            'Pvar':
                begin
                    L.RefPvar.Lookup();
                    exit(L.RefPvar.Value());
                end;
            'Nolog':
                begin
                    L.RefNolog.Lookup();
                    exit(L.RefNolog.Value());
                end;
            'Bare':
                begin
                    L.RefBare.Lookup();
                    exit(L.RefBare.Value());
                end;
            'Pext':
                begin
                    L.RefPext.Lookup();
                    exit(L.RefPext.Value());
                end;
            'Dhelp':
                begin
                    L.RefDhelp.Lookup();
                    exit(L.RefDhelp.Value());
                end;
            'Dprop':
                begin
                    L.RefDprop.Lookup();
                    exit(L.RefDprop.Value());
                end;
            'Bareprop':
                begin
                    L.RefBareprop.Lookup();
                    exit(L.RefBareprop.Value());
                end;
            'Kval':
                begin
                    L.RefKval.Lookup();
                    exit(L.RefKval.Value());
                end;
            'C':
                begin
                    L.RefC.Lookup();
                    exit(L.RefC.Value());
                end;
            'F':
                begin
                    L.RefF.Lookup();
                    exit(L.RefF.Value());
                end;
            'H':
                begin
                    L.RefH.Lookup();
                    exit(L.RefH.Value());
                end;
            'I':
                begin
                    L.RefI.Lookup();
                    exit(L.RefI.Value());
                end;
        end;
    end;

    local procedure LookRec(var L: TestPage "NB3 List Rec"; Which: Text): Text
    begin
        case Which of
            'P':
                begin
                    L.RefP.Lookup();
                    exit(L.RefP.Value());
                end;
            'A':
                begin
                    L.RefA.Lookup();
                    exit(L.RefA.Value());
                end;
            'D':
                begin
                    L.RefD.Lookup();
                    exit(L.RefD.Value());
                end;
            'G':
                begin
                    L.RefG.Lookup();
                    exit(L.RefG.Value());
                end;
            'E':
                begin
                    L.RefE.Lookup();
                    exit(L.RefE.Value());
                end;
            'K':
                begin
                    L.RefK.Lookup();
                    exit(L.RefK.Value());
                end;
            'B':
                begin
                    L.RefB.Lookup();
                    exit(L.RefB.Value());
                end;
            'Pother':
                begin
                    L.RefPother.Lookup();
                    exit(L.RefPother.Value());
                end;
            'Dmod':
                begin
                    L.RefDmod.Lookup();
                    exit(L.RefDmod.Value());
                end;
            'Eother':
                begin
                    L.RefEother.Lookup();
                    exit(L.RefEother.Value());
                end;
            'Pvar':
                begin
                    L.RefPvar.Lookup();
                    exit(L.RefPvar.Value());
                end;
            'Nolog':
                begin
                    L.RefNolog.Lookup();
                    exit(L.RefNolog.Value());
                end;
            'Bare':
                begin
                    L.RefBare.Lookup();
                    exit(L.RefBare.Value());
                end;
            'Pext':
                begin
                    L.RefPext.Lookup();
                    exit(L.RefPext.Value());
                end;
            'Dhelp':
                begin
                    L.RefDhelp.Lookup();
                    exit(L.RefDhelp.Value());
                end;
            'Dprop':
                begin
                    L.RefDprop.Lookup();
                    exit(L.RefDprop.Value());
                end;
            'Bareprop':
                begin
                    L.RefBareprop.Lookup();
                    exit(L.RefBareprop.Value());
                end;
            'Kval':
                begin
                    L.RefKval.Lookup();
                    exit(L.RefKval.Value());
                end;
            'C':
                begin
                    L.RefC.Lookup();
                    exit(L.RefC.Value());
                end;
            'F':
                begin
                    L.RefF.Lookup();
                    exit(L.RefF.Value());
                end;
            'H':
                begin
                    L.RefH.Lookup();
                    exit(L.RefH.Value());
                end;
            'I':
                begin
                    L.RefI.Lookup();
                    exit(L.RefI.Value());
                end;
        end;
    end;

    local procedure LookCard(var Card: TestPage "NB3 Card"; Which: Text): Text
    begin
        case Which of
            'P':
                begin
                    Card.RefP.Lookup();
                    exit(Card.RefP.Value());
                end;
            'A':
                begin
                    Card.RefA.Lookup();
                    exit(Card.RefA.Value());
                end;
            'D':
                begin
                    Card.RefD.Lookup();
                    exit(Card.RefD.Value());
                end;
            'G':
                begin
                    Card.RefG.Lookup();
                    exit(Card.RefG.Value());
                end;
            'E':
                begin
                    Card.RefE.Lookup();
                    exit(Card.RefE.Value());
                end;
            'K':
                begin
                    Card.RefK.Lookup();
                    exit(Card.RefK.Value());
                end;
            'B':
                begin
                    Card.RefB.Lookup();
                    exit(Card.RefB.Value());
                end;
            'Pother':
                begin
                    Card.RefPother.Lookup();
                    exit(Card.RefPother.Value());
                end;
            'Dmod':
                begin
                    Card.RefDmod.Lookup();
                    exit(Card.RefDmod.Value());
                end;
            'Eother':
                begin
                    Card.RefEother.Lookup();
                    exit(Card.RefEother.Value());
                end;
            'Pvar':
                begin
                    Card.RefPvar.Lookup();
                    exit(Card.RefPvar.Value());
                end;
            'Nolog':
                begin
                    Card.RefNolog.Lookup();
                    exit(Card.RefNolog.Value());
                end;
            'Bare':
                begin
                    Card.RefBare.Lookup();
                    exit(Card.RefBare.Value());
                end;
            'Pext':
                begin
                    Card.RefPext.Lookup();
                    exit(Card.RefPext.Value());
                end;
            'Dhelp':
                begin
                    Card.RefDhelp.Lookup();
                    exit(Card.RefDhelp.Value());
                end;
            'Dprop':
                begin
                    Card.RefDprop.Lookup();
                    exit(Card.RefDprop.Value());
                end;
            'Bareprop':
                begin
                    Card.RefBareprop.Lookup();
                    exit(Card.RefBareprop.Value());
                end;
            'Kval':
                begin
                    Card.RefKval.Lookup();
                    exit(Card.RefKval.Value());
                end;
            'C':
                begin
                    Card.RefC.Lookup();
                    exit(Card.RefC.Value());
                end;
            'F':
                begin
                    Card.RefF.Lookup();
                    exit(Card.RefF.Value());
                end;
            'H':
                begin
                    Card.RefH.Lookup();
                    exit(Card.RefH.Value());
                end;
            'I':
                begin
                    Card.RefI.Lookup();
                    exit(Card.RefI.Value());
                end;
        end;
    end;

    // How: 'edit' (List, OpenEdit), 'view' (List, OpenView), 'card' (Card), 'rec' (List with OnAfterGetRecord, OpenEdit).
    procedure Look(How: Text; Which: Text; M: Integer; Source: Text; Held: Text; Rows: Integer): Text
    var
        L: TestPage "NB3 List";
        LR: TestPage "NB3 List Rec";
        Card: TestPage "NB3 Card";
        Row: Record "NB3 Row";
        V: Text;
        InRows: Text;
    begin
        Setup(M, Source, Which, Held, Rows);
        Row.Get('R1');
        case How of
            'view':
                begin
                    L.OpenView();
                    L.GoToRecord(Row);
                end;
            'card':
                begin
                    Card.OpenEdit();
                    Card.GoToRecord(Row);
                end;
            'new', 'newclose':
                begin
                    L.OpenEdit();
                    L.New();
                    L."Code".SetValue('R9');
                end;
            'newblank':
                begin
                    L.OpenEdit();
                    L.New();
                end;
            'newother':
                begin
                    L.OpenEdit();
                    L.New();
                    L."Code".SetValue('R9');
                    L.RefK.SetValue('C1');
                end;
            'newdup':
                begin
                    L.OpenEdit();
                    L.New();
                    L."Code".SetValue('R1');
                end;
            'rec':
                begin
                    LR.OpenEdit();
                    LR.GoToRecord(Row);
                end;
            else begin
                L.OpenEdit();
                L.GoToRecord(Row);
            end;
        end;
        asserterror begin
            if How = 'card' then
                V := LookCard(Card, Which)
            else if How = 'rec' then
                V := LookRec(LR, Which)
            else
                V := LookList(L, Which);
            InRows := RowsText();
            if How = 'newclose' then begin
                L.Close();
                InRows += ' closed=' + RowsText();
            end;
            Error('NB_NO_ERROR');
        end;
        exit(StrSubstNo('v=%1 | err=%2 %3 | log=%4 | rowsIn=%5 | rows=%6', V, GetLastErrorText(), GetLastErrorCode(), Cfg.Take(), InRows, RowsText()));
    end;

    procedure ModalP(var P: TestPage "NB3 Codes P")
    var
        Rl: Record "NB3 Code P";
    begin
        case Cfg.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('NB handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('NB handler error');
                end;
            6:
                begin
                    P.Cancel().Invoke();
                    Error('NB handler error');
                end;
            7:
                begin
                    P.Close();
                    Error('NB handler error');
                end;
            8:
                begin
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            9:
                P.GoToKey('C2');
            10:
                begin
                    P.GoToKey('C1');
                    P.OK().Invoke();
                end;
            11:
                begin
                    P.GoToKey('C2');
                    P.Close();
                end;
            14:
                P.GoToKey('ZZ');
            12:
                begin
                    if Rl.Get('C2') then begin
                        Rl.Description := 'changed';
                        Rl.Modify();
                    end;
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            13:
                begin
                    if Rl.Get('C2') then
                        Rl.Delete();
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
        end;
    end;

    procedure ModalA(var P: TestPage "NB3 Codes A")
    var
        Rl: Record "NB3 Code A";
    begin
        case Cfg.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('NB handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('NB handler error');
                end;
            6:
                begin
                    P.Cancel().Invoke();
                    Error('NB handler error');
                end;
            7:
                begin
                    P.Close();
                    Error('NB handler error');
                end;
            8:
                begin
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            9:
                P.GoToKey('C2');
            10:
                begin
                    P.GoToKey('C1');
                    P.OK().Invoke();
                end;
            11:
                begin
                    P.GoToKey('C2');
                    P.Close();
                end;
            14:
                P.GoToKey('ZZ');
            12:
                begin
                    if Rl.Get('C2') then begin
                        Rl.Description := 'changed';
                        Rl.Modify();
                    end;
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            13:
                begin
                    if Rl.Get('C2') then
                        Rl.Delete();
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            30:
                begin
                    P.GoToKey('C1');
                    P.Cancel().Invoke();
                end;
            31:
                begin
                    P.GoToKey('C1');
                    P.Close();
                end;
            32:
                begin
                    P.GoToKey('C2');
                    P.OK().Invoke();
                    Error('NB handler error');
                end;
            34:
                begin
                    P.GoToKey('C2');
                    P.Cancel().Invoke();
                end;
        end;
    end;

    procedure ModalD(var P: TestPage "NB3 Codes D")
    var
        Rl: Record "NB3 Code D";
    begin
        case Cfg.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('NB handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('NB handler error');
                end;
            6:
                begin
                    P.Cancel().Invoke();
                    Error('NB handler error');
                end;
            7:
                begin
                    P.Close();
                    Error('NB handler error');
                end;
            8:
                begin
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            9:
                P.GoToKey('C2');
            10:
                begin
                    P.GoToKey('C1');
                    P.OK().Invoke();
                end;
            11:
                begin
                    P.GoToKey('C2');
                    P.Close();
                end;
            14:
                P.GoToKey('ZZ');
            12:
                begin
                    if Rl.Get('C2') then begin
                        Rl.Description := 'changed';
                        Rl.Modify();
                    end;
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            13:
                begin
                    if Rl.Get('C2') then
                        Rl.Delete();
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            15:
                begin
                    P.GoToKey('C2');
                    if Rl.Get('C2') then
                        Rl.Delete();
                    P.OK().Invoke();
                end;
            38:
                begin
                    P.GoToKey('C2');
                    P.OK().Invoke();
                    if Rl.Get('C2') then begin
                        Rl.Description := 'changed';
                        Rl.Modify();
                    end;
                end;
            39:
                begin
                    P.GoToKey('C2');
                    P.OK().Invoke();
                    if Rl.Get('C2') then
                        Rl.Delete();
                end;
            16:
                begin
                    P.GoToKey('C2');
                    if Rl.Get('C2') then begin
                        Rl.Description := 'changed';
                        Rl.Modify();
                    end;
                    P.OK().Invoke();
                end;
            17:
                begin
                    if Rl.Get('C1') then begin
                        Rl.Description := 'changed';
                        Rl.Modify();
                    end;
                    P.GoToKey('C1');
                    P.OK().Invoke();
                end;
            18:
                begin
                    if Rl.Get('C1') then
                        Rl.Delete();
                    P.GoToKey('C1');
                    P.OK().Invoke();
                end;
            19:
                begin
                    if Rl.Get('C1') then begin
                        Rl.Description := 'changed';
                        Rl.Modify();
                    end;
                    P.OK().Invoke();
                end;
            20:
                begin
                    if Rl.Get('C1') then
                        Rl.Delete();
                    P.OK().Invoke();
                end;
            21:
                begin
                    if Rl.Get('C2') then begin
                        Rl.Description := 'changed';
                        Rl.Modify();
                    end;
                    P.Cancel().Invoke();
                end;
            22:
                begin
                    P.GoToKey('C2');
                    if Rl.Get('C3') then
                        Rl.Delete();
                    P.OK().Invoke();
                end;
            30:
                begin
                    P.GoToKey('C1');
                    P.Cancel().Invoke();
                end;
            31:
                begin
                    P.GoToKey('C1');
                    P.Close();
                end;
            32:
                begin
                    P.GoToKey('C2');
                    P.OK().Invoke();
                    Error('NB handler error');
                end;
            34:
                begin
                    P.GoToKey('C2');
                    P.Cancel().Invoke();
                end;
            35:
                begin
                    if Rl.Get('C1') then
                        Rl.Delete();
                    if Rl.Get('C2') then
                        Rl.Delete();
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            36:
                begin
                    if Rl.Get('C1') then
                        Rl.Delete();
                    if Rl.Get('C2') then begin
                        Rl.Description := 'changed';
                        Rl.Modify();
                    end;
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            37:
                begin
                    if Rl.Get('C1') then begin
                        Rl.Description := 'changed';
                        Rl.Modify();
                    end;
                    if Rl.Get('C2') then begin
                        Rl.Description := 'changed';
                        Rl.Modify();
                    end;
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
        end;
    end;

    procedure ModalG(var P: TestPage "NB3 Codes G")
    var
        Rl: Record "NB3 Code G";
    begin
        case Cfg.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('NB handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('NB handler error');
                end;
            6:
                begin
                    P.Cancel().Invoke();
                    Error('NB handler error');
                end;
            7:
                begin
                    P.Close();
                    Error('NB handler error');
                end;
            8:
                begin
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            9:
                P.GoToKey('C2');
            10:
                begin
                    P.GoToKey('C1');
                    P.OK().Invoke();
                end;
            11:
                begin
                    P.GoToKey('C2');
                    P.Close();
                end;
            14:
                P.GoToKey('ZZ');
            12:
                begin
                    if Rl.Get('C2') then begin
                        Rl.Description := 'changed';
                        Rl.Modify();
                    end;
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            13:
                begin
                    if Rl.Get('C2') then
                        Rl.Delete();
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            30:
                begin
                    P.GoToKey('C1');
                    P.Cancel().Invoke();
                end;
            31:
                begin
                    P.GoToKey('C1');
                    P.Close();
                end;
            32:
                begin
                    P.GoToKey('C2');
                    P.OK().Invoke();
                    Error('NB handler error');
                end;
            34:
                begin
                    P.GoToKey('C2');
                    P.Cancel().Invoke();
                end;
        end;
    end;

    procedure ModalE(var P: TestPage "NB3 Codes E")
    var
        Rl: Record "NB3 Code E";
    begin
        case Cfg.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('NB handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('NB handler error');
                end;
            6:
                begin
                    P.Cancel().Invoke();
                    Error('NB handler error');
                end;
            7:
                begin
                    P.Close();
                    Error('NB handler error');
                end;
            8:
                begin
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            9:
                P.GoToKey('C2');
            10:
                begin
                    P.GoToKey('C1');
                    P.OK().Invoke();
                end;
            11:
                begin
                    P.GoToKey('C2');
                    P.Close();
                end;
            14:
                P.GoToKey('ZZ');
            12:
                begin
                    if Rl.Get('C2') then begin
                        Rl.Description := 'changed';
                        Rl.Modify();
                    end;
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            13:
                begin
                    if Rl.Get('C2') then
                        Rl.Delete();
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            30:
                begin
                    P.GoToKey('E1');
                    P.Cancel().Invoke();
                end;
            31:
                begin
                    P.GoToKey('E1');
                    P.Close();
                end;
            32:
                begin
                    P.GoToKey('E2');
                    P.OK().Invoke();
                    Error('NB handler error');
                end;
            34:
                begin
                    P.GoToKey('E2');
                    P.Cancel().Invoke();
                end;
        end;
    end;

    procedure ModalK(var P: TestPage "NB3 Codes K")
    var
        Rl: Record "NB3 Code K";
    begin
        case Cfg.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('NB handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('NB handler error');
                end;
            6:
                begin
                    P.Cancel().Invoke();
                    Error('NB handler error');
                end;
            7:
                begin
                    P.Close();
                    Error('NB handler error');
                end;
            8:
                begin
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            9:
                P.GoToKey('C2');
            10:
                begin
                    P.GoToKey('C1');
                    P.OK().Invoke();
                end;
            11:
                begin
                    P.GoToKey('C2');
                    P.Close();
                end;
            14:
                P.GoToKey('ZZ');
            12:
                begin
                    if Rl.Get('C2') then begin
                        Rl.Description := 'changed';
                        Rl.Modify();
                    end;
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            13:
                begin
                    if Rl.Get('C2') then
                        Rl.Delete();
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            30:
                begin
                    P.GoToKey('C1');
                    P.Cancel().Invoke();
                end;
            31:
                begin
                    P.GoToKey('C1');
                    P.Close();
                end;
            32:
                begin
                    P.GoToKey('C2');
                    P.OK().Invoke();
                    Error('NB handler error');
                end;
            34:
                begin
                    P.GoToKey('C2');
                    P.Cancel().Invoke();
                end;
        end;
    end;

    procedure ModalC(var P: TestPage "NB3 Codes C")
    var
        Rl: Record "NB3 Code C";
    begin
        case Cfg.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('NB handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('NB handler error');
                end;
            6:
                begin
                    P.Cancel().Invoke();
                    Error('NB handler error');
                end;
            7:
                begin
                    P.Close();
                    Error('NB handler error');
                end;
            8:
                begin
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            9:
                P.GoToKey('C2');
            10:
                begin
                    P.GoToKey('C1');
                    P.OK().Invoke();
                end;
            11:
                begin
                    P.GoToKey('C2');
                    P.Close();
                end;
            14:
                P.GoToKey('ZZ');
            12:
                begin
                    if Rl.Get('C2') then begin
                        Rl.Description := 'changed';
                        Rl.Modify();
                    end;
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            13:
                begin
                    if Rl.Get('C2') then
                        Rl.Delete();
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            30:
                begin
                    P.GoToKey('C1');
                    P.Cancel().Invoke();
                end;
            31:
                begin
                    P.GoToKey('C1');
                    P.Close();
                end;
            32:
                begin
                    P.GoToKey('C2');
                    P.OK().Invoke();
                    Error('NB handler error');
                end;
            34:
                begin
                    P.GoToKey('C2');
                    P.Cancel().Invoke();
                end;
        end;
    end;

    procedure ModalF(var P: TestPage "NB3 Codes F")
    var
        Rl: Record "NB3 Code F";
    begin
        case Cfg.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('NB handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('NB handler error');
                end;
            6:
                begin
                    P.Cancel().Invoke();
                    Error('NB handler error');
                end;
            7:
                begin
                    P.Close();
                    Error('NB handler error');
                end;
            8:
                begin
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            9:
                P.GoToKey('C2');
            10:
                begin
                    P.GoToKey('C1');
                    P.OK().Invoke();
                end;
            11:
                begin
                    P.GoToKey('C2');
                    P.Close();
                end;
            14:
                P.GoToKey('ZZ');
            12:
                begin
                    if Rl.Get('C2') then begin
                        Rl.Description := 'changed';
                        Rl.Modify();
                    end;
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            13:
                begin
                    if Rl.Get('C2') then
                        Rl.Delete();
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            30:
                begin
                    P.GoToKey('C1');
                    P.Cancel().Invoke();
                end;
            31:
                begin
                    P.GoToKey('C1');
                    P.Close();
                end;
            32:
                begin
                    P.GoToKey('C2');
                    P.OK().Invoke();
                    Error('NB handler error');
                end;
            34:
                begin
                    P.GoToKey('C2');
                    P.Cancel().Invoke();
                end;
        end;
    end;

    procedure ModalH(var P: TestPage "NB3 Codes H")
    var
        Rl: Record "NB3 Code H";
    begin
        case Cfg.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('NB handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('NB handler error');
                end;
            6:
                begin
                    P.Cancel().Invoke();
                    Error('NB handler error');
                end;
            7:
                begin
                    P.Close();
                    Error('NB handler error');
                end;
            8:
                begin
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            9:
                P.GoToKey('C2');
            10:
                begin
                    P.GoToKey('C1');
                    P.OK().Invoke();
                end;
            11:
                begin
                    P.GoToKey('C2');
                    P.Close();
                end;
            14:
                P.GoToKey('ZZ');
            12:
                begin
                    if Rl.Get('C2') then begin
                        Rl.Description := 'changed';
                        Rl.Modify();
                    end;
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            13:
                begin
                    if Rl.Get('C2') then
                        Rl.Delete();
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            30:
                begin
                    P.GoToKey('C1');
                    P.Cancel().Invoke();
                end;
            31:
                begin
                    P.GoToKey('C1');
                    P.Close();
                end;
            32:
                begin
                    P.GoToKey('C2');
                    P.OK().Invoke();
                    Error('NB handler error');
                end;
            34:
                begin
                    P.GoToKey('C2');
                    P.Cancel().Invoke();
                end;
        end;
    end;

    procedure ModalI(var P: TestPage "NB3 Codes I")
    var
        Rl: Record "NB3 Code I";
    begin
        case Cfg.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('NB handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('NB handler error');
                end;
            6:
                begin
                    P.Cancel().Invoke();
                    Error('NB handler error');
                end;
            7:
                begin
                    P.Close();
                    Error('NB handler error');
                end;
            8:
                begin
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            9:
                P.GoToKey('C2');
            10:
                begin
                    P.GoToKey('C1');
                    P.OK().Invoke();
                end;
            11:
                begin
                    P.GoToKey('C2');
                    P.Close();
                end;
            14:
                P.GoToKey('ZZ');
            12:
                begin
                    if Rl.Get('C2') then begin
                        Rl.Description := 'changed';
                        Rl.Modify();
                    end;
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            13:
                begin
                    if Rl.Get('C2') then
                        Rl.Delete();
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            30:
                begin
                    P.GoToKey('C1');
                    P.Cancel().Invoke();
                end;
            31:
                begin
                    P.GoToKey('C1');
                    P.Close();
                end;
            32:
                begin
                    P.GoToKey('C2');
                    P.OK().Invoke();
                    Error('NB handler error');
                end;
            34:
                begin
                    P.GoToKey('C2');
                    P.Cancel().Invoke();
                end;
        end;
    end;

    procedure ModalB(var P: TestPage "NB3 Codes B")
    var
        Rl: Record "NB3 Code B";
    begin
        case Cfg.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('NB handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('NB handler error');
                end;
            6:
                begin
                    P.Cancel().Invoke();
                    Error('NB handler error');
                end;
            7:
                begin
                    P.Close();
                    Error('NB handler error');
                end;
            8:
                begin
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            9:
                P.GoToKey('C2');
            10:
                begin
                    P.GoToKey('C1');
                    P.OK().Invoke();
                end;
            11:
                begin
                    P.GoToKey('C2');
                    P.Close();
                end;
            14:
                P.GoToKey('ZZ');
            12:
                begin
                    if Rl.Get('C2') then begin
                        Rl.Description := 'changed';
                        Rl.Modify();
                    end;
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            13:
                begin
                    if Rl.Get('C2') then
                        Rl.Delete();
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            30:
                begin
                    P.GoToKey('C1');
                    P.Cancel().Invoke();
                end;
            31:
                begin
                    P.GoToKey('C1');
                    P.Close();
                end;
            32:
                begin
                    P.GoToKey('C2');
                    P.OK().Invoke();
                    Error('NB handler error');
                end;
            34:
                begin
                    P.GoToKey('C2');
                    P.Cancel().Invoke();
                end;
        end;
    end;

    procedure ModalPother(var P: TestPage "NB3 Codes Pother")
    var
        Rl: Record "NB3 Code Pother";
    begin
        case Cfg.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('NB handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('NB handler error');
                end;
            6:
                begin
                    P.Cancel().Invoke();
                    Error('NB handler error');
                end;
            7:
                begin
                    P.Close();
                    Error('NB handler error');
                end;
            8:
                begin
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            9:
                P.GoToKey('C2');
            10:
                begin
                    P.GoToKey('C1');
                    P.OK().Invoke();
                end;
            11:
                begin
                    P.GoToKey('C2');
                    P.Close();
                end;
            14:
                P.GoToKey('ZZ');
            12:
                begin
                    if Rl.Get('C2') then begin
                        Rl.Description := 'changed';
                        Rl.Modify();
                    end;
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            13:
                begin
                    if Rl.Get('C2') then
                        Rl.Delete();
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
        end;
    end;

    procedure ModalDmod(var P: TestPage "NB3 Codes Dmod")
    var
        Rl: Record "NB3 Code Dmod";
    begin
        case Cfg.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('NB handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('NB handler error');
                end;
            6:
                begin
                    P.Cancel().Invoke();
                    Error('NB handler error');
                end;
            7:
                begin
                    P.Close();
                    Error('NB handler error');
                end;
            8:
                begin
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            9:
                P.GoToKey('C2');
            10:
                begin
                    P.GoToKey('C1');
                    P.OK().Invoke();
                end;
            11:
                begin
                    P.GoToKey('C2');
                    P.Close();
                end;
            14:
                P.GoToKey('ZZ');
            12:
                begin
                    if Rl.Get('C2') then begin
                        Rl.Description := 'changed';
                        Rl.Modify();
                    end;
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            13:
                begin
                    if Rl.Get('C2') then
                        Rl.Delete();
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
        end;
    end;

    procedure ModalEother(var P: TestPage "NB3 Codes Eother")
    var
        Rl: Record "NB3 Code Eother";
    begin
        case Cfg.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('NB handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('NB handler error');
                end;
            6:
                begin
                    P.Cancel().Invoke();
                    Error('NB handler error');
                end;
            7:
                begin
                    P.Close();
                    Error('NB handler error');
                end;
            8:
                begin
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            9:
                P.GoToKey('C2');
            10:
                begin
                    P.GoToKey('C1');
                    P.OK().Invoke();
                end;
            11:
                begin
                    P.GoToKey('C2');
                    P.Close();
                end;
            14:
                P.GoToKey('ZZ');
            12:
                begin
                    if Rl.Get('C2') then begin
                        Rl.Description := 'changed';
                        Rl.Modify();
                    end;
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            13:
                begin
                    if Rl.Get('C2') then
                        Rl.Delete();
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
        end;
    end;

    procedure ModalPvar(var P: TestPage "NB3 Codes Pvar")
    var
        Rl: Record "NB3 Code Pvar";
    begin
        case Cfg.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('NB handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('NB handler error');
                end;
            6:
                begin
                    P.Cancel().Invoke();
                    Error('NB handler error');
                end;
            7:
                begin
                    P.Close();
                    Error('NB handler error');
                end;
            8:
                begin
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            9:
                P.GoToKey('C2');
            10:
                begin
                    P.GoToKey('C1');
                    P.OK().Invoke();
                end;
            11:
                begin
                    P.GoToKey('C2');
                    P.Close();
                end;
            14:
                P.GoToKey('ZZ');
            12:
                begin
                    if Rl.Get('C2') then begin
                        Rl.Description := 'changed';
                        Rl.Modify();
                    end;
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            13:
                begin
                    if Rl.Get('C2') then
                        Rl.Delete();
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
        end;
    end;

    procedure ModalNolog(var P: TestPage "NB3 Codes Nolog")
    var
        Rl: Record "NB3 Code Nolog";
    begin
        case Cfg.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('NB handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('NB handler error');
                end;
            6:
                begin
                    P.Cancel().Invoke();
                    Error('NB handler error');
                end;
            7:
                begin
                    P.Close();
                    Error('NB handler error');
                end;
            8:
                begin
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            9:
                P.GoToKey('C2');
            10:
                begin
                    P.GoToKey('C1');
                    P.OK().Invoke();
                end;
            11:
                begin
                    P.GoToKey('C2');
                    P.Close();
                end;
            14:
                P.GoToKey('ZZ');
            12:
                begin
                    if Rl.Get('C2') then begin
                        Rl.Description := 'changed';
                        Rl.Modify();
                    end;
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            13:
                begin
                    if Rl.Get('C2') then
                        Rl.Delete();
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
        end;
    end;

    procedure ModalBare(var P: TestPage "NB3 Codes Bare")
    var
        Rl: Record "NB3 Code Bare";
    begin
        case Cfg.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('NB handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('NB handler error');
                end;
            6:
                begin
                    P.Cancel().Invoke();
                    Error('NB handler error');
                end;
            7:
                begin
                    P.Close();
                    Error('NB handler error');
                end;
            8:
                begin
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            9:
                P.GoToKey('C2');
            10:
                begin
                    P.GoToKey('C1');
                    P.OK().Invoke();
                end;
            11:
                begin
                    P.GoToKey('C2');
                    P.Close();
                end;
            14:
                P.GoToKey('ZZ');
            12:
                begin
                    if Rl.Get('C2') then begin
                        Rl.Description := 'changed';
                        Rl.Modify();
                    end;
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            13:
                begin
                    if Rl.Get('C2') then
                        Rl.Delete();
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
        end;
    end;

    procedure ModalPext(var P: TestPage "NB3 Codes Pext")
    var
        Rl: Record "NB3 Code Pext";
    begin
        case Cfg.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('NB handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('NB handler error');
                end;
            6:
                begin
                    P.Cancel().Invoke();
                    Error('NB handler error');
                end;
            7:
                begin
                    P.Close();
                    Error('NB handler error');
                end;
            8:
                begin
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            9:
                P.GoToKey('C2');
            10:
                begin
                    P.GoToKey('C1');
                    P.OK().Invoke();
                end;
            11:
                begin
                    P.GoToKey('C2');
                    P.Close();
                end;
            14:
                P.GoToKey('ZZ');
            12:
                begin
                    if Rl.Get('C2') then begin
                        Rl.Description := 'changed';
                        Rl.Modify();
                    end;
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            13:
                begin
                    if Rl.Get('C2') then
                        Rl.Delete();
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
        end;
    end;

    procedure ModalDhelp(var P: TestPage "NB3 Codes Dhelp")
    var
        Rl: Record "NB3 Code Dhelp";
    begin
        case Cfg.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('NB handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('NB handler error');
                end;
            6:
                begin
                    P.Cancel().Invoke();
                    Error('NB handler error');
                end;
            7:
                begin
                    P.Close();
                    Error('NB handler error');
                end;
            8:
                begin
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            9:
                P.GoToKey('C2');
            10:
                begin
                    P.GoToKey('C1');
                    P.OK().Invoke();
                end;
            11:
                begin
                    P.GoToKey('C2');
                    P.Close();
                end;
            14:
                P.GoToKey('ZZ');
            12:
                begin
                    if Rl.Get('C2') then begin
                        Rl.Description := 'changed';
                        Rl.Modify();
                    end;
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            13:
                begin
                    if Rl.Get('C2') then
                        Rl.Delete();
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
        end;
    end;

    procedure ModalDprop(var P: TestPage "NB3 Codes Dprop")
    var
        Rl: Record "NB3 Code Dprop";
    begin
        case Cfg.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('NB handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('NB handler error');
                end;
            6:
                begin
                    P.Cancel().Invoke();
                    Error('NB handler error');
                end;
            7:
                begin
                    P.Close();
                    Error('NB handler error');
                end;
            8:
                begin
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            9:
                P.GoToKey('C2');
            10:
                begin
                    P.GoToKey('C1');
                    P.OK().Invoke();
                end;
            11:
                begin
                    P.GoToKey('C2');
                    P.Close();
                end;
            14:
                P.GoToKey('ZZ');
            12:
                begin
                    if Rl.Get('C2') then begin
                        Rl.Description := 'changed';
                        Rl.Modify();
                    end;
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            13:
                begin
                    if Rl.Get('C2') then
                        Rl.Delete();
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
        end;
    end;

    procedure ModalBareprop(var P: TestPage "NB3 Codes Bareprop")
    var
        Rl: Record "NB3 Code Bareprop";
    begin
        case Cfg.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('NB handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('NB handler error');
                end;
            6:
                begin
                    P.Cancel().Invoke();
                    Error('NB handler error');
                end;
            7:
                begin
                    P.Close();
                    Error('NB handler error');
                end;
            8:
                begin
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            9:
                P.GoToKey('C2');
            10:
                begin
                    P.GoToKey('C1');
                    P.OK().Invoke();
                end;
            11:
                begin
                    P.GoToKey('C2');
                    P.Close();
                end;
            14:
                P.GoToKey('ZZ');
            12:
                begin
                    if Rl.Get('C2') then begin
                        Rl.Description := 'changed';
                        Rl.Modify();
                    end;
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            13:
                begin
                    if Rl.Get('C2') then
                        Rl.Delete();
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
        end;
    end;

    procedure ModalKval(var P: TestPage "NB3 Codes Kval")
    var
        Rl: Record "NB3 Code Kval";
    begin
        case Cfg.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('NB handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('NB handler error');
                end;
            6:
                begin
                    P.Cancel().Invoke();
                    Error('NB handler error');
                end;
            7:
                begin
                    P.Close();
                    Error('NB handler error');
                end;
            8:
                begin
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            9:
                P.GoToKey('C2');
            10:
                begin
                    P.GoToKey('C1');
                    P.OK().Invoke();
                end;
            11:
                begin
                    P.GoToKey('C2');
                    P.Close();
                end;
            14:
                P.GoToKey('ZZ');
            12:
                begin
                    if Rl.Get('C2') then begin
                        Rl.Description := 'changed';
                        Rl.Modify();
                    end;
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            13:
                begin
                    if Rl.Get('C2') then
                        Rl.Delete();
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
        end;
    end;

}
