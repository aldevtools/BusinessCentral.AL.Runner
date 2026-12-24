table 69900 "MX Row"
{
    fields { field(1; Code; Code[20]) { } }
    keys { key(PK; Code) { Clustered = true; } }
}

table 69901 "MX Src"
{
    fields { field(1; Code; Code[20]) { } }
    keys { key(PK; Code) { Clustered = true; } }
}

codeunit 69902 "MX Cfg"
{
    SingleInstance = true;

    var
        Plan: Dictionary of [Text, Text];
        TraceTxt: Text;
        ErrTxt: Text;
        ActionMode: Boolean;

    procedure Start(PlanTxt: Text; Mode: Text)
    var
        Row: Record "MX Row";
        Src: Record "MX Src";
        Item: Text;
        P: Integer;
    begin
        Clear(Plan);
        TraceTxt := '';
        ErrTxt := '';
        ActionMode := Mode.Contains('AA');
        Row.DeleteAll();
        Src.DeleteAll();
        if not Mode.Contains('ZZ') then begin
            Src.Code := 'S1';
            Src.Insert();
        end;
        Commit();
        Row.Code := 'PRE';
        Row.Insert();
        if PlanTxt.Contains('=M') then
            Message('prime');
        if PlanTxt <> '' then
            foreach Item in PlanTxt.Split(';') do begin
                P := StrPos(Item, '=');
                Plan.Add(Item.Substring(1, P - 1), Item.Substring(P + 1));
            end;
    end;

    procedure Hit(Slot: Text; Info: Text): Boolean
    var
        Row: Record "MX Row";
        Steps: Text;
        I: Integer;
    begin
        TraceTxt += Slot + Info + ' ';
        if not Plan.Get(Slot, Steps) then
            exit(true);
        for I := 1 to StrLen(Steps) do
            case Steps[I] of
                'W':
                    begin
                        Row.Init();
                        Row.Code := CopyStr(Slot, 1, 20);
                        if Row.Insert() then;
                    end;
                'K':
                    Commit();
                'M':
                    Message('M:%1', Slot);
                'F':
                    exit(false);
                'E':
                    Error('E:%1', Slot);
            end;
        exit(true);
    end;

    procedure Note(What: Text)
    begin
        TraceTxt += What + ' ';
    end;

    procedure InActionMode(): Boolean
    begin
        exit(ActionMode);
    end;

    procedure Caught()
    begin
        ErrTxt := GetLastErrorCode() + ':' + GetLastErrorText();
    end;

    procedure Finish(Expected: Text; G: Integer)
    var
        Row: Record "MX Row";
        R: Text;
    begin
        R := 'err=' + ErrTxt + '|t=' + TraceTxt.TrimEnd() + '|rows=';
        if Row.FindSet() then
            repeat
                R += Row.Code + ',';
            until Row.Next() = 0;
        R += '|g=' + Format(G);
        if R <> Expected then
            Error(R);
    end;
}

page 69910 "MX PA"
{
    PageType = ListPart;
    SourceTable = "MX Src";
    layout { area(Content) { repeater(R) { field(Code; Rec.Code) { ApplicationArea = All; } } } }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Cfg.Hit('A.q', '(' + Format(CloseAction) + ')'));
    end;

    trigger OnClosePage()
    begin
        Cfg.Hit('A.c', '');
    end;

    var
        Cfg: Codeunit "MX Cfg";
        Txt: Text;
}

pageextension 69911 "MX PA X" extends "MX PA"
{
    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Cfg.Hit('A.qx', '(' + Format(CloseAction) + ')'));
    end;

    trigger OnClosePage()
    begin
        Cfg.Hit('A.cx', '');
    end;

    var
        Cfg: Codeunit "MX Cfg";
}

page 69912 "MX PB"
{
    PageType = CardPart;
    layout { area(Content) { field(F; Txt) { ApplicationArea = All; } } }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Cfg.Hit('B.q', '(' + Format(CloseAction) + ')'));
    end;

    trigger OnClosePage()
    begin
        Cfg.Hit('B.c', '');
    end;

    var
        Cfg: Codeunit "MX Cfg";
        Txt: Text;
}

