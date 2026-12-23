// Round 6 neighbors: a List over an EMPTY table with one ListPart, P.LookupMode(false) and RunModal, the handler raises (al-runner issue
// 6924). The same ten cells ran on a local BC (standalone app) and are in corpus PR 2352, ModalCloseOutsideLookupList.al.
table 69640 "NB R6 Row"
{
    fields
    {
        field(1; "No."; Code[10]) { }
    }
    keys
    {
        key(PK; "No.") { }
    }
}

codeunit 69641 "NB R6 Trace"
{
    SingleInstance = true;

    procedure Reset(PageOk: Boolean; PartAOk: Boolean; PartBOk: Boolean)
    begin
        Trace := '';
        AllowPage := PageOk;
        AllowPartA := PartAOk;
        AllowPartB := PartBOk;
    end;

    procedure Add(Source: Text; CloseAction: Action)
    begin
        if Trace <> '' then
            Trace += '|';
        Trace += Source + ':' + Format(CloseAction, 0, 9);
    end;

    procedure GetTrace(): Text
    begin
        exit(Trace);
    end;

    procedure IsCloseAllowed(Source: Text): Boolean
    begin
        case Source of
            'Page':
                exit(AllowPage);
            'Part', 'PartA':
                exit(AllowPartA);
            else
                exit(AllowPartB);
        end;
    end;

    var
        Trace: Text;
        AllowPage: Boolean;
        AllowPartA: Boolean;
        AllowPartB: Boolean;
}

page 69642 "NB R6 Part Trig"
{
    PageType = ListPart;
    SourceTable = "NB R6 Row";
    layout { area(Content) { repeater(R) { field(No; Rec."No.") { ApplicationArea = All; } } } }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        T: Codeunit "NB R6 Trace";
    begin
        T.Add('Part', CloseAction);
        exit(T.IsCloseAllowed('Part'));
    end;
}

page 69643 "NB R6 Part Plain"
{
    PageType = ListPart;
    SourceTable = "NB R6 Row";
    layout { area(Content) { repeater(R) { field(No; Rec."No.") { ApplicationArea = All; } } } }
}

page 69644 "NB R6 Src PartTrig"
{
    PageType = List;
    SourceTable = "NB R6 Row";
    layout { area(Content) { part(Lines0; "NB R6 Part Trig") { ApplicationArea = All; } } }
    actions { area(Processing) { action(RaiseErr) { ApplicationArea = All; trigger OnAction() begin Error('Page failure'); end; } } }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        T: Codeunit "NB R6 Trace";
    begin
        T.Add('Page', CloseAction);
        exit(T.IsCloseAllowed('Page'));
    end;
}

page 69645 "NB R6 Src PartPlain"
{
    PageType = List;
    SourceTable = "NB R6 Row";
    layout { area(Content) { part(Lines0; "NB R6 Part Plain") { ApplicationArea = All; } } }
    actions { area(Processing) { action(RaiseErr) { ApplicationArea = All; trigger OnAction() begin Error('Page failure'); end; } } }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        T: Codeunit "NB R6 Trace";
    begin
        T.Add('Page', CloseAction);
        exit(T.IsCloseAllowed('Page'));
    end;
}
