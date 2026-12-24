table 77806 "TT Head"
{
    DataClassification = SystemMetadata;
    fields { field(1; "No."; Code[10]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 77807 "TT Line"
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

codeunit 77808 "TT Log"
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

codeunit 77809 "TT Data"
{
    procedure Init(WithHead: Boolean; WithLine: Boolean)
    var
        Line: Record "TT Line";
        Head: Record "TT Head";
        Log: Codeunit "TT Log";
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
        Line: Record "TT Line";
    begin
        Line.Head := 'H1';
        Line."No." := No;
        Line.Qty := Qty;
        Line.Kind := 'K';
        Line.Insert();
    end;

    procedure Other()
    var
        Line: Record "TT Line";
    begin
        Line.Head := 'H2';
        Line."No." := 'M1';
        Line.Qty := 4;
        Line.Kind := 'X';
        Line.Insert();
    end;

    procedure Dump() R: Text
    var
        Line: Record "TT Line";
    begin
        if Line.FindSet() then
            repeat
                R += StrSubstNo('%1/%2/%3/%4,', Line.Head, Line."No.", Line.Qty, Line.Kind);
            until Line.Next() = 0;
    end;
}


page 77810 "TT PL"
{
    ApplicationArea = All;
    PageType = ListPart;
    SourceTable = "TT Line";
    layout { area(Content) { repeater(Rep) { field(Head; Rec.Head) { ApplicationArea = All; } field("No."; Rec."No.") { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } field(Kind; Rec.Kind) { ApplicationArea = All; } } } }

    trigger OnNewRecord(BelowxRec: Boolean) begin ELog.Add('New'); end;
    trigger OnAfterGetRecord() begin ELog.Add('Get ' + Rec.Head + '/' + Rec."No."); end;
    trigger OnAfterGetCurrRecord() begin ELog.Add('Curr ' + Rec.Head + '/' + Rec."No."); end;
    var ELog: Codeunit "TT Log";
}

page 77811 "TT PC"
{
    ApplicationArea = All;
    PageType = CardPart;
    SourceTable = "TT Line";
    layout { area(Content) { group(Rep) { field(Head; Rec.Head) { ApplicationArea = All; } field("No."; Rec."No.") { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } field(Kind; Rec.Kind) { ApplicationArea = All; } } } }

    trigger OnNewRecord(BelowxRec: Boolean) begin ELog.Add('New'); end;
    trigger OnAfterGetRecord() begin ELog.Add('Get ' + Rec.Head + '/' + Rec."No."); end;
    trigger OnAfterGetCurrRecord() begin ELog.Add('Curr ' + Rec.Head + '/' + Rec."No."); end;
    var ELog: Codeunit "TT Log";
}

page 77812 "TT KL"
{
    ApplicationArea = All;
    PageType = Card;
    SourceTable = "TT Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Cst; "TT PL") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
    actions { area(Processing) { action(Upd) { ApplicationArea = All; trigger OnAction() begin CurrPage.Update(false); end; } } }
}

page 77813 "TT KC"
{
    ApplicationArea = All;
    PageType = Card;
    SourceTable = "TT Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Cst; "TT PC") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
    actions { area(Processing) { action(Upd) { ApplicationArea = All; trigger OnAction() begin CurrPage.Update(false); end; } } }
}

page 77814 "TT DL"
{
    ApplicationArea = All;
    PageType = Document;
    SourceTable = "TT Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Cst; "TT PL") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
    actions { area(Processing) { action(Upd) { ApplicationArea = All; trigger OnAction() begin CurrPage.Update(false); end; } } }
}

page 77815 "TT DC"
{
    ApplicationArea = All;
    PageType = Document;
    SourceTable = "TT Head";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Cst; "TT PC") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
    actions { area(Processing) { action(Upd) { ApplicationArea = All; trigger OnAction() begin CurrPage.Update(false); end; } } }
}

page 77820 "TT PV0"
{
    PageType = ListPart;
    SourceTable = "TT Line";
    ApplicationArea = All;
    layout { area(Content) { repeater(Rep) { field("No."; Rec."No.") { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } field(Note; Note) { ApplicationArea = All; } } } }
    var ELog: Codeunit "TT Log";
    var Note: Text;
}

page 77821 "TT HV0"
{
    PageType = Card;
    SourceTable = "TT Head";
    ApplicationArea = All;
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Cst; "TT PV0") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
}

page 77822 "TT PV1"
{
    PageType = ListPart;
    SourceTable = "TT Line";
    ApplicationArea = All;
    layout { area(Content) { repeater(Rep) { field("No."; Rec."No.") { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } field(Note; Note) { ApplicationArea = All; } } } }
    var ELog: Codeunit "TT Log";
    var Note: Text;
}

page 77823 "TT HV1"
{
    PageType = Card;
    SourceTable = "TT Head";
    ApplicationArea = All;
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Cst; "TT PV1") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
}