pageextension 69913 "MX PB X" extends "MX PB"
{
    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Cfg.Hit('B.qx', '(' + Format(CloseAction) + ')'));
    end;

    trigger OnClosePage()
    begin
        Cfg.Hit('B.cx', '');
    end;

    var
        Cfg: Codeunit "MX Cfg";
}

page 69914 "MX PC"
{
    PageType = ListPart;
    SourceTable = "MX Src";
    layout { area(Content) { repeater(R) { field(Code; Rec.Code) { ApplicationArea = All; } } } }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Cfg.Hit('C.q', '(' + Format(CloseAction) + ')'));
    end;

    trigger OnClosePage()
    begin
        Cfg.Hit('C.c', '');
    end;

    var
        Cfg: Codeunit "MX Cfg";
        Txt: Text;
}

pageextension 69915 "MX PC X" extends "MX PC"
{
    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Cfg.Hit('C.qx', '(' + Format(CloseAction) + ')'));
    end;

    trigger OnClosePage()
    begin
        Cfg.Hit('C.cx', '');
    end;

    var
        Cfg: Codeunit "MX Cfg";
}

page 69916 "MX C0"
{
    PageType = Card;
    SourceTable = "MX Src";
    layout { area(Content) { group(Gr) { field(Code; Rec.Code) { ApplicationArea = All; } }  } }
    actions { area(Processing) { action(Fail) { ApplicationArea = All; trigger OnAction() begin Error('AERR'); end; } } }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        G += 1; exit(Cfg.Hit('H.q', '(' + Format(CloseAction) + ')'));
    end;

    trigger OnClosePage()
    begin
        G += 1; Cfg.Hit('H.c', '');
    end;

    procedure GetG(): Integer
    begin
        exit(G);
    end;

    var
        Cfg: Codeunit "MX Cfg";
        Txt: Text;
        G: Integer;
}

pageextension 69917 "MX C0 X" extends "MX C0"
{
    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Cfg.Hit('H.qx', '(' + Format(CloseAction) + ')'));
    end;

    trigger OnClosePage()
    begin
        Cfg.Hit('H.cx', '');
    end;

    var
        Cfg: Codeunit "MX Cfg";
}

page 69918 "MX C2"
{
    PageType = Card;
    SourceTable = "MX Src";
    layout { area(Content) { group(Gr) { field(Code; Rec.Code) { ApplicationArea = All; } } part(A; "MX PA") { ApplicationArea = All; } part(B; "MX PB") { ApplicationArea = All; } } }
    actions { area(Processing) { action(Fail) { ApplicationArea = All; trigger OnAction() begin Error('AERR'); end; } } }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        G += 1; exit(Cfg.Hit('H.q', '(' + Format(CloseAction) + ')'));
    end;

    trigger OnClosePage()
    begin
        G += 1; Cfg.Hit('H.c', '');
    end;

    procedure GetG(): Integer
    begin
        exit(G);
    end;

    var
        Cfg: Codeunit "MX Cfg";
        Txt: Text;
        G: Integer;
}

pageextension 69919 "MX C2 X" extends "MX C2"
{
    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Cfg.Hit('H.qx', '(' + Format(CloseAction) + ')'));
    end;

    trigger OnClosePage()
    begin
        Cfg.Hit('H.cx', '');
    end;

    var
        Cfg: Codeunit "MX Cfg";
}

page 69920 "MX L0"
{
    PageType = List;
    SourceTable = "MX Src";
    layout { area(Content) { repeater(R) { field(Code; Rec.Code) { ApplicationArea = All; } } } }
    actions { area(Processing) { action(Fail) { ApplicationArea = All; trigger OnAction() begin Error('AERR'); end; } } }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        G += 1; exit(Cfg.Hit('H.q', '(' + Format(CloseAction) + ')'));
    end;

    trigger OnClosePage()
    begin
        G += 1; Cfg.Hit('H.c', '');
    end;

    procedure GetG(): Integer
    begin
        exit(G);
    end;

    var
        Cfg: Codeunit "MX Cfg";
        Txt: Text;
        G: Integer;
}

