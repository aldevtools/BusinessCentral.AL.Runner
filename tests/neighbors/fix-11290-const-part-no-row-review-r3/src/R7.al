table 77606 "R7 Head"
{
    fields { field(1; "No."; Code[10]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}
table 77607 "R7 Line"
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
table 77608 "R7 Line3"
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
codeunit 77605 "R7 Log"
{
    SingleInstance = true;
    var T: Text;
    procedure Add(S: Text) begin T += S + ';'; end;
    procedure Take() R: Text begin R := T; T := ''; end;
}
codeunit 77609 "R7 Data"
{
    procedure Init()
    var Line: Record "R7 Line"; Line3: Record "R7 Line3"; Head: Record "R7 Head"; Log: Codeunit "R7 Log";
    begin
        Line.DeleteAll(); Line3.DeleteAll(); Head.DeleteAll();
        Line.Head := 'H1'; Line."No." := 'L1'; Line.Qty := 8; Line.Kind := 'K'; Line.Insert();
        Line3.Head := 'H1'; Line3.Sub := 'S'; Line3."No." := 'L1'; Line3.Qty := 8; Line3.Kind := 'K'; Line3.Insert();
        Commit();
        Log.Take();
    end;
    procedure Dump() R: Text
    var Line: Record "R7 Line"; Line3: Record "R7 Line3";
    begin
        if Line.FindSet() then
            repeat if Line."No." <> 'L1' then R += StrSubstNo('%1/%2/%3/%4,', Line.Head, Line."No.", Line.Qty, Line.Kind) else R += StrSubstNo('L1=%1,', Line.Qty); until Line.Next() = 0;
        if Line3.FindSet() then
            repeat if Line3."No." <> 'L1' then R += StrSubstNo('3:%1/%2/%3/%4,', Line3.Head, Line3."No.", Line3.Qty, Line3.Kind) else R += StrSubstNo('3L1=%1,', Line3.Qty); until Line3.Next() = 0;
    end;
}

page 77610 "R7 RL P"
{
    ApplicationArea = All;
    PageType = ListPart;
    SourceTable = "R7 Line";
    layout { area(Content) { repeater(Rep) { field(Head; Rec.Head) { ApplicationArea = All; } field("No."; Rec."No.") { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } field(Kind; Rec.Kind) { ApplicationArea = All; } } } }
 actions { area(Processing) { action(Act) { ApplicationArea = All; trigger OnAction() begin end; } } }
    var ELog: Codeunit "R7 Log";
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean begin ELog.Add('Ins ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty)); if Rec."No." = 'K1' then Error('ins raised'); exit(true); end;
    trigger OnModifyRecord(): Boolean begin ELog.Add('Mod ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty)); if Rec.Qty = 6 then Error('mod raised'); exit(true); end;
}

page 77611 "R7 RC P"
{
    ApplicationArea = All;
    PageType = CardPart;
    SourceTable = "R7 Line";
    layout { area(Content) { group(Rep) { field(Head; Rec.Head) { ApplicationArea = All; } field("No."; Rec."No.") { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } field(Kind; Rec.Kind) { ApplicationArea = All; } } } }
 actions { area(Processing) { action(Act) { ApplicationArea = All; trigger OnAction() begin end; } } }
    var ELog: Codeunit "R7 Log";
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean begin ELog.Add('Ins ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty)); if Rec."No." = 'K1' then Error('ins raised'); exit(true); end;
    trigger OnModifyRecord(): Boolean begin ELog.Add('Mod ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty)); if Rec.Qty = 6 then Error('mod raised'); exit(true); end;
}

page 77612 "R7 R H"
{
    ApplicationArea = All;
    PageType = Card;
    SourceTable = "R7 Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(L; "R7 RL P") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
 actions { area(Processing) { action(Act) { ApplicationArea = All; trigger OnAction() begin end; } } }}

page 77613 "R7 RC H"
{
    ApplicationArea = All;
    PageType = Card;
    SourceTable = "R7 Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(C; "R7 RC P") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
 actions { area(Processing) { action(Act) { ApplicationArea = All; trigger OnAction() begin end; } } }}

page 77614 "R7 EL P"
{
    ApplicationArea = All;
    PageType = ListPart;
    SourceTable = "R7 Line";
    layout { area(Content) { repeater(Rep) { field(Head; Rec.Head) { ApplicationArea = All; } field("No."; Rec."No.") { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } field(Kind; Rec.Kind) { ApplicationArea = All; } } } }
 actions { area(Processing) { action(Act) { ApplicationArea = All; trigger OnAction() begin end; } } }
    var ELog: Codeunit "R7 Log";
    trigger OnOpenPage() begin ELog.Add('Open ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin ELog.Add('QClose ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty)); exit(true); end;
    trigger OnClosePage() begin ELog.Add('Close ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnNewRecord(BelowxRec: Boolean) begin ELog.Add('New ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnAfterGetRecord() begin ELog.Add('Get ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnAfterGetCurrRecord() begin ELog.Add('Curr ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean begin ELog.Add('Ins ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty)); if Rec."No." = 'K1' then Error('ins raised'); exit(true); end;
    trigger OnModifyRecord(): Boolean begin ELog.Add('Mod ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty)); if Rec.Qty = 6 then Error('mod raised'); exit(true); end;
}

page 77615 "R7 EC P"
{
    ApplicationArea = All;
    PageType = CardPart;
    SourceTable = "R7 Line";
    layout { area(Content) { group(Rep) { field(Head; Rec.Head) { ApplicationArea = All; } field("No."; Rec."No.") { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } field(Kind; Rec.Kind) { ApplicationArea = All; } } } }
 actions { area(Processing) { action(Act) { ApplicationArea = All; trigger OnAction() begin end; } } }
    var ELog: Codeunit "R7 Log";
    trigger OnOpenPage() begin ELog.Add('Open ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin ELog.Add('QClose ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty)); exit(true); end;
    trigger OnClosePage() begin ELog.Add('Close ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnNewRecord(BelowxRec: Boolean) begin ELog.Add('New ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnAfterGetRecord() begin ELog.Add('Get ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnAfterGetCurrRecord() begin ELog.Add('Curr ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean begin ELog.Add('Ins ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty)); if Rec."No." = 'K1' then Error('ins raised'); exit(true); end;
    trigger OnModifyRecord(): Boolean begin ELog.Add('Mod ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty)); if Rec.Qty = 6 then Error('mod raised'); exit(true); end;
}

page 77616 "R7 E H"
{
    ApplicationArea = All;
    PageType = Card;
    SourceTable = "R7 Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(L; "R7 EL P") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
 actions { area(Processing) { action(Act) { ApplicationArea = All; trigger OnAction() begin end; } } }}

page 77617 "R7 EC H"
{
    ApplicationArea = All;
    PageType = Card;
    SourceTable = "R7 Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(C; "R7 EC P") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
 actions { area(Processing) { action(Act) { ApplicationArea = All; trigger OnAction() begin end; } } }}

page 77618 "R7 SL P"
{
    ApplicationArea = All;
    PageType = ListPart;
    SourceTable = "R7 Line";
    layout { area(Content) { repeater(Rep) { field("No."; Rec."No.") { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } field(Kind; Rec.Kind) { ApplicationArea = All; } } } }
 actions { area(Processing) { action(Act) { ApplicationArea = All; trigger OnAction() begin end; } } }
    var ELog: Codeunit "R7 Log";
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean begin ELog.Add('Ins ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty)); if Rec."No." = 'K1' then Error('ins raised'); exit(true); end;
    trigger OnModifyRecord(): Boolean begin ELog.Add('Mod ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty)); if Rec.Qty = 6 then Error('mod raised'); exit(true); end;
}

page 77619 "R7 SC P"
{
    ApplicationArea = All;
    PageType = CardPart;
    SourceTable = "R7 Line";
    layout { area(Content) { group(Rep) { field("No."; Rec."No.") { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } field(Kind; Rec.Kind) { ApplicationArea = All; } } } }
 actions { area(Processing) { action(Act) { ApplicationArea = All; trigger OnAction() begin end; } } }
    var ELog: Codeunit "R7 Log";
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean begin ELog.Add('Ins ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty)); if Rec."No." = 'K1' then Error('ins raised'); exit(true); end;
    trigger OnModifyRecord(): Boolean begin ELog.Add('Mod ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty)); if Rec.Qty = 6 then Error('mod raised'); exit(true); end;
}

page 77620 "R7 S H"
{
    ApplicationArea = All;
    PageType = Card;
    SourceTable = "R7 Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(L; "R7 SL P") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
 actions { area(Processing) { action(Act) { ApplicationArea = All; trigger OnAction() begin end; } } }}

page 77621 "R7 SC H"
{
    ApplicationArea = All;
    PageType = Card;
    SourceTable = "R7 Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(C; "R7 SC P") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
 actions { area(Processing) { action(Act) { ApplicationArea = All; trigger OnAction() begin end; } } }}

page 77622 "R7 XL P"
{
    ApplicationArea = All;
    PageType = ListPart;
    SourceTable = "R7 Line";
    layout { area(Content) { repeater(Rep) { field(Kind; Rec.Kind) { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } field("No."; Rec."No.") { ApplicationArea = All; } } } }
 actions { area(Processing) { action(Act) { ApplicationArea = All; trigger OnAction() begin end; } } }
}

page 77623 "R7 XC P"
{
    ApplicationArea = All;
    PageType = CardPart;
    SourceTable = "R7 Line";
    layout { area(Content) { group(Rep) { field(Kind; Rec.Kind) { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } field("No."; Rec."No.") { ApplicationArea = All; } } } }
 actions { area(Processing) { action(Act) { ApplicationArea = All; trigger OnAction() begin end; } } }
}

page 77624 "R7 X H"
{
    ApplicationArea = All;
    PageType = Card;
    SourceTable = "R7 Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(L; "R7 XL P") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
 actions { area(Processing) { action(Act) { ApplicationArea = All; trigger OnAction() begin end; } } }}

page 77625 "R7 XC H"
{
    ApplicationArea = All;
    PageType = Card;
    SourceTable = "R7 Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(C; "R7 XC P") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
 actions { area(Processing) { action(Act) { ApplicationArea = All; trigger OnAction() begin end; } } }}

page 77626 "R7 TL P"
{
    ApplicationArea = All;
    PageType = ListPart;
    SourceTable = "R7 Line3";
    layout { area(Content) { repeater(Rep) { field("No."; Rec."No.") { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } } } }
 actions { area(Processing) { action(Act) { ApplicationArea = All; trigger OnAction() begin end; } } }
}

page 77627 "R7 TC P"
{
    ApplicationArea = All;
    PageType = CardPart;
    SourceTable = "R7 Line3";
    layout { area(Content) { group(Rep) { field("No."; Rec."No.") { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } } } }
 actions { area(Processing) { action(Act) { ApplicationArea = All; trigger OnAction() begin end; } } }
}

page 77628 "R7 T H"
{
    ApplicationArea = All;
    PageType = Card;
    SourceTable = "R7 Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(L; "R7 TL P") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
 actions { area(Processing) { action(Act) { ApplicationArea = All; trigger OnAction() begin end; } } }}

page 77629 "R7 TC H"
{
    ApplicationArea = All;
    PageType = Card;
    SourceTable = "R7 Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(C; "R7 TC P") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
 actions { area(Processing) { action(Act) { ApplicationArea = All; trigger OnAction() begin end; } } }}

page 77630 "R7 GL P"
{
    ApplicationArea = All;
    PageType = ListPart;
    SourceTable = "R7 Line";
    layout { area(Content) { repeater(Rep) { field("No."; Rec."No.") { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } } } }
 actions { area(Processing) { action(Act) { ApplicationArea = All; trigger OnAction() begin end; } } }
    var ELog: Codeunit "R7 Log";
    trigger OnAfterGetCurrRecord() begin ELog.Add('Curr ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
}

page 77631 "R7 GC P"
{
    ApplicationArea = All;
    PageType = CardPart;
    SourceTable = "R7 Line";
    layout { area(Content) { group(Rep) { field("No."; Rec."No.") { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } } } }
 actions { area(Processing) { action(Act) { ApplicationArea = All; trigger OnAction() begin end; } } }
    var ELog: Codeunit "R7 Log";
    trigger OnAfterGetCurrRecord() begin ELog.Add('Curr ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
}

page 77632 "R7 G H"
{
    ApplicationArea = All;
    PageType = Card;
    SourceTable = "R7 Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(L; "R7 GL P") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
 actions { area(Processing) { action(Act) { ApplicationArea = All; trigger OnAction() begin end; } } }}

page 77633 "R7 GC H"
{
    ApplicationArea = All;
    PageType = Card;
    SourceTable = "R7 Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(C; "R7 GC P") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
 actions { area(Processing) { action(Act) { ApplicationArea = All; trigger OnAction() begin end; } } }}

codeunit 77660 "R7 TRL"
{
    Subtype = Test;
    var Data: Codeunit "R7 Data"; Log: Codeunit "R7 Log";

    [Test] procedure RL_2Q6_F() var TP: TestPage "R7 R H"; S: Text; begin Data.Init(); TP.OpenEdit(); Log.Take(); TP.L."No.".SetValue('K2'); TP.L.Qty.SetValue(5); TP.L.Qty.SetValue(6); S := 'F=' + Format(TP.L.First()); S += ' ' + TP.L.Head.Value + '/' + TP.L."No.".Value + '/' + TP.L.Qty.Value + '/' + TP.L.Kind.Value; Error('OBS %1 t=%2', S, Data.Dump() + ' l=' + Log.Take()); end;
    [Test] procedure RL_2Q6_A() var TP: TestPage "R7 R H"; S: Text; begin Data.Init(); TP.OpenEdit(); Log.Take(); TP.L."No.".SetValue('K2'); TP.L.Qty.SetValue(5); TP.L.Qty.SetValue(6); TP.L.Act.Invoke(); S += ' ' + TP.L.Head.Value + '/' + TP.L."No.".Value + '/' + TP.L.Qty.Value + '/' + TP.L.Kind.Value; Error('OBS A %1 t=%2', S, Data.Dump() + ' l=' + Log.Take()); end;
    [Test] procedure RL_2Q6_H() var TP: TestPage "R7 R H"; S: Text; begin Data.Init(); TP.OpenEdit(); Log.Take(); TP.L."No.".SetValue('K2'); TP.L.Qty.SetValue(5); TP.L.Qty.SetValue(6); TP.Act.Invoke(); S += ' ' + TP.L.Head.Value + '/' + TP.L."No.".Value + '/' + TP.L.Qty.Value + '/' + TP.L.Kind.Value; Error('OBS H %1 t=%2', S, Data.Dump() + ' l=' + Log.Take()); end;
    local procedure Do_RL_2Q6() var TP: TestPage "R7 R H"; begin Data.Init(); TP.OpenEdit(); TP.L."No.".SetValue('K2'); TP.L.Qty.SetValue(5); TP.L.Qty.SetValue(6); Log.Take(); end;
    local procedure Do_RL_2Q6n() var TP: TestPage "R7 R H"; begin Data.Init(); TP.OpenEdit(); TP.L."No.".SetValue('K2'); TP.L.Qty.SetValue(5); TP.L.Qty.SetValue(6); TP.L.Next(); Log.Take(); end;
    local procedure Do_RL_2Q6n7() var TP: TestPage "R7 R H"; begin Data.Init(); TP.OpenEdit(); TP.L."No.".SetValue('K2'); TP.L.Qty.SetValue(5); TP.L.Qty.SetValue(6); TP.L.Next(); TP.L.Qty.SetValue(7); Log.Take(); end;
    [Test] procedure RL_2Qn3Q6_F() var TP: TestPage "R7 R H"; S: Text; begin Data.Init(); TP.OpenEdit(); Log.Take(); TP.L."No.".SetValue('K2'); TP.L.Qty.SetValue(5); TP.L.Next(); TP.L."No.".SetValue('K3'); TP.L.Qty.SetValue(5); TP.L.Qty.SetValue(6); S := 'F=' + Format(TP.L.First()); S += ' ' + TP.L.Head.Value + '/' + TP.L."No.".Value + '/' + TP.L.Qty.Value + '/' + TP.L.Kind.Value; Error('OBS %1 t=%2', S, Data.Dump() + ' l=' + Log.Take()); end;
    local procedure Do_RL_2Qn3Q6() var TP: TestPage "R7 R H"; begin Data.Init(); TP.OpenEdit(); TP.L."No.".SetValue('K2'); TP.L.Qty.SetValue(5); TP.L.Next(); TP.L."No.".SetValue('K3'); TP.L.Qty.SetValue(5); TP.L.Qty.SetValue(6); Log.Take(); end;
    local procedure Do_RL_2Qn3Q6n() var TP: TestPage "R7 R H"; begin Data.Init(); TP.OpenEdit(); TP.L."No.".SetValue('K2'); TP.L.Qty.SetValue(5); TP.L.Next(); TP.L."No.".SetValue('K3'); TP.L.Qty.SetValue(5); TP.L.Qty.SetValue(6); TP.L.Next(); Log.Take(); end;
    local procedure Do_RL_2Qn3Q6nf() var TP: TestPage "R7 R H"; begin Data.Init(); TP.OpenEdit(); TP.L."No.".SetValue('K2'); TP.L.Qty.SetValue(5); TP.L.Next(); TP.L."No.".SetValue('K3'); TP.L.Qty.SetValue(5); TP.L.Qty.SetValue(6); TP.L.Next(); TP.L.First(); Log.Take(); end;
    local procedure Do_RL_03Q6() var TP: TestPage "R7 R H"; begin Data.Init(); TP.OpenEdit(); TP.L.New(); TP.L."No.".SetValue('K3'); TP.L.Qty.SetValue(5); TP.L.Qty.SetValue(6); Log.Take(); end;
    [Test] procedure RL_03Q6_E() begin Do_RL_03Q6(); Error('OBS E t=%1', Data.Dump() + ' l=' + Log.Take()); end;
    local procedure Do_RL_03Q6n() var TP: TestPage "R7 R H"; begin Data.Init(); TP.OpenEdit(); TP.L.New(); TP.L."No.".SetValue('K3'); TP.L.Qty.SetValue(5); TP.L.Qty.SetValue(6); TP.L.Next(); Log.Take(); end;
    [Test] procedure RL_0Kn2_V() var TP: TestPage "R7 R H"; S: Text; begin Data.Init(); TP.OpenEdit(); Log.Take(); TP.L.New(); TP.L."No.".SetValue('K1'); TP.L.Next(); TP.L."No.".SetValue('K2'); S := Format(TP.L.ValidationErrorCount()) + '/' + Format(TP.L."No.".ValidationErrorCount()) + '/' + Format(TP.L.Qty.ValidationErrorCount()); if TP.L.ValidationErrorCount() > 0 then S += TP.L.GetValidationError(1); Error('OBS V %1', S); end;
    local procedure Do_RL_0Kn2() var TP: TestPage "R7 R H"; begin Data.Init(); TP.OpenEdit(); TP.L.New(); TP.L."No.".SetValue('K1'); TP.L.Next(); TP.L."No.".SetValue('K2'); Log.Take(); end;
    local procedure Do_RL_0Kn2Q() var TP: TestPage "R7 R H"; begin Data.Init(); TP.OpenEdit(); TP.L.New(); TP.L."No.".SetValue('K1'); TP.L.Next(); TP.L."No.".SetValue('K2'); TP.L.Qty.SetValue(5); Log.Take(); end;
    local procedure Do_RL_2Qn6() var TP: TestPage "R7 R H"; begin Data.Init(); TP.OpenEdit(); TP.L."No.".SetValue('K2'); TP.L.Qty.SetValue(5); TP.L.Next(); TP.L.Qty.SetValue(6); Log.Take(); end;
    local procedure Do_RL_2Qnp6() var TP: TestPage "R7 R H"; begin Data.Init(); TP.OpenEdit(); TP.L."No.".SetValue('K2'); TP.L.Qty.SetValue(5); TP.L.Next(); TP.L.Previous(); TP.L.Qty.SetValue(6); Log.Take(); end;
    local procedure Do_RL_2Qnp6n() var TP: TestPage "R7 R H"; begin Data.Init(); TP.OpenEdit(); TP.L."No.".SetValue('K2'); TP.L.Qty.SetValue(5); TP.L.Next(); TP.L.Previous(); TP.L.Qty.SetValue(6); TP.L.Next(); Log.Take(); end;
}
codeunit 77661 "R7 TEL"
{
    Subtype = Test;
    var Data: Codeunit "R7 Data"; Log: Codeunit "R7 Log";

    local procedure Do_EL_2Qn3Q6n() var TP: TestPage "R7 E H"; begin Data.Init(); TP.OpenEdit(); TP.L."No.".SetValue('K2'); TP.L.Qty.SetValue(5); TP.L.Next(); TP.L."No.".SetValue('K3'); TP.L.Qty.SetValue(5); TP.L.Qty.SetValue(6); TP.L.Next(); Log.Take(); end;
    [Test] procedure EL_0Kn2_X() var TP: TestPage "R7 E H"; begin Data.Init(); TP.OpenEdit(); Log.Take(); TP.L.New(); TP.L."No.".SetValue('K1'); TP.L.Next(); TP.L."No.".SetValue('K2'); TP.Close(); Error('OBS X t=%1', Data.Dump() + ' l=' + Log.Take()); end;
    local procedure Do_EL_0Kn2() var TP: TestPage "R7 E H"; begin Data.Init(); TP.OpenEdit(); TP.L.New(); TP.L."No.".SetValue('K1'); TP.L.Next(); TP.L."No.".SetValue('K2'); Log.Take(); end;
    local procedure Do_EL_03Q6n() var TP: TestPage "R7 E H"; begin Data.Init(); TP.OpenEdit(); TP.L.New(); TP.L."No.".SetValue('K3'); TP.L.Qty.SetValue(5); TP.L.Qty.SetValue(6); TP.L.Next(); Log.Take(); end;
}
codeunit 77664 "R7 TXL"
{
    Subtype = Test;
    var Data: Codeunit "R7 Data"; Log: Codeunit "R7 Log";

    [Test] procedure XL_Ql2_O() var TP: TestPage "R7 X H"; S: Text; begin Data.Init(); TP.OpenEdit(); TP.L.Qty.SetValue(5); TP.L.Last(); TP.L."No.".SetValue('K2'); S += ' ' + TP.L."No.".Value + '/' + TP.L.Qty.Value + '/' + TP.L.Kind.Value; Error('OBS O %1 t=%2', S, Data.Dump()); end;
    local procedure Do_XL_Ql2() var TP: TestPage "R7 X H"; begin Data.Init(); TP.OpenEdit(); TP.L.Qty.SetValue(5); TP.L.Last(); TP.L."No.".SetValue('K2'); end;
    local procedure Do_XL_Ql2Q() var TP: TestPage "R7 X H"; begin Data.Init(); TP.OpenEdit(); TP.L.Qty.SetValue(5); TP.L.Last(); TP.L."No.".SetValue('K2'); TP.L.Qty.SetValue(5); end;
    local procedure Do_XL_Ql27() var TP: TestPage "R7 X H"; begin Data.Init(); TP.OpenEdit(); TP.L.Qty.SetValue(5); TP.L.Last(); TP.L."No.".SetValue('K2'); TP.L.Qty.SetValue(7); end;
}
codeunit 77667 "R7 TXC"
{
    Subtype = Test;
    var Data: Codeunit "R7 Data"; Log: Codeunit "R7 Log";

    [Test] procedure XC_0Qn2_H() var TP: TestPage "R7 XC H"; S: Text; begin Data.Init(); TP.OpenEdit(); TP.C.New(); TP.C.Qty.SetValue(5); TP.C.Next(); TP.C."No.".SetValue('K2'); TP.Act.Invoke(); S += ' ' + TP.C."No.".Value + '/' + TP.C.Qty.Value + '/' + TP.C.Kind.Value; Error('OBS H %1 t=%2', S, Data.Dump()); end;
    local procedure Do_XC_0Qn2() var TP: TestPage "R7 XC H"; begin Data.Init(); TP.OpenEdit(); TP.C.New(); TP.C.Qty.SetValue(5); TP.C.Next(); TP.C."No.".SetValue('K2'); end;
    local procedure Do_XC_0Qp2() var TP: TestPage "R7 XC H"; begin Data.Init(); TP.OpenEdit(); TP.C.New(); TP.C.Qty.SetValue(5); TP.C.Previous(); TP.C."No.".SetValue('K2'); end;
    local procedure Do_XC_0Qp27() var TP: TestPage "R7 XC H"; begin Data.Init(); TP.OpenEdit(); TP.C.New(); TP.C.Qty.SetValue(5); TP.C.Previous(); TP.C."No.".SetValue('K2'); TP.C.Qty.SetValue(7); end;
}
