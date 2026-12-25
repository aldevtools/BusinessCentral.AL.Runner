table 77706 "CH Head"
{
    DataClassification = SystemMetadata;
    fields { field(1; "No."; Code[10]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 77707 "CH Line"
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

codeunit 77708 "CH Log"
{
    SingleInstance = true;

    var
        T: Text;

    procedure Add(S: Text)
    begin
        T += S + ';';
    end;

    procedure Take() R: Text
    begin
        R := T;
        T := '';
    end;
}

codeunit 77709 "CH Data"
{
    procedure Init(WithHead: Boolean; WithLine: Boolean)
    var
        Line: Record "CH Line";
        Head: Record "CH Head";
        Log: Codeunit "CH Log";
    begin
        Line.DeleteAll();
        Head.DeleteAll();
        if WithHead then begin
            Head."No." := 'H1';
            Head.Insert();
        end;
        if WithLine then
            Ins('L1', 8);
        Log.Take();
    end;

    procedure Ins(No: Code[10]; Qty: Decimal)
    var
        Line: Record "CH Line";
    begin
        Line.Head := 'H1';
        Line."No." := No;
        Line.Qty := Qty;
        Line.Kind := 'K';
        Line.Insert();
    end;

    procedure Other()
    var
        Line: Record "CH Line";
    begin
        Line.Head := 'H2';
        Line."No." := 'M1';
        Line.Qty := 4;
        Line.Kind := 'X';
        Line.Insert();
    end;

    procedure Dump() R: Text
    var
        Line: Record "CH Line";
    begin
        if Line.FindSet() then
            repeat
                R += StrSubstNo('%1/%2/%3/%4,', Line.Head, Line."No.", Line.Qty, Line.Kind);
            until Line.Next() = 0;
    end;
}



page 77720 "CH PKL"
{
    ApplicationArea = All;
    PageType = ListPart;
    SourceTable = "CH Line";
    layout { area(Content) { repeater(Rep) { field(Head; Rec.Head) { ApplicationArea = All; } field("No."; Rec."No.") { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } field(Kind; Rec.Kind) { ApplicationArea = All; } } } }
    trigger OnNewRecord(BelowxRec: Boolean) begin ELog.Add('New'); end;
    trigger OnAfterGetRecord() begin ELog.Add('Get ' + Rec.Head + '/' + Rec."No."); end;
    trigger OnAfterGetCurrRecord() begin ELog.Add('Curr ' + Rec.Head + '/' + Rec."No."); end;
    var ELog: Codeunit "CH Log";
}

page 77721 "CH HKL"
{
    ApplicationArea = All;
    PageType = Card;
    SourceTable = "CH Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Cst; "CH PKL") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
    actions { area(Processing) { action(Upd) { ApplicationArea = All; trigger OnAction() begin CurrPage.Update(false); end; } } }
}

page 77722 "CH PV6"
{
    ApplicationArea = All;
    PageType = ListPart;
    SourceTable = "CH Line";
    layout { area(Content) { repeater(Rep) { field(Head; Rec.Head) { ApplicationArea = All; } field("No."; Rec."No.") { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } field(Kind; Rec.Kind) { ApplicationArea = All; } } } }
    trigger OnNewRecord(BelowxRec: Boolean) begin ELog.Add('New'); end;
    var ELog: Codeunit "CH Log";
}

page 77723 "CH HV6"
{
    ApplicationArea = All;
    PageType = Card;
    SourceTable = "CH Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Cst; "CH PV6") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
    actions { area(Processing) { action(Upd) { ApplicationArea = All; trigger OnAction() begin CurrPage.Update(false); end; } } }
}

page 77724 "CH PV0"
{
    ApplicationArea = All;
    PageType = ListPart;
    SourceTable = "CH Line";
    layout { area(Content) { repeater(Rep) { field(Head; Rec.Head) { ApplicationArea = All; } field("No."; Rec."No.") { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } field(Kind; Rec.Kind) { ApplicationArea = All; } } } }
    var ELog: Codeunit "CH Log";
}

page 77725 "CH HV0"
{
    ApplicationArea = All;
    PageType = Card;
    SourceTable = "CH Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Cst; "CH PV0") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
    actions { area(Processing) { action(Upd) { ApplicationArea = All; trigger OnAction() begin CurrPage.Update(false); end; } } }
}

page 77726 "CH PSUB"
{
    ApplicationArea = All;
    PageType = ListPart;
    SourceTable = "CH Line";
    layout { area(Content) { repeater(Rep) { field(Head; Rec.Head) { ApplicationArea = All; } field("No."; Rec."No.") { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } field(Kind; Rec.Kind) { ApplicationArea = All; } } } }
    trigger OnNewRecord(BelowxRec: Boolean) begin ELog.Add('New'); end;
    var ELog: Codeunit "CH Log";
}

page 77727 "CH HSUB"
{
    ApplicationArea = All;
    PageType = Card;
    SourceTable = "CH Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Cst; "CH PSUB") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
    actions { area(Processing) { action(Upd) { ApplicationArea = All; trigger OnAction() begin CurrPage.Update(false); end; } } }
}

page 77728 "CH PEXT"
{
    ApplicationArea = All;
    PageType = ListPart;
    SourceTable = "CH Line";
    layout { area(Content) { repeater(Rep) { field(Head; Rec.Head) { ApplicationArea = All; } field("No."; Rec."No.") { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } field(Kind; Rec.Kind) { ApplicationArea = All; } } } }
    trigger OnNewRecord(BelowxRec: Boolean) begin ELog.Add('New'); end;
    var ELog: Codeunit "CH Log";
}

page 77729 "CH HEXT"
{
    ApplicationArea = All;
    PageType = Card;
    SourceTable = "CH Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Cst; "CH PEXT") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
    actions { area(Processing) { action(Upd) { ApplicationArea = All; trigger OnAction() begin CurrPage.Update(false); end; } } }
}

page 77730 "CH PEMP"
{
    ApplicationArea = All;
    PageType = ListPart;
    SourceTable = "CH Line";
    layout { area(Content) { repeater(Rep) { field(Head; Rec.Head) { ApplicationArea = All; } field("No."; Rec."No.") { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } field(Kind; Rec.Kind) { ApplicationArea = All; } } } }
    trigger OnNewRecord(BelowxRec: Boolean) begin ELog.Add('New'); end;
    trigger OnAfterGetCurrRecord() begin end;
    var ELog: Codeunit "CH Log";
}

page 77731 "CH HEMP"
{
    ApplicationArea = All;
    PageType = Card;
    SourceTable = "CH Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Cst; "CH PEMP") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
    actions { area(Processing) { action(Upd) { ApplicationArea = All; trigger OnAction() begin CurrPage.Update(false); end; } } }
}

pageextension 77740 "CH XEXT" extends "CH PEXT"
{
    trigger OnAfterGetCurrRecord() begin XLog.Add('Curr ' + Rec.Head + '/' + Rec."No."); end;
    var XLog: Codeunit "CH Log";
}

codeunit 77741 "CH Sub"
{
    [EventSubscriber(ObjectType::Page, Page::"CH PSUB", 'OnAfterGetCurrRecordEvent', '', false, false)]
    local procedure OnCurr(var Rec: Record "CH Line")
    var SLog: Codeunit "CH Log";
    begin SLog.Add('Curr ' + Rec.Head + '/' + Rec."No."); end;
}

codeunit 77742 "CH TKL"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure KL_UpdKyLastKzSet()
    var
        TP: TestPage "CH HKL";
        Data: Codeunit "CH Data";
        Log: Codeunit "CH Log";
        S: Text;
    begin
        Data.Init(false, true);
        Data.Other();
        TP.OpenEdit();
        S := 'open [' + Log.Take() + ']';
        TP.Upd.Invoke();
        S += ' Upd';
        S += ' ' + StrSubstNo('%1/%2/%3/%4', TP.Cst.Head.Value, TP.Cst."No.".Value, TP.Cst.Qty.Value, TP.Cst.Kind.Value);
        S += ' [' + Log.Take() + ']';
        TP.Cst."No.".SetValue('K1');
        S += ' Ky';
        S += ' ' + StrSubstNo('%1/%2/%3/%4', TP.Cst.Head.Value, TP.Cst."No.".Value, TP.Cst.Qty.Value, TP.Cst.Kind.Value);
        S += ' [' + Log.Take() + ']';
        S += ' Last=' + Format(TP.Cst.Last());
        S += ' ' + StrSubstNo('%1/%2/%3/%4', TP.Cst.Head.Value, TP.Cst."No.".Value, TP.Cst.Qty.Value, TP.Cst.Kind.Value);
        S += ' [' + Log.Take() + ']';
        TP.Cst."No.".SetValue('K2');
        S += ' Kz';
        S += ' ' + StrSubstNo('%1/%2/%3/%4', TP.Cst.Head.Value, TP.Cst."No.".Value, TP.Cst.Qty.Value, TP.Cst.Kind.Value);
        S += ' [' + Log.Take() + ']';
        TP.Cst.Qty.SetValue(5);
        S += ' Set';
        S += ' ' + StrSubstNo('%1/%2/%3/%4', TP.Cst.Head.Value, TP.Cst."No.".Value, TP.Cst.Qty.Value, TP.Cst.Kind.Value);
        S += ' [' + Log.Take() + ']';
        S += ' tbl=' + Data.Dump();
        Error('OBS %1', S);
    end;
}