page 77824 "TT PV2"
{
    PageType = ListPart;
    SourceTable = "TT Line";
    ApplicationArea = All;
    layout { area(Content) { repeater(Rep) { field(Head; Rec.Head) { ApplicationArea = All; } field("No."; Rec."No.") { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } field(Kind; Rec.Kind) { ApplicationArea = All; } } } }
    var ELog: Codeunit "TT Log";
    var Note: Text;
}

page 77825 "TT HV2"
{
    PageType = Card;
    SourceTable = "TT Head";
    ApplicationArea = All;
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Cst; "TT PV2") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
}

page 77826 "TT PV3"
{
    PageType = ListPart;
    SourceTable = "TT Line";
    ApplicationArea = All;
    layout { area(Content) { repeater(Rep) { field(Head; Rec.Head) { ApplicationArea = All; } field("No."; Rec."No.") { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } field(Kind; Rec.Kind) { ApplicationArea = All; } } } }
    trigger OnNewRecord(BelowxRec: Boolean) begin ELog.Add('New'); end;
    trigger OnAfterGetRecord() begin ELog.Add('Get ' + Rec.Head + '/' + Rec."No."); end;
    trigger OnAfterGetCurrRecord() begin ELog.Add('Curr ' + Rec.Head + '/' + Rec."No."); end;
    var ELog: Codeunit "TT Log";
    var Note: Text;
}

page 77827 "TT HV3"
{
    PageType = Card;
    SourceTable = "TT Head";
    ApplicationArea = All;
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Cst; "TT PV3") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
}

page 77828 "TT PV4"
{
    PageType = ListPart;
    SourceTable = "TT Line";
    ApplicationArea = All;
    layout { area(Content) { repeater(Rep) { field(Head; Rec.Head) { ApplicationArea = All; } field("No."; Rec."No.") { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } field(Note; Note) { ApplicationArea = All; } } } }
    var ELog: Codeunit "TT Log";
    var Note: Text;
}

page 77829 "TT HV4"
{
    PageType = Card;
    SourceTable = "TT Head";
    ApplicationArea = All;
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Cst; "TT PV4") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
}

page 77830 "TT PV5"
{
    PageType = ListPart;
    SourceTable = "TT Line";
    ApplicationArea = All;
    layout { area(Content) { repeater(Rep) { field("No."; Rec."No.") { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } field(Note; Note) { ApplicationArea = All; } } } }
    trigger OnNewRecord(BelowxRec: Boolean) begin ELog.Add('New'); end;
    trigger OnAfterGetRecord() begin ELog.Add('Get ' + Rec.Head + '/' + Rec."No."); end;
    trigger OnAfterGetCurrRecord() begin ELog.Add('Curr ' + Rec.Head + '/' + Rec."No."); end;
    var ELog: Codeunit "TT Log";
    var Note: Text;
}

page 77831 "TT HV5"
{
    PageType = Card;
    SourceTable = "TT Head";
    ApplicationArea = All;
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Cst; "TT PV5") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
}

