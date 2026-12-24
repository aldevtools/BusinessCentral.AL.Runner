table 77406 "R5 Head"
{
    DataClassification = SystemMetadata;
    fields { field(1; "No."; Code[10]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}
table 77407 "R5 Line"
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
codeunit 77408 "R5 Log"
{
    SingleInstance = true;
    var T: Text;
    procedure Add(S: Text) begin T += S + ';'; end;
    procedure Take() R: Text begin R := T; T := ''; end;
}
codeunit 77409 "R5 Data"
{
    procedure Init()
    var Line: Record "R5 Line"; Head: Record "R5 Head"; Log: Codeunit "R5 Log";
    begin
        Line.DeleteAll(); Head.DeleteAll();
        Line.Head := 'H1'; Line."No." := 'L1'; Line.Qty := 8; Line.Kind := 'K'; Line.Insert();
        Commit();
        Log.Take();
    end;
    procedure Dump() R: Text
    var Line: Record "R5 Line";
    begin
        if Line.FindSet() then
            repeat R += StrSubstNo('%1/%2/%3/%4,', Line.Head, Line."No.", Line.Qty, Line.Kind); until Line.Next() = 0;
    end;
}

page 77410 "R5 0 L"
{
    ApplicationArea = All;
    PageType = ListPart;
    SourceTable = "R5 Line";
    layout { area(Content) { repeater(Rep) { field("No."; Rec."No.") { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } } } }
}

page 77411 "R5 0 C"
{
    ApplicationArea = All;
    PageType = CardPart;
    SourceTable = "R5 Line";
    layout { area(Content) { group(Rep) { field("No."; Rec."No.") { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } } } }
}

page 77412 "R5 0 H"
{
    ApplicationArea = All;
    PageType = Card;
    SourceTable = "R5 Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(L; "R5 0 L") { ApplicationArea = All; SubPageLink = Head = const('H1'); } part(C; "R5 0 C") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
}

page 77413 "R5 a L"
{
    ApplicationArea = All;
    PageType = ListPart;
    SourceTable = "R5 Line";
    layout { area(Content) { repeater(Rep) { field(Head; Rec.Head) { ApplicationArea = All; } field("No."; Rec."No.") { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } } } }
}

page 77414 "R5 a C"
{
    ApplicationArea = All;
    PageType = CardPart;
    SourceTable = "R5 Line";
    layout { area(Content) { group(Rep) { field(Head; Rec.Head) { ApplicationArea = All; } field("No."; Rec."No.") { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } } } }
}

page 77415 "R5 a H"
{
    ApplicationArea = All;
    PageType = Card;
    SourceTable = "R5 Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(L; "R5 a L") { ApplicationArea = All; SubPageLink = Head = const('H1'); } part(C; "R5 a C") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
}

page 77416 "R5 b L"
{
    ApplicationArea = All;
    PageType = ListPart;
    SourceTable = "R5 Line";
    layout { area(Content) { repeater(Rep) { field("No."; Rec."No.") { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } field(Kind; Rec.Kind) { ApplicationArea = All; } } } }
}

page 77417 "R5 b C"
{
    ApplicationArea = All;
    PageType = CardPart;
    SourceTable = "R5 Line";
    layout { area(Content) { group(Rep) { field("No."; Rec."No.") { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } field(Kind; Rec.Kind) { ApplicationArea = All; } } } }
}

page 77418 "R5 b H"
{
    ApplicationArea = All;
    PageType = Card;
    SourceTable = "R5 Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(L; "R5 b L") { ApplicationArea = All; SubPageLink = Head = const('H1'); } part(C; "R5 b C") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
}

page 77419 "R5 c L"
{
    ApplicationArea = All;
    PageType = ListPart;
    SourceTable = "R5 Line";
    layout { area(Content) { repeater(Rep) { field(Head; Rec.Head) { ApplicationArea = All; } field("No."; Rec."No.") { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } field(Kind; Rec.Kind) { ApplicationArea = All; } } } }
}

page 77420 "R5 c C"
{
    ApplicationArea = All;
    PageType = CardPart;
    SourceTable = "R5 Line";
    layout { area(Content) { group(Rep) { field(Head; Rec.Head) { ApplicationArea = All; } field("No."; Rec."No.") { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } field(Kind; Rec.Kind) { ApplicationArea = All; } } } }
}

page 77421 "R5 c H"
{
    ApplicationArea = All;
    PageType = Card;
    SourceTable = "R5 Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(L; "R5 c L") { ApplicationArea = All; SubPageLink = Head = const('H1'); } part(C; "R5 c C") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
}

page 77422 "R5 d L"
{
    ApplicationArea = All;
    PageType = ListPart;
    SourceTable = "R5 Line";
    layout { area(Content) { repeater(Rep) { field(Qty; Rec.Qty) { ApplicationArea = All; } field("No."; Rec."No.") { ApplicationArea = All; } } } }
}

page 77423 "R5 d C"
{
    ApplicationArea = All;
    PageType = CardPart;
    SourceTable = "R5 Line";
    layout { area(Content) { group(Rep) { field(Qty; Rec.Qty) { ApplicationArea = All; } field("No."; Rec."No.") { ApplicationArea = All; } } } }
}

page 77424 "R5 d H"
{
    ApplicationArea = All;
    PageType = Card;
    SourceTable = "R5 Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(L; "R5 d L") { ApplicationArea = All; SubPageLink = Head = const('H1'); } part(C; "R5 d C") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
}

page 77425 "R5 KL P"
{
    ApplicationArea = All;
    PageType = ListPart;
    SourceTable = "R5 Line";
    layout { area(Content) { repeater(Rep) { field(Head; Rec.Head) { ApplicationArea = All; } field("No."; Rec."No.") { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } field(Kind; Rec.Kind) { ApplicationArea = All; } } } }
    var ELog: Codeunit "R5 Log";
    trigger OnOpenPage() begin ELog.Add('pOpen ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin ELog.Add('pQClose ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty)); exit(true); end;
    trigger OnClosePage() begin ELog.Add('pClose ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnNewRecord(BelowxRec: Boolean) begin ELog.Add('pNew ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnAfterGetRecord() begin ELog.Add('pGet ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnAfterGetCurrRecord() begin ELog.Add('pCurr ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean begin ELog.Add('pIns ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty)); exit(true); end;
    trigger OnModifyRecord(): Boolean begin ELog.Add('pMod ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty)); exit(true); end;
}

page 77426 "R5 KL H"
{
    ApplicationArea = All;
    PageType = Card;
    SourceTable = "R5 Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Cst; "R5 KL P") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
    var ELog: Codeunit "R5 Log";
    trigger OnOpenPage() begin ELog.Add('hOpen ' + Rec."No.");  end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin ELog.Add('hQClose ' + Rec."No."); exit(true); end;
    trigger OnClosePage() begin ELog.Add('hClose ' + Rec."No.");  end;
    trigger OnNewRecord(BelowxRec: Boolean) begin ELog.Add('hNew ' + Rec."No.");  end;
    trigger OnAfterGetRecord() begin ELog.Add('hGet ' + Rec."No.");  end;
    trigger OnAfterGetCurrRecord() begin ELog.Add('hCurr ' + Rec."No.");  end;
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean begin ELog.Add('hIns ' + Rec."No."); exit(true); end;
    trigger OnModifyRecord(): Boolean begin ELog.Add('hMod ' + Rec."No."); exit(true); end;
}

page 77427 "R5 KC P"
{
    ApplicationArea = All;
    PageType = CardPart;
    SourceTable = "R5 Line";
    layout { area(Content) { group(Rep) { field(Head; Rec.Head) { ApplicationArea = All; } field("No."; Rec."No.") { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } field(Kind; Rec.Kind) { ApplicationArea = All; } } } }
    var ELog: Codeunit "R5 Log";
    trigger OnOpenPage() begin ELog.Add('pOpen ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin ELog.Add('pQClose ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty)); exit(true); end;
    trigger OnClosePage() begin ELog.Add('pClose ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnNewRecord(BelowxRec: Boolean) begin ELog.Add('pNew ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnAfterGetRecord() begin ELog.Add('pGet ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnAfterGetCurrRecord() begin ELog.Add('pCurr ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean begin ELog.Add('pIns ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty)); exit(true); end;
    trigger OnModifyRecord(): Boolean begin ELog.Add('pMod ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty)); exit(true); end;
}

page 77428 "R5 KC H"
{
    ApplicationArea = All;
    PageType = Card;
    SourceTable = "R5 Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Cst; "R5 KC P") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
    var ELog: Codeunit "R5 Log";
    trigger OnOpenPage() begin ELog.Add('hOpen ' + Rec."No.");  end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin ELog.Add('hQClose ' + Rec."No."); exit(true); end;
    trigger OnClosePage() begin ELog.Add('hClose ' + Rec."No.");  end;
    trigger OnNewRecord(BelowxRec: Boolean) begin ELog.Add('hNew ' + Rec."No.");  end;
    trigger OnAfterGetRecord() begin ELog.Add('hGet ' + Rec."No.");  end;
    trigger OnAfterGetCurrRecord() begin ELog.Add('hCurr ' + Rec."No.");  end;
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean begin ELog.Add('hIns ' + Rec."No."); exit(true); end;
    trigger OnModifyRecord(): Boolean begin ELog.Add('hMod ' + Rec."No."); exit(true); end;
}

page 77429 "R5 DL P"
{
    ApplicationArea = All;
    PageType = ListPart;
    SourceTable = "R5 Line";
    layout { area(Content) { repeater(Rep) { field(Head; Rec.Head) { ApplicationArea = All; } field("No."; Rec."No.") { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } field(Kind; Rec.Kind) { ApplicationArea = All; } } } }
    var ELog: Codeunit "R5 Log";
    trigger OnOpenPage() begin ELog.Add('pOpen ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin ELog.Add('pQClose ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty)); exit(true); end;
    trigger OnClosePage() begin ELog.Add('pClose ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnNewRecord(BelowxRec: Boolean) begin ELog.Add('pNew ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnAfterGetRecord() begin ELog.Add('pGet ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnAfterGetCurrRecord() begin ELog.Add('pCurr ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean begin ELog.Add('pIns ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty)); exit(true); end;
    trigger OnModifyRecord(): Boolean begin ELog.Add('pMod ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty)); exit(true); end;
}

page 77430 "R5 DL H"
{
    ApplicationArea = All;
    PageType = Document;
    SourceTable = "R5 Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Cst; "R5 DL P") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
    var ELog: Codeunit "R5 Log";
    trigger OnOpenPage() begin ELog.Add('hOpen ' + Rec."No.");  end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin ELog.Add('hQClose ' + Rec."No."); exit(true); end;
    trigger OnClosePage() begin ELog.Add('hClose ' + Rec."No.");  end;
    trigger OnNewRecord(BelowxRec: Boolean) begin ELog.Add('hNew ' + Rec."No.");  end;
    trigger OnAfterGetRecord() begin ELog.Add('hGet ' + Rec."No.");  end;
    trigger OnAfterGetCurrRecord() begin ELog.Add('hCurr ' + Rec."No.");  end;
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean begin ELog.Add('hIns ' + Rec."No."); exit(true); end;
    trigger OnModifyRecord(): Boolean begin ELog.Add('hMod ' + Rec."No."); exit(true); end;
}

page 77431 "R5 EL P"
{
    ApplicationArea = All;
    PageType = ListPart;
    SourceTable = "R5 Line";
    layout { area(Content) { repeater(Rep) { field(Head; Rec.Head) { ApplicationArea = All; } field("No."; Rec."No.") { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } field(Kind; Rec.Kind) { ApplicationArea = All; } } } }
    var ELog: Codeunit "R5 Log";
    trigger OnOpenPage() begin ELog.Add('pOpen ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin ELog.Add('pQClose ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty)); exit(true); end;
    trigger OnClosePage() begin ELog.Add('pClose ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnNewRecord(BelowxRec: Boolean) begin ELog.Add('pNew ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnAfterGetRecord() begin ELog.Add('pGet ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnAfterGetCurrRecord() begin ELog.Add('pCurr ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty));  end;
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean begin ELog.Add('pIns ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty)); if Rec."No." = 'K1' then Error('ins raised'); exit(true); end;
    trigger OnModifyRecord(): Boolean begin ELog.Add('pMod ' + Rec.Head + '/' + Rec."No." + '/' + Format(Rec.Qty)); if Rec."No." = '' then Error('mod raised'); exit(true); end;
}

page 77432 "R5 EL H"
{
    ApplicationArea = All;
    PageType = Card;
    SourceTable = "R5 Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Cst; "R5 EL P") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
    var ELog: Codeunit "R5 Log";
    trigger OnOpenPage() begin ELog.Add('hOpen ' + Rec."No.");  end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin ELog.Add('hQClose ' + Rec."No."); exit(true); end;
    trigger OnClosePage() begin ELog.Add('hClose ' + Rec."No.");  end;
    trigger OnNewRecord(BelowxRec: Boolean) begin ELog.Add('hNew ' + Rec."No.");  end;
    trigger OnAfterGetRecord() begin ELog.Add('hGet ' + Rec."No.");  end;
    trigger OnAfterGetCurrRecord() begin ELog.Add('hCurr ' + Rec."No.");  end;
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean begin ELog.Add('hIns ' + Rec."No."); exit(true); end;
    trigger OnModifyRecord(): Boolean begin ELog.Add('hMod ' + Rec."No."); exit(true); end;
}

codeunit 77457 "R5 SEL"
{
    Subtype = Test;
    var Data: Codeunit "R5 Data"; Log: Codeunit "R5 Log";


    local procedure Do_EL_Open(var TP: TestPage "R5 EL H") begin Data.Init(); TP.OpenEdit(); Log.Take();  end;
    local procedure Own_EL_Open() var TP: TestPage "R5 EL H"; begin Do_EL_Open(TP); Log.Take(); end;
    local procedure Err_EL_Open() var TP: TestPage "R5 EL H"; begin Do_EL_Open(TP); Log.Take(); Error('stop'); end;
    local procedure Do_EL_Set(var TP: TestPage "R5 EL H") begin Data.Init(); TP.OpenEdit(); Log.Take(); TP.Cst.Qty.SetValue(5); end;
    local procedure Own_EL_Set() var TP: TestPage "R5 EL H"; begin Do_EL_Set(TP); Log.Take(); end;
    local procedure Err_EL_Set() var TP: TestPage "R5 EL H"; begin Do_EL_Set(TP); Log.Take(); Error('stop'); end;
    local procedure Do_EL_NewSet(var TP: TestPage "R5 EL H") begin Data.Init(); TP.OpenEdit(); Log.Take(); TP.Cst.New(); TP.Cst.Qty.SetValue(5); end;
    local procedure Own_EL_NewSet() var TP: TestPage "R5 EL H"; begin Do_EL_NewSet(TP); Log.Take(); end;
    local procedure Err_EL_NewSet() var TP: TestPage "R5 EL H"; begin Do_EL_NewSet(TP); Log.Take(); Error('stop'); end;
    local procedure Do_EL_SetNextKy(var TP: TestPage "R5 EL H") begin Data.Init(); TP.OpenEdit(); Log.Take(); TP.Cst.Qty.SetValue(5); TP.Cst.Next(); TP.Cst."No.".SetValue('K1'); end;
    local procedure Own_EL_SetNextKy() var TP: TestPage "R5 EL H"; begin Do_EL_SetNextKy(TP); Log.Take(); end;
    local procedure Err_EL_SetNextKy() var TP: TestPage "R5 EL H"; begin Do_EL_SetNextKy(TP); Log.Take(); Error('stop'); end;
    local procedure Do_EL_SetNextKySet(var TP: TestPage "R5 EL H") begin Data.Init(); TP.OpenEdit(); Log.Take(); TP.Cst.Qty.SetValue(5); TP.Cst.Next(); TP.Cst."No.".SetValue('K1'); TP.Cst.Qty.SetValue(5); end;
    local procedure Own_EL_SetNextKySet() var TP: TestPage "R5 EL H"; begin Do_EL_SetNextKySet(TP); Log.Take(); end;
    local procedure Err_EL_SetNextKySet() var TP: TestPage "R5 EL H"; begin Do_EL_SetNextKySet(TP); Log.Take(); Error('stop'); end;
    local procedure Do_EL_SetNextSet(var TP: TestPage "R5 EL H") begin Data.Init(); TP.OpenEdit(); Log.Take(); TP.Cst.Qty.SetValue(5); TP.Cst.Next(); TP.Cst.Qty.SetValue(5); end;
    local procedure Own_EL_SetNextSet() var TP: TestPage "R5 EL H"; begin Do_EL_SetNextSet(TP); Log.Take(); end;
    local procedure Err_EL_SetNextSet() var TP: TestPage "R5 EL H"; begin Do_EL_SetNextSet(TP); Log.Take(); Error('stop'); end;
    [Test] procedure EL_SetNextSet_X() var TP: TestPage "R5 EL H"; begin Do_EL_SetNextSet(TP); Log.Take(); TP.Close(); Error('OBS %1 log=%2', Data.Dump(), Log.Take()); end;
    local procedure Do_EL_SetKy(var TP: TestPage "R5 EL H") begin Data.Init(); TP.OpenEdit(); Log.Take(); TP.Cst.Qty.SetValue(5); TP.Cst."No.".SetValue('K1'); end;
    local procedure Own_EL_SetKy() var TP: TestPage "R5 EL H"; begin Do_EL_SetKy(TP); Log.Take(); end;
    local procedure Err_EL_SetKy() var TP: TestPage "R5 EL H"; begin Do_EL_SetKy(TP); Log.Take(); Error('stop'); end;
    local procedure Do_EL_KySet(var TP: TestPage "R5 EL H") begin Data.Init(); TP.OpenEdit(); Log.Take(); TP.Cst."No.".SetValue('K1'); TP.Cst.Qty.SetValue(5); end;
    local procedure Own_EL_KySet() var TP: TestPage "R5 EL H"; begin Do_EL_KySet(TP); Log.Take(); end;
    local procedure Err_EL_KySet() var TP: TestPage "R5 EL H"; begin Do_EL_KySet(TP); Log.Take(); Error('stop'); end;
}
