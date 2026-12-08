// Lookup pages for a TableRelation lookup from a List (and a Card): each code table looks up through its own List page.
// P: the plain page (Editable = false, OnQueryClosePage and OnClosePage only). C: an action, OnOpenPage and
// OnAfterGetRecord. E: a page extension with OnOpenPage and OnClosePage. S: subscribers of OnOpenPageEvent and
// OnClosePageEvent. X: a page extension with OnQueryClosePage. T: a part. Q: a subscriber of OnQueryClosePageEvent.
// F: like C, but editable. Every trigger logs through "RR Log", which raises on request.
table 50860 "RR Code P"
{
    LookupPageId = "RR Codes P";
    fields { field(1; Code; Code[10]) { } }
    keys { key(PK; Code) { } }
}

table 50861 "RR Code C"
{
    LookupPageId = "RR Codes C";
    fields { field(1; Code; Code[10]) { } }
    keys { key(PK; Code) { } }
}

table 50862 "RR Code E"
{
    LookupPageId = "RR Codes E";
    fields { field(1; Code; Code[10]) { } }
    keys { key(PK; Code) { } }
}

table 50863 "RR Code S"
{
    LookupPageId = "RR Codes S";
    fields { field(1; Code; Code[10]) { } }
    keys { key(PK; Code) { } }
}

table 50864 "RR Code X"
{
    LookupPageId = "RR Codes X";
    fields { field(1; Code; Code[10]) { } }
    keys { key(PK; Code) { } }
}

table 50865 "RR Code T"
{
    LookupPageId = "RR Codes T";
    fields { field(1; Code; Code[10]) { } }
    keys { key(PK; Code) { } }
}

table 50866 "RR Code Q"
{
    LookupPageId = "RR Codes Q";
    fields { field(1; Code; Code[10]) { } }
    keys { key(PK; Code) { } }
}

table 50867 "RR Code F"
{
    LookupPageId = "RR Codes F";
    fields { field(1; Code; Code[10]) { } }
    keys { key(PK; Code) { } }
}

table 50868 "RR Row"
{
    fields
    {
        field(1; No; Code[10]) { }
        field(2; RefP; Code[10]) { TableRelation = "RR Code P"; }
        field(3; RefC; Code[10]) { TableRelation = "RR Code C"; }
        field(4; RefE; Code[10]) { TableRelation = "RR Code E"; }
        field(5; RefS; Code[10]) { TableRelation = "RR Code S"; }
        field(6; RefX; Code[10]) { TableRelation = "RR Code X"; }
        field(7; RefT; Code[10]) { TableRelation = "RR Code T"; }
        field(8; RefQ; Code[10]) { TableRelation = "RR Code Q"; }
        field(9; RefF; Code[10]) { TableRelation = "RR Code F"; }
    }
    keys { key(PK; No) { } }
}

codeunit 50886 "RR Log"
{
    SingleInstance = true;

    var
        Lines: Text;
        M: Integer;
        Source: Text;
        Scope: Text;

    procedure Set(NewM: Integer; NewSource: Text; NewScope: Text)
    begin
        M := NewM;
        Source := NewSource;
        Scope := NewScope;
        Lines := '';
    end;

    procedure Mode(): Integer
    begin
        exit(M);
    end;

    procedure Add(Line: Text)
    begin
        Lines += Line + '; ';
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

    procedure Opened(Where: Text)
    begin
        Add('O-' + Where);
        if Active(Where, 'open') then
            Error('RR open error');
    end;

    procedure Got(Where: Text; Code: Text)
    begin
        if Active(Where, 'get') and (Code = 'K2') then
            Error('RR get error');
    end;

    procedure Query(Where: Text; CloseAction: Action): Boolean
    begin
        Add('Q-' + Where + ' ' + Format(CloseAction));
        if Active(Where, 'query') then
            Error('RR query close error');
        exit(true);
    end;

    procedure Closed(Where: Text)
    begin
        Add('C-' + Where);
        if Active(Where, 'close') then
            Error('RR close page error');
        if Active(Where, 'confirm') then
            Add('C-' + Where + ' confirm=' + Format(Confirm('RR close confirm?')));
    end;
}

page 50870 "RR Codes P"
{
    PageType = List;
    SourceTable = "RR Code P";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout { area(Content) { repeater(R) { field(Code; Rec.Code) { } } } }

    var
        Log: Codeunit "RR Log";

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Log.Query('P', CloseAction));
    end;

    trigger OnClosePage()
    begin
        Log.Closed('P');
    end;
}

page 50871 "RR Codes C"
{
    PageType = List;
    SourceTable = "RR Code C";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout { area(Content) { repeater(R) { field(Code; Rec.Code) { } } } }
    actions { area(Processing) { action(Ping) { ApplicationArea = All; trigger OnAction() begin Log.Add('A-C'); end; } } }

    var
        Log: Codeunit "RR Log";

    trigger OnOpenPage()
    begin
        Log.Opened('C');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Got('C', Rec.Code);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Log.Query('C', CloseAction));
    end;

    trigger OnClosePage()
    begin
        Log.Closed('C');
    end;
}

