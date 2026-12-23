codeunit 50300 "LT R1 Log"
{
    SingleInstance = true;

    var
        Entries: Text;

    procedure Clear()
    begin
        Entries := '';
    end;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;

    procedure Get(): Text
    begin
        exit(Entries);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Caption Class", 'OnResolveCaptionClass', '', false, false)]
    local procedure OnResolve(CaptionArea: Text; CaptionExpr: Text; Language: Integer; var Caption: Text; var Resolved: Boolean)
    begin
        if not (CaptionArea in ['LTR1', 'LTR1E']) then
            exit;
        Add(CaptionExpr + '@' + Format(Language, 0, 9));
        if CaptionArea = 'LTR1' then
            Caption := 'answer ' + CaptionExpr + ' ' + Format(Language, 0, 9);
        Resolved := true;
    end;
}

table 50300 "LT R1 Row"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(10; MlEmpty; Decimal) { CaptionML = ENU = 'MlEmpty ml'; CaptionClass = ClsEmpty(); }
        field(11; CcEmpty; Decimal) { Caption = 'CcEmpty cap'; CaptionClass = ''; }
        field(12; Lit3; Decimal) { Caption = 'Lit3 cap'; CaptionClass = '3,lit three'; }
        field(13; Cc3; Decimal) { Caption = 'Cc3 cap'; CaptionClass = '3,'; }
        field(14; Expr; Decimal) { Caption = 'Expr cap'; CaptionClass = ClsExpr(); }
        field(15; NoAnswer; Decimal) { Caption = 'NoAnswer cap'; CaptionClass = 'LTR1E,empty'; }
        field(16; Sub; Decimal) { Caption = 'Sub cap'; CaptionClass = 'LTR1,sub'; }
        field(17; MlFr; Decimal) { CaptionML = ENU = 'MlFr enu', FRA = 'MlFr fra'; CaptionClass = '3,'; }
        field(18; OneMod; Decimal) { Caption = 'OneMod cap'; }
        field(19; NoCap; Decimal) { CaptionClass = '3,'; }
    }
    keys { key(PK; "No.") { Clustered = true; } }

    local procedure ClsEmpty(): Text
    begin
        exit('');
    end;

    local procedure ClsExpr(): Text
    begin
        exit('LTR1,expr');
    end;
}

table 50301 "LT R1 Line"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(10; P; Decimal) { Caption = 'P cap'; CaptionClass = ClsP(); }
    }
    keys { key(PK; "No.") { Clustered = true; } }

    local procedure ClsP(): Text
    var
        Log: Codeunit "LT R1 Log";
    begin
        Log.Add('P');
        exit('3,p');
    end;
}

table 50302 "LT R1 Count"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(10; A; Decimal) { Caption = 'A cap'; CaptionClass = ClsA(); }
    }
    keys { key(PK; "No.") { Clustered = true; } }

    local procedure ClsA(): Text
    var
        Log: Codeunit "LT R1 Log";
    begin
        Log.Add('A');
        exit('3,a');
    end;
}

table 50303 "LT R1 Aba"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(10; Aba; Decimal) { Caption = 'Aba cap'; CaptionClass = 'LTR1,aba'; }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 50304 "LT R1 Lst"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(10; Lst; Decimal) { Caption = 'Lst cap'; CaptionClass = 'LTR1,list'; }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

page 50300 "LT R1 Card"
{
    PageType = Card;
    SourceTable = "LT R1 Row";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            field(OverEmpty; Rec.CcEmpty) { ApplicationArea = All; Caption = 'Control own'; }
            field(MlOverLit; Rec.Lit3) { ApplicationArea = All; CaptionML = ENU = 'Ctl ml'; }
            field(Expr; Rec.Expr) { ApplicationArea = All; }
        }
    }
}

page 50301 "LT R1 Sub List"
{
    PageType = List;
    SourceTable = "LT R1 Lst";
    ApplicationArea = All;
    layout { area(Content) { repeater(R) { field(Lst; Rec.Lst) { ApplicationArea = All; } } } }
}

page 50302 "LT R1 Lines"
{
    PageType = ListPart;
    SourceTable = "LT R1 Line";
    ApplicationArea = All;
    layout { area(Content) { repeater(R) { field(P; Rec.P) { ApplicationArea = All; } } } }
}

page 50303 "LT R1 Count Card"
{
    PageType = Card;
    SourceTable = "LT R1 Count";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            field(A; Rec.A) { ApplicationArea = All; }
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Hid; Rec."No.") { ApplicationArea = All; Visible = false; }
        }
    }
}

page 50304 "LT R1 Count List"
{
    PageType = List;
    SourceTable = "LT R1 Count";
    ApplicationArea = All;
    layout { area(Content) { repeater(R) { field(A; Rec.A) { ApplicationArea = All; } field("No."; Rec."No.") { ApplicationArea = All; } field(Again; Rec."No.") { ApplicationArea = All; } } } }
}

page 50305 "LT R1 Part Card"
{
    PageType = Card;
    SourceTable = "LT R1 Count";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            field(A; Rec.A) { ApplicationArea = All; }
            part(Lines; "LT R1 Lines") { ApplicationArea = All; }
        }
    }
}

page 50306 "LT R1 Edit Card"
{
    PageType = Card;
    SourceTable = "LT R1 Row";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            field(Lit3; Rec.Lit3) { ApplicationArea = All; }
            field("No."; Rec."No.") { ApplicationArea = All; }
        }
    }
}

tableextension 50300 "LT R1 Ext" extends "LT R1 Base Row"
{
    fields
    {
        modify(OneMod) { Caption = 'OneMod modcap'; }
    }
}