pageextension 69921 "MX L0 X" extends "MX L0"
{
    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Cfg.Hit('H.qx', '(' + Format(CloseAction) + ')'));
    end;

    trigger OnClosePage()
    begin
        Cfg.Hit('H.cx', '');
    end;

    var
        Cfg: Codeunit "MX Cfg";
}

codeunit 69903 "MX Subs 1"
{
    var
        Cfg: Codeunit "MX Cfg";

    local procedure Fmt(B: Boolean): Text
    begin
        if B then
            exit('(1)');
        exit('(0)');
    end;

    [EventSubscriber(ObjectType::Page, Page::"MX PA", 'OnQueryClosePageEvent', '', false, false)]
    local procedure MXPAQ(var Rec: Record "MX Src"; var AllowClose: Boolean)
    begin
        if not Cfg.Hit('A.qe', Fmt(AllowClose)) then
            AllowClose := false;
    end;

    [EventSubscriber(ObjectType::Page, Page::"MX PA", 'OnClosePageEvent', '', false, false)]
    local procedure MXPAC(var Rec: Record "MX Src")
    begin
        Cfg.Hit('A.ce', '');
    end;

    [EventSubscriber(ObjectType::Page, Page::"MX PB", 'OnQueryClosePageEvent', '', false, false)]
    local procedure MXPBQ(var AllowClose: Boolean)
    begin
        if not Cfg.Hit('B.qe', Fmt(AllowClose)) then
            AllowClose := false;
    end;

    [EventSubscriber(ObjectType::Page, Page::"MX PB", 'OnClosePageEvent', '', false, false)]
    local procedure MXPBC()
    begin
        Cfg.Hit('B.ce', '');
    end;

    [EventSubscriber(ObjectType::Page, Page::"MX PC", 'OnQueryClosePageEvent', '', false, false)]
    local procedure MXPCQ(var Rec: Record "MX Src"; var AllowClose: Boolean)
    begin
        if not Cfg.Hit('C.qe', Fmt(AllowClose)) then
            AllowClose := false;
    end;

    [EventSubscriber(ObjectType::Page, Page::"MX PC", 'OnClosePageEvent', '', false, false)]
    local procedure MXPCC(var Rec: Record "MX Src")
    begin
        Cfg.Hit('C.ce', '');
    end;

    [EventSubscriber(ObjectType::Page, Page::"MX C0", 'OnQueryClosePageEvent', '', false, false)]
    local procedure MXC0Q(var Rec: Record "MX Src"; var AllowClose: Boolean)
    begin
        if not Cfg.Hit('H.qe', Fmt(AllowClose)) then
            AllowClose := false;
    end;

    [EventSubscriber(ObjectType::Page, Page::"MX C0", 'OnClosePageEvent', '', false, false)]
    local procedure MXC0C(var Rec: Record "MX Src")
    begin
        Cfg.Hit('H.ce', '');
    end;

    [EventSubscriber(ObjectType::Page, Page::"MX C2", 'OnQueryClosePageEvent', '', false, false)]
    local procedure MXC2Q(var Rec: Record "MX Src"; var AllowClose: Boolean)
    begin
        if not Cfg.Hit('H.qe', Fmt(AllowClose)) then
            AllowClose := false;
    end;

    [EventSubscriber(ObjectType::Page, Page::"MX C2", 'OnClosePageEvent', '', false, false)]
    local procedure MXC2C(var Rec: Record "MX Src")
    begin
        Cfg.Hit('H.ce', '');
    end;

    [EventSubscriber(ObjectType::Page, Page::"MX L0", 'OnQueryClosePageEvent', '', false, false)]
    local procedure MXL0Q(var Rec: Record "MX Src"; var AllowClose: Boolean)
    begin
        if not Cfg.Hit('H.qe', Fmt(AllowClose)) then
            AllowClose := false;
    end;

    [EventSubscriber(ObjectType::Page, Page::"MX L0", 'OnClosePageEvent', '', false, false)]
    local procedure MXL0C(var Rec: Record "MX Src")
    begin
        Cfg.Hit('H.ce', '');
    end;
}