page 50872 "RR Codes E"
{
    PageType = List;
    SourceTable = "RR Code E";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout { area(Content) { repeater(R) { field(Code; Rec.Code) { } } } }

    var
        Log: Codeunit "RR Log";

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Log.Query('E', CloseAction));
    end;

    trigger OnClosePage()
    begin
        Log.Closed('E');
    end;
}

pageextension 50873 "RR Codes E Ext" extends "RR Codes E"
{
    var
        Log: Codeunit "RR Log";

    trigger OnOpenPage()
    begin
        Log.Opened('extE');
    end;

    trigger OnClosePage()
    begin
        Log.Closed('extE');
    end;
}

page 50874 "RR Codes S"
{
    PageType = List;
    SourceTable = "RR Code S";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout { area(Content) { repeater(R) { field(Code; Rec.Code) { } } } }

    var
        Log: Codeunit "RR Log";

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Log.Query('S', CloseAction));
    end;

    trigger OnClosePage()
    begin
        Log.Closed('S');
    end;
}

codeunit 50887 "RR Subscribers"
{
    EventSubscriberInstance = StaticAutomatic;

    [EventSubscriber(ObjectType::Page, Page::"RR Codes S", 'OnOpenPageEvent', '', false, false)]
    local procedure OnOpenS()
    var
        Log: Codeunit "RR Log";
    begin
        Log.Opened('subS');
    end;

    [EventSubscriber(ObjectType::Page, Page::"RR Codes S", 'OnClosePageEvent', '', false, false)]
    local procedure OnCloseS()
    var
        Log: Codeunit "RR Log";
    begin
        Log.Closed('subS');
    end;

    [EventSubscriber(ObjectType::Page, Page::"RR Codes Q", 'OnQueryClosePageEvent', '', false, false)]
    local procedure OnQueryCloseQ()
    var
        Log: Codeunit "RR Log";
    begin
        Log.Add('QE-subQ');
    end;
}

page 50875 "RR Codes X"
{
    PageType = List;
    SourceTable = "RR Code X";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout { area(Content) { repeater(R) { field(Code; Rec.Code) { } } } }

    var
        Log: Codeunit "RR Log";

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Log.Query('X', CloseAction));
    end;

    trigger OnClosePage()
    begin
        Log.Closed('X');
    end;
}

pageextension 50876 "RR Codes X Ext" extends "RR Codes X"
{
    var
        Log: Codeunit "RR Log";

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Log.Query('extX', CloseAction));
    end;
}

page 50877 "RR Codes T"
{
    PageType = List;
    SourceTable = "RR Code T";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content) { repeater(R) { field(Code; Rec.Code) { } } }
        area(FactBoxes) { part(Info; "RR Code T Part") { ApplicationArea = All; } }
    }

    var
        Log: Codeunit "RR Log";

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Log.Query('T', CloseAction));
    end;

    trigger OnClosePage()
    begin
        Log.Closed('T');
    end;
}

page 50878 "RR Code T Part"
{
    PageType = CardPart;
    SourceTable = "RR Code T";
    ApplicationArea = All;
    UsageCategory = None;

    layout { area(Content) { field(Code; Rec.Code) { } } }
}

page 50879 "RR Codes Q"
{
    PageType = List;
    SourceTable = "RR Code Q";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout { area(Content) { repeater(R) { field(Code; Rec.Code) { } } } }

    var
        Log: Codeunit "RR Log";

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Log.Query('Q', CloseAction));
    end;

    trigger OnClosePage()
    begin
        Log.Closed('Q');
    end;
}

page 50880 "RR Codes F"
{
    PageType = List;
    SourceTable = "RR Code F";
    ApplicationArea = All;
    UsageCategory = None;

    layout { area(Content) { repeater(R) { field(Code; Rec.Code) { } } } }

    var
        Log: Codeunit "RR Log";

    trigger OnOpenPage()
    begin
        Log.Opened('F');
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Log.Query('F', CloseAction));
    end;

    trigger OnClosePage()
    begin
        Log.Closed('F');
    end;
}

page 50881 "RR Rows"
{
    PageType = List;
    SourceTable = "RR Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field(No; Rec.No) { }
                field(RefP; Rec.RefP) { }
                field(RefC; Rec.RefC) { }
                field(RefE; Rec.RefE) { }
                field(RefS; Rec.RefS) { }
                field(RefX; Rec.RefX) { }
                field(RefT; Rec.RefT) { }
                field(RefQ; Rec.RefQ) { }
                field(RefF; Rec.RefF) { }
            }
        }
    }
}

page 50882 "RR Row Card"
{
    PageType = Card;
    SourceTable = "RR Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout { area(Content) { group(G) { field(No; Rec.No) { } field(RefP; Rec.RefP) { } field(RefC; Rec.RefC) { } } } }
}