page 77832 "TT PV6"
{
    PageType = ListPart;
    SourceTable = "TT Line";
    ApplicationArea = All;
    layout { area(Content) { repeater(Rep) { field("No."; Rec."No.") { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } field(Note; Note) { ApplicationArea = All; } } } }
    trigger OnNewRecord(BelowxRec: Boolean) begin ELog.Add('New'); end;
    var ELog: Codeunit "TT Log";
    var Note: Text;
}

page 77833 "TT HV6"
{
    PageType = Card;
    SourceTable = "TT Head";
    ApplicationArea = All;
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Cst; "TT PV6") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
}

page 77834 "TT PV7"
{
    PageType = ListPart;
    SourceTable = "TT Line";
    ApplicationArea = All;
    layout { area(Content) { repeater(Rep) { field("No."; Rec."No.") { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } field(Note; Note) { ApplicationArea = All; } } } }
    trigger OnAfterGetCurrRecord() begin ELog.Add('Curr ' + Rec.Head + '/' + Rec."No."); end;
    var ELog: Codeunit "TT Log";
    var Note: Text;
}

page 77835 "TT HV7"
{
    PageType = Card;
    SourceTable = "TT Head";
    ApplicationArea = All;
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Cst; "TT PV7") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
}

page 77836 "TT PV8"
{
    PageType = ListPart;
    SourceTable = "TT Line";
    ApplicationArea = All;
    layout { area(Content) { repeater(Rep) { field("No."; Rec."No.") { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } field(Note; Note) { ApplicationArea = All; } } } }
    trigger OnAfterGetRecord() begin ELog.Add('Get ' + Rec.Head + '/' + Rec."No."); end;
    var ELog: Codeunit "TT Log";
    var Note: Text;
}

page 77837 "TT HV8"
{
    PageType = Card;
    SourceTable = "TT Head";
    ApplicationArea = All;
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Cst; "TT PV8") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
}

page 77838 "TT PV9"
{
    PageType = ListPart;
    SourceTable = "TT Line";
    ApplicationArea = All;
    layout { area(Content) { repeater(Rep) { field("No."; Rec."No.") { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } field(Kind; Rec.Kind) { ApplicationArea = All; } } } }
    trigger OnNewRecord(BelowxRec: Boolean) begin ELog.Add('New'); end;
    trigger OnAfterGetRecord() begin ELog.Add('Get ' + Rec.Head + '/' + Rec."No."); end;
    trigger OnAfterGetCurrRecord() begin ELog.Add('Curr ' + Rec.Head + '/' + Rec."No."); end;
    var ELog: Codeunit "TT Log";
    var Note: Text;
}

page 77839 "TT HV9"
{
    PageType = Card;
    SourceTable = "TT Head";
    ApplicationArea = All;
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Cst; "TT PV9") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
}

page 77840 "TT PV10"
{
    PageType = ListPart;
    SourceTable = "TT Line";
    ApplicationArea = All;
    layout { area(Content) { repeater(Rep) { field("No."; Rec."No.") { ApplicationArea = All; } field(Qty; Rec.Qty) { ApplicationArea = All; } } } }
    var ELog: Codeunit "TT Log";
    var Note: Text;
}

page 77841 "TT HV10"
{
    PageType = Card;
    SourceTable = "TT Head";
    ApplicationArea = All;
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Cst; "TT PV10") { ApplicationArea = All; SubPageLink = Head = const('H1'); } } }
}

codeunit 77849 "TT Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure T_KL_KyKeyM1KzSet()
    var
        TP: TestPage "TT KL";
        Data: Codeunit "TT Data";
        Log: Codeunit "TT Log";
        S: Text;
    begin
        Data.Init(false, true);
        Data.Other();
        TP.OpenEdit();
        S := 'open [' + Log.Take() + ']';
        TP.Cst."No.".SetValue('K1');
        S += ' Ky';
        S += ' ' + StrSubstNo('%1/%2/%3/%4', TP.Cst.Head.Value, TP.Cst."No.".Value, TP.Cst.Qty.Value, TP.Cst.Kind.Value);
        S += ' [' + Log.Take() + ']';
        S += ' KeyM1=' + Format(TP.Cst.GoToKey('H2', 'M1'));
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