codeunit 69904 "MX Subs 2"
{
    var
        Cfg: Codeunit "MX Cfg";

    local procedure Fmt(B: Boolean): Text
    begin
        if B then
            exit('(1)');
        exit('(0)');
    end;

    [EventSubscriber(ObjectType::Page, Page::"MX PA", 'OnQueryClosePageEvent', '', false, false)]
    local procedure MXPAQ(var Rec: Record "MX Src"; var AllowClose: Boolean)
    begin
        if not Cfg.Hit('A.qf', Fmt(AllowClose)) then
            AllowClose := false;
    end;

    [EventSubscriber(ObjectType::Page, Page::"MX PA", 'OnClosePageEvent', '', false, false)]
    local procedure MXPAC(var Rec: Record "MX Src")
    begin
        Cfg.Hit('A.cf', '');
    end;

    [EventSubscriber(ObjectType::Page, Page::"MX PB", 'OnQueryClosePageEvent', '', false, false)]
    local procedure MXPBQ(var AllowClose: Boolean)
    begin
        if not Cfg.Hit('B.qf', Fmt(AllowClose)) then
            AllowClose := false;
    end;

    [EventSubscriber(ObjectType::Page, Page::"MX PB", 'OnClosePageEvent', '', false, false)]
    local procedure MXPBC()
    begin
        Cfg.Hit('B.cf', '');
    end;

    [EventSubscriber(ObjectType::Page, Page::"MX PC", 'OnQueryClosePageEvent', '', false, false)]
    local procedure MXPCQ(var Rec: Record "MX Src"; var AllowClose: Boolean)
    begin
        if not Cfg.Hit('C.qf', Fmt(AllowClose)) then
            AllowClose := false;
    end;

    [EventSubscriber(ObjectType::Page, Page::"MX PC", 'OnClosePageEvent', '', false, false)]
    local procedure MXPCC(var Rec: Record "MX Src")
    begin
        Cfg.Hit('C.cf', '');
    end;

    [EventSubscriber(ObjectType::Page, Page::"MX C0", 'OnQueryClosePageEvent', '', false, false)]
    local procedure MXC0Q(var Rec: Record "MX Src"; var AllowClose: Boolean)
    begin
        if not Cfg.Hit('H.qf', Fmt(AllowClose)) then
            AllowClose := false;
    end;

    [EventSubscriber(ObjectType::Page, Page::"MX C0", 'OnClosePageEvent', '', false, false)]
    local procedure MXC0C(var Rec: Record "MX Src")
    begin
        Cfg.Hit('H.cf', '');
    end;

    [EventSubscriber(ObjectType::Page, Page::"MX C2", 'OnQueryClosePageEvent', '', false, false)]
    local procedure MXC2Q(var Rec: Record "MX Src"; var AllowClose: Boolean)
    begin
        if not Cfg.Hit('H.qf', Fmt(AllowClose)) then
            AllowClose := false;
    end;

    [EventSubscriber(ObjectType::Page, Page::"MX C2", 'OnClosePageEvent', '', false, false)]
    local procedure MXC2C(var Rec: Record "MX Src")
    begin
        Cfg.Hit('H.cf', '');
    end;

    [EventSubscriber(ObjectType::Page, Page::"MX L0", 'OnQueryClosePageEvent', '', false, false)]
    local procedure MXL0Q(var Rec: Record "MX Src"; var AllowClose: Boolean)
    begin
        if not Cfg.Hit('H.qf', Fmt(AllowClose)) then
            AllowClose := false;
    end;

    [EventSubscriber(ObjectType::Page, Page::"MX L0", 'OnClosePageEvent', '', false, false)]
    local procedure MXL0C(var Rec: Record "MX Src")
    begin
        Cfg.Hit('H.cf', '');
    end;
}

