table 77506 "R6 Head"
{
    fields { field(1; "No."; Code[10]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}
table 77507 "R6 Line"
{
    fields
    {
        field(1; Head; Code[10]) { }
        field(2; "No."; Code[10]) { }
        field(3; Qty; Decimal) { }
        field(4; Kind; Code[10]) { }
    }
    keys { key(PK; Head, "No.") { Clustered = true; } }
}
table 77508 "R6 Line3"
{
    fields
    {
        field(1; Head; Code[10]) { }
        field(2; "No."; Code[10]) { }
        field(3; Qty; Decimal) { }
        field(4; Kind; Code[10]) { }
        field(5; Sub; Code[10]) { }
    }
    keys { key(PK; Head, Sub, "No.") { Clustered = true; } }
}
codeunit 77505 "R6 Log"
{
    SingleInstance = true;
    var T: Text;
    procedure Add(S: Text) begin T += S + ';'; end;
    procedure Take() R: Text begin R := T; T := ''; end;
}
codeunit 77509 "R6 Data"
{
    procedure Init()
    var Line: Record "R6 Line"; Line3: Record "R6 Line3"; Head: Record "R6 Head"; Log: Codeunit "R6 Log";
    begin
        Line.DeleteAll(); Line3.DeleteAll(); Head.DeleteAll();
        Line.Head := 'H1'; Line."No." := 'L1'; Line.Qty := 8; Line.Kind := 'K'; Line.Insert();
        Line3.Head := 'H1'; Line3.Sub := 'S'; Line3."No." := 'L1'; Line3.Qty := 8; Line3.Kind := 'K'; Line3.Insert();
        Commit();
        Log.Take();
    end;
    procedure Dump() R: Text
    var Line: Record "R6 Line"; Line3: Record "R6 Line3";
    begin
        if Line.FindSet() then
            repeat if Line."No." <> 'L1' then R += StrSubstNo('%1/%2/%3/%4,', Line.Head, Line."No.", Line.Qty, Line.Kind) else R += StrSubstNo('L1=%1,', Line.Qty); until Line.Next() = 0;
        if Line3.FindSet() then
            repeat if Line3."No." <> 'L1' then R += StrSubstNo('3:%1/%2/%3/%4,', Line3.Head, Line3."No.", Line3.Qty, Line3.Kind) else R += StrSubstNo('3L1=%1,', Line3.Qty); until Line3.Next() = 0;
    end;
}

page 77510 "R6 XL P"
{
    ApplicationArea = All;
    PageType = ListPart;
    SourceTable = "R6 Line";
    layout { area(Content) { repeater(Rep) { field(Kind; Rec.Kind) { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } field("No."; Rec."No.") { ApplicationArea = All; } } } }
}

page 77511 "R6 XC P"
{
    ApplicationArea = All;
    PageType = CardPart;
    SourceTable = "R6 Line";
    layout { area(Content) { group(Rep) { field(Kind; Rec.Kind) { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } field("No."; Rec."No.") { ApplicationArea = All; } } } }
}

page 77512 "R6 X H"
{
    ApplicationArea = All;
    PageType = Card;
    SourceTable = "R6 Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(L; "R6 XL P") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
}

page 77513 "R6 XC H"
{
    ApplicationArea = All;
    PageType = Card;
    SourceTable = "R6 Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(C; "R6 XC P") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
}

page 77514 "R6 YL P"
{
    ApplicationArea = All;
    PageType = ListPart;
    SourceTable = "R6 Line";
    layout { area(Content) { repeater(Rep) { field(Qty; Rec.Qty) { ApplicationArea = All; } field(Kind; Rec.Kind) { ApplicationArea = All; } field("No."; Rec."No.") { ApplicationArea = All; } } } }
}

page 77515 "R6 YC P"
{
    ApplicationArea = All;
    PageType = CardPart;
    SourceTable = "R6 Line";
    layout { area(Content) { group(Rep) { field(Qty; Rec.Qty) { ApplicationArea = All; } field(Kind; Rec.Kind) { ApplicationArea = All; } field("No."; Rec."No.") { ApplicationArea = All; } } } }
}

page 77516 "R6 Y H"
{
    ApplicationArea = All;
    PageType = Card;
    SourceTable = "R6 Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(L; "R6 YL P") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
}

page 77517 "R6 YC H"
{
    ApplicationArea = All;
    PageType = Card;
    SourceTable = "R6 Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(C; "R6 YC P") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
}

page 77518 "R6 ZL P"
{
    ApplicationArea = All;
    PageType = ListPart;
    SourceTable = "R6 Line";
    layout { area(Content) { repeater(Rep) { field(Qty; Rec.Qty) { ApplicationArea = All; } field("No."; Rec."No.") { ApplicationArea = All; } field(Kind; Rec.Kind) { ApplicationArea = All; } } } }
}

page 77519 "R6 ZC P"
{
    ApplicationArea = All;
    PageType = CardPart;
    SourceTable = "R6 Line";
    layout { area(Content) { group(Rep) { field(Qty; Rec.Qty) { ApplicationArea = All; } field("No."; Rec."No.") { ApplicationArea = All; } field(Kind; Rec.Kind) { ApplicationArea = All; } } } }
}

page 77520 "R6 Z H"
{
    ApplicationArea = All;
    PageType = Card;
    SourceTable = "R6 Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(L; "R6 ZL P") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
}

page 77521 "R6 ZC H"
{
    ApplicationArea = All;
    PageType = Card;
    SourceTable = "R6 Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(C; "R6 ZC P") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
}

page 77522 "R6 EL P"
{
    ApplicationArea = All;
    PageType = ListPart;
    SourceTable = "R6 Line";
    layout { area(Content) { repeater(Rep) { field(Head; Rec.Head) { ApplicationArea = All; } field("No."; Rec."No.") { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } field(Kind; Rec.Kind) { ApplicationArea = All; } } } }
    var ELog: Codeunit "R6 Log";
    trigger OnOpenPage() begin ELog.Add('Open ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin ELog.Add('QClose ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty)); exit(true); end;
    trigger OnClosePage() begin ELog.Add('Close ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnNewRecord(BelowxRec: Boolean) begin ELog.Add('New ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnAfterGetRecord() begin ELog.Add('Get ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnAfterGetCurrRecord() begin ELog.Add('Curr ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean begin ELog.Add('Ins ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty)); if Rec."No." = 'K1' then Error('ins raised'); exit(true); end;
    trigger OnModifyRecord(): Boolean begin ELog.Add('Mod ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty)); if Rec."No." = '' then Error('mod raised'); exit(true); end;
}

page 77523 "R6 EC P"
{
    ApplicationArea = All;
    PageType = CardPart;
    SourceTable = "R6 Line";
    layout { area(Content) { group(Rep) { field(Head; Rec.Head) { ApplicationArea = All; } field("No."; Rec."No.") { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } field(Kind; Rec.Kind) { ApplicationArea = All; } } } }
    var ELog: Codeunit "R6 Log";
    trigger OnOpenPage() begin ELog.Add('Open ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin ELog.Add('QClose ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty)); exit(true); end;
    trigger OnClosePage() begin ELog.Add('Close ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnNewRecord(BelowxRec: Boolean) begin ELog.Add('New ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnAfterGetRecord() begin ELog.Add('Get ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnAfterGetCurrRecord() begin ELog.Add('Curr ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean begin ELog.Add('Ins ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty)); if Rec."No." = 'K1' then Error('ins raised'); exit(true); end;
    trigger OnModifyRecord(): Boolean begin ELog.Add('Mod ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty)); if Rec."No." = '' then Error('mod raised'); exit(true); end;
}

page 77524 "R6 E H"
{
    ApplicationArea = All;
    PageType = Card;
    SourceTable = "R6 Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(L; "R6 EL P") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
}

page 77525 "R6 EC H"
{
    ApplicationArea = All;
    PageType = Card;
    SourceTable = "R6 Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(C; "R6 EC P") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
}

page 77526 "R6 ML P"
{
    ApplicationArea = All;
    PageType = ListPart;
    SourceTable = "R6 Line";
    layout { area(Content) { repeater(Rep) { field(Head; Rec.Head) { ApplicationArea = All; } field("No."; Rec."No.") { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } field(Kind; Rec.Kind) { ApplicationArea = All; } } } }
    var ELog: Codeunit "R6 Log";
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean begin ELog.Add('Ins ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty)); if Rec."No." = 'K1' then Error('ins raised'); exit(true); end;
    trigger OnModifyRecord(): Boolean begin ELog.Add('Mod ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty)); if Rec."No." = '' then Error('mod raised'); exit(true); end;
}

page 77527 "R6 MC P"
{
    ApplicationArea = All;
    PageType = CardPart;
    SourceTable = "R6 Line";
    layout { area(Content) { group(Rep) { field(Head; Rec.Head) { ApplicationArea = All; } field("No."; Rec."No.") { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } field(Kind; Rec.Kind) { ApplicationArea = All; } } } }
    var ELog: Codeunit "R6 Log";
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean begin ELog.Add('Ins ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty)); if Rec."No." = 'K1' then Error('ins raised'); exit(true); end;
    trigger OnModifyRecord(): Boolean begin ELog.Add('Mod ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty)); if Rec."No." = '' then Error('mod raised'); exit(true); end;
}

page 77528 "R6 M H"
{
    ApplicationArea = All;
    PageType = Card;
    SourceTable = "R6 Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(L; "R6 ML P") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
}

page 77529 "R6 MC H"
{
    ApplicationArea = All;
    PageType = Card;
    SourceTable = "R6 Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(C; "R6 MC P") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
}

page 77530 "R6 SL P"
{
    ApplicationArea = All;
    PageType = ListPart;
    SourceTable = "R6 Line";
    layout { area(Content) { repeater(Rep) { field("No."; Rec."No.") { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } field(Kind; Rec.Kind) { ApplicationArea = All; } } } }
    var ELog: Codeunit "R6 Log";
    trigger OnOpenPage() begin ELog.Add('Open ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin ELog.Add('QClose ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty)); exit(true); end;
    trigger OnClosePage() begin ELog.Add('Close ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnNewRecord(BelowxRec: Boolean) begin ELog.Add('New ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnAfterGetRecord() begin ELog.Add('Get ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnAfterGetCurrRecord() begin ELog.Add('Curr ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean begin ELog.Add('Ins ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty)); if Rec."No." = 'K1' then Error('ins raised'); exit(true); end;
    trigger OnModifyRecord(): Boolean begin ELog.Add('Mod ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty)); if Rec."No." = '' then Error('mod raised'); exit(true); end;
}

page 77531 "R6 SC P"
{
    ApplicationArea = All;
    PageType = CardPart;
    SourceTable = "R6 Line";
    layout { area(Content) { group(Rep) { field("No."; Rec."No.") { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } field(Kind; Rec.Kind) { ApplicationArea = All; } } } }
    var ELog: Codeunit "R6 Log";
    trigger OnOpenPage() begin ELog.Add('Open ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin ELog.Add('QClose ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty)); exit(true); end;
    trigger OnClosePage() begin ELog.Add('Close ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnNewRecord(BelowxRec: Boolean) begin ELog.Add('New ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnAfterGetRecord() begin ELog.Add('Get ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnAfterGetCurrRecord() begin ELog.Add('Curr ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean begin ELog.Add('Ins ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty)); if Rec."No." = 'K1' then Error('ins raised'); exit(true); end;
    trigger OnModifyRecord(): Boolean begin ELog.Add('Mod ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty)); if Rec."No." = '' then Error('mod raised'); exit(true); end;
}

page 77532 "R6 S H"
{
    ApplicationArea = All;
    PageType = Card;
    SourceTable = "R6 Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(L; "R6 SL P") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
}

page 77533 "R6 SC H"
{
    ApplicationArea = All;
    PageType = Card;
    SourceTable = "R6 Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(C; "R6 SC P") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
}

page 77534 "R6 KL P"
{
    ApplicationArea = All;
    PageType = ListPart;
    SourceTable = "R6 Line";
    layout { area(Content) { repeater(Rep) { field(Head; Rec.Head) { ApplicationArea = All; } field("No."; Rec."No.") { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } field(Kind; Rec.Kind) { ApplicationArea = All; } } } }
    var ELog: Codeunit "R6 Log";
    trigger OnOpenPage() begin ELog.Add('Open ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin ELog.Add('QClose ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty)); exit(true); end;
    trigger OnClosePage() begin ELog.Add('Close ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnNewRecord(BelowxRec: Boolean) begin ELog.Add('New ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnAfterGetRecord() begin ELog.Add('Get ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnAfterGetCurrRecord() begin ELog.Add('Curr ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean begin ELog.Add('Ins ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty)); exit(true); end;
    trigger OnModifyRecord(): Boolean begin ELog.Add('Mod ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty)); exit(true); end;
}

page 77535 "R6 KC P"
{
    ApplicationArea = All;
    PageType = CardPart;
    SourceTable = "R6 Line";
    layout { area(Content) { group(Rep) { field(Head; Rec.Head) { ApplicationArea = All; } field("No."; Rec."No.") { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } field(Kind; Rec.Kind) { ApplicationArea = All; } } } }
    var ELog: Codeunit "R6 Log";
    trigger OnOpenPage() begin ELog.Add('Open ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin ELog.Add('QClose ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty)); exit(true); end;
    trigger OnClosePage() begin ELog.Add('Close ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnNewRecord(BelowxRec: Boolean) begin ELog.Add('New ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnAfterGetRecord() begin ELog.Add('Get ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnAfterGetCurrRecord() begin ELog.Add('Curr ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean begin ELog.Add('Ins ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty)); exit(true); end;
    trigger OnModifyRecord(): Boolean begin ELog.Add('Mod ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty)); exit(true); end;
}

page 77536 "R6 K H"
{
    ApplicationArea = All;
    PageType = Card;
    SourceTable = "R6 Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(L; "R6 KL P") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
}

page 77537 "R6 KC H"
{
    ApplicationArea = All;
    PageType = Card;
    SourceTable = "R6 Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(C; "R6 KC P") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
}

page 77538 "R6 GL P"
{
    ApplicationArea = All;
    PageType = ListPart;
    SourceTable = "R6 Line";
    layout { area(Content) { repeater(Rep) { field("No."; Rec."No.") { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } } } }
    var ELog: Codeunit "R6 Log";
    trigger OnAfterGetCurrRecord() begin ELog.Add('Curr ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
}

page 77539 "R6 GC P"
{
    ApplicationArea = All;
    PageType = CardPart;
    SourceTable = "R6 Line";
    layout { area(Content) { group(Rep) { field("No."; Rec."No.") { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } } } }
    var ELog: Codeunit "R6 Log";
    trigger OnAfterGetCurrRecord() begin ELog.Add('Curr ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
}

page 77540 "R6 G H"
{
    ApplicationArea = All;
    PageType = Card;
    SourceTable = "R6 Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(L; "R6 GL P") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
}

page 77541 "R6 GC H"
{
    ApplicationArea = All;
    PageType = Card;
    SourceTable = "R6 Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(C; "R6 GC P") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
}

page 77542 "R6 TL P"
{
    ApplicationArea = All;
    PageType = ListPart;
    SourceTable = "R6 Line3";
    layout { area(Content) { repeater(Rep) { field("No."; Rec."No.") { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } } } }
}

page 77543 "R6 TC P"
{
    ApplicationArea = All;
    PageType = CardPart;
    SourceTable = "R6 Line3";
    layout { area(Content) { group(Rep) { field("No."; Rec."No.") { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } } } }
}

page 77544 "R6 T H"
{
    ApplicationArea = All;
    PageType = Card;
    SourceTable = "R6 Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(L; "R6 TL P") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
}

page 77545 "R6 TC H"
{
    ApplicationArea = All;
    PageType = Card;
    SourceTable = "R6 Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(C; "R6 TC P") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
}

codeunit 77560 "R6 TXC"
{
    Subtype = Test;
    var Data: Codeunit "R6 Data"; Log: Codeunit "R6 Log";

    local procedure Do_XC_0Q() var TP: TestPage "R6 XC H"; begin Data.Init(); TP.OpenEdit(); TP.C.New(); TP.C.Qty.SetValue(5); end;
    local procedure Do_XC_0D() var TP: TestPage "R6 XC H"; begin Data.Init(); TP.OpenEdit(); TP.C.New(); TP.C.Kind.SetValue('Z'); end;
    local procedure Do_XC_0QD() var TP: TestPage "R6 XC H"; begin Data.Init(); TP.OpenEdit(); TP.C.New(); TP.C.Qty.SetValue(5); TP.C.Kind.SetValue('Z'); end;
    local procedure Do_XC_0DQ() var TP: TestPage "R6 XC H"; begin Data.Init(); TP.OpenEdit(); TP.C.New(); TP.C.Kind.SetValue('Z'); TP.C.Qty.SetValue(5); end;
    [Test] procedure XC_0QK_O() var TP: TestPage "R6 XC H"; S: Text; begin Data.Init(); TP.OpenEdit(); TP.C.New(); TP.C.Qty.SetValue(5); TP.C."No.".SetValue('K1'); S += ' ' + TP.C."No.".Value + '/' + TP.C.Qty.Value + '/' + TP.C.Kind.Value; Error('OBS O %1 t=%2', S, Data.Dump()); end;
    local procedure Do_XC_0QK() var TP: TestPage "R6 XC H"; begin Data.Init(); TP.OpenEdit(); TP.C.New(); TP.C.Qty.SetValue(5); TP.C."No.".SetValue('K1'); end;
    local procedure Do_XC_0DK() var TP: TestPage "R6 XC H"; begin Data.Init(); TP.OpenEdit(); TP.C.New(); TP.C.Kind.SetValue('Z'); TP.C."No.".SetValue('K1'); end;
    local procedure Do_XC_0QDK() var TP: TestPage "R6 XC H"; begin Data.Init(); TP.OpenEdit(); TP.C.New(); TP.C.Qty.SetValue(5); TP.C.Kind.SetValue('Z'); TP.C."No.".SetValue('K1'); end;
    local procedure Do_XC_0DQK() var TP: TestPage "R6 XC H"; begin Data.Init(); TP.OpenEdit(); TP.C.New(); TP.C.Kind.SetValue('Z'); TP.C.Qty.SetValue(5); TP.C."No.".SetValue('K1'); end;
}
codeunit 77566 "R6 TEL"
{
    Subtype = Test;
    var Data: Codeunit "R6 Data"; Log: Codeunit "R6 Log";

    local procedure Do_EL_Q() var TP: TestPage "R6 E H"; begin Data.Init(); TP.OpenEdit(); TP.L.Qty.SetValue(5); Log.Take(); end;
    [Test] procedure EL_Q_NX() var TP: TestPage "R6 E H"; begin Data.Init(); TP.OpenEdit(); Log.Take(); TP.L.Qty.SetValue(5); TP.L.Next(); TP.Close(); Error('OBS NX t=%1', Data.Dump() + ' l=' + Log.Take()); end;
    local procedure Do_EL_Qn() var TP: TestPage "R6 E H"; begin Data.Init(); TP.OpenEdit(); TP.L.Qty.SetValue(5); TP.L.Next(); Log.Take(); end;
    local procedure Do_EL_Qp() var TP: TestPage "R6 E H"; begin Data.Init(); TP.OpenEdit(); TP.L.Qty.SetValue(5); TP.L.Previous(); Log.Take(); end;
    local procedure Do_EL_Qf() var TP: TestPage "R6 E H"; begin Data.Init(); TP.OpenEdit(); TP.L.Qty.SetValue(5); TP.L.First(); Log.Take(); end;
    local procedure Do_EL_Ql() var TP: TestPage "R6 E H"; begin Data.Init(); TP.OpenEdit(); TP.L.Qty.SetValue(5); TP.L.Last(); Log.Take(); end;
    local procedure Do_EL_QnQ() var TP: TestPage "R6 E H"; begin Data.Init(); TP.OpenEdit(); TP.L.Qty.SetValue(5); TP.L.Next(); TP.L.Qty.SetValue(5); Log.Take(); end;
    local procedure Do_EL_Qn6() var TP: TestPage "R6 E H"; begin Data.Init(); TP.OpenEdit(); TP.L.Qty.SetValue(5); TP.L.Next(); TP.L.Qty.SetValue(6); Log.Take(); end;
    [Test] procedure EL_QnK_X() var TP: TestPage "R6 E H"; begin Data.Init(); TP.OpenEdit(); Log.Take(); TP.L.Qty.SetValue(5); TP.L.Next(); TP.L."No.".SetValue('K1'); TP.Close(); Error('OBS X t=%1', Data.Dump() + ' l=' + Log.Take()); end;
    local procedure Do_EL_QnK() var TP: TestPage "R6 E H"; begin Data.Init(); TP.OpenEdit(); TP.L.Qty.SetValue(5); TP.L.Next(); TP.L."No.".SetValue('K1'); Log.Take(); end;
    local procedure Do_EL_QnKQ() var TP: TestPage "R6 E H"; begin Data.Init(); TP.OpenEdit(); TP.L.Qty.SetValue(5); TP.L.Next(); TP.L."No.".SetValue('K1'); TP.L.Qty.SetValue(5); Log.Take(); end;
    local procedure Do_EL_QK() var TP: TestPage "R6 E H"; begin Data.Init(); TP.OpenEdit(); TP.L.Qty.SetValue(5); TP.L."No.".SetValue('K1'); Log.Take(); end;
    local procedure Do_EL_0K() var TP: TestPage "R6 E H"; begin Data.Init(); TP.OpenEdit(); TP.L.New(); TP.L."No.".SetValue('K1'); Log.Take(); end;
    local procedure Do_EL_0Kn() var TP: TestPage "R6 E H"; begin Data.Init(); TP.OpenEdit(); TP.L.New(); TP.L."No.".SetValue('K1'); TP.L.Next(); Log.Take(); end;
    [Test] procedure EL_0KnQ_X() var TP: TestPage "R6 E H"; begin Data.Init(); TP.OpenEdit(); Log.Take(); TP.L.New(); TP.L."No.".SetValue('K1'); TP.L.Next(); TP.L.Qty.SetValue(5); TP.Close(); Error('OBS X t=%1', Data.Dump() + ' l=' + Log.Take()); end;
    local procedure Do_EL_0KnQ() var TP: TestPage "R6 E H"; begin Data.Init(); TP.OpenEdit(); TP.L.New(); TP.L."No.".SetValue('K1'); TP.L.Next(); TP.L.Qty.SetValue(5); Log.Take(); end;
}
codeunit 77567 "R6 TEC"
{
    Subtype = Test;
    var Data: Codeunit "R6 Data"; Log: Codeunit "R6 Log";

    local procedure Do_EC_0Q() var TP: TestPage "R6 EC H"; begin Data.Init(); TP.OpenEdit(); TP.C.New(); TP.C.Qty.SetValue(5); Log.Take(); end;
    local procedure Do_EC_0Qn() var TP: TestPage "R6 EC H"; begin Data.Init(); TP.OpenEdit(); TP.C.New(); TP.C.Qty.SetValue(5); TP.C.Next(); Log.Take(); end;
    [Test] procedure EC_0Qp_X() var TP: TestPage "R6 EC H"; begin Data.Init(); TP.OpenEdit(); Log.Take(); TP.C.New(); TP.C.Qty.SetValue(5); TP.C.Previous(); TP.Close(); Error('OBS X t=%1', Data.Dump() + ' l=' + Log.Take()); end;
    local procedure Do_EC_0Qp() var TP: TestPage "R6 EC H"; begin Data.Init(); TP.OpenEdit(); TP.C.New(); TP.C.Qty.SetValue(5); TP.C.Previous(); Log.Take(); end;
    local procedure Do_EC_0Qf() var TP: TestPage "R6 EC H"; begin Data.Init(); TP.OpenEdit(); TP.C.New(); TP.C.Qty.SetValue(5); TP.C.First(); Log.Take(); end;
    local procedure Do_EC_0QnQ() var TP: TestPage "R6 EC H"; begin Data.Init(); TP.OpenEdit(); TP.C.New(); TP.C.Qty.SetValue(5); TP.C.Next(); TP.C.Qty.SetValue(5); Log.Take(); end;
    local procedure Do_EC_0QK() var TP: TestPage "R6 EC H"; begin Data.Init(); TP.OpenEdit(); TP.C.New(); TP.C.Qty.SetValue(5); TP.C."No.".SetValue('K1'); Log.Take(); end;
    local procedure Do_EC_0K() var TP: TestPage "R6 EC H"; begin Data.Init(); TP.OpenEdit(); TP.C.New(); TP.C."No.".SetValue('K1'); Log.Take(); end;
    local procedure Do_EC_0Kn() var TP: TestPage "R6 EC H"; begin Data.Init(); TP.OpenEdit(); TP.C.New(); TP.C."No.".SetValue('K1'); TP.C.Next(); Log.Take(); end;
}
