table 78670 "CP Bare"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Grp; Code[20]) { }
    }
    keys { key(PK; "No.") { } }
}

table 78671 "CP Tgt"
{
    DrillDownPageId = "CP Tgt List";
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Grp; Code[20]) { }
    }
    keys { key(PK; "No.") { } }
}

table 78672 "CP Hdr"
{
    fields
    {
        field(1; Code; Code[10]) { }
        field(10; LkNone; Code[20]) { FieldClass = FlowField; Editable = false; CalcFormula = lookup("CP Bare".Grp where("No." = const(3))); }
        field(11; OnNone; Integer) { FieldClass = FlowField; Editable = false; CalcFormula = count("CP Tgt" where(Grp = field(LkNone))); }
        field(12; LkRec; Code[20]) { FieldClass = FlowField; Editable = false; CalcFormula = lookup("CP Bare".Grp where("No." = const(3))); }
        field(13; OnRec; Integer) { FieldClass = FlowField; Editable = false; CalcFormula = count("CP Tgt" where(Grp = field(LkRec))); }
        field(14; LkCurr; Code[20]) { FieldClass = FlowField; Editable = false; CalcFormula = lookup("CP Bare".Grp where("No." = const(3))); }
        field(15; OnCurr; Integer) { FieldClass = FlowField; Editable = false; CalcFormula = count("CP Tgt" where(Grp = field(LkCurr))); }
        field(16; LkAuto; Code[20]) { FieldClass = FlowField; Editable = false; CalcFormula = lookup("CP Bare".Grp where("No." = const(3))); }
        field(17; OnAuto; Integer) { FieldClass = FlowField; Editable = false; CalcFormula = count("CP Tgt" where(Grp = field(LkAuto))); }
        field(18; LkExt; Code[20]) { FieldClass = FlowField; Editable = false; CalcFormula = lookup("CP Bare".Grp where("No." = const(3))); }
        field(19; OnExt; Integer) { FieldClass = FlowField; Editable = false; CalcFormula = count("CP Tgt" where(Grp = field(LkExt))); }
        field(20; LkUnit; Code[20]) { FieldClass = FlowField; Editable = false; CalcFormula = lookup("CP Bare".Grp where("No." = const(3))); }
        field(21; OnUnit; Integer) { FieldClass = FlowField; Editable = false; CalcFormula = count("CP Tgt" where(Grp = field(LkUnit))); }
        field(22; LkSkip; Code[20]) { FieldClass = FlowField; Editable = false; CalcFormula = lookup("CP Bare".Grp where("No." = const(3))); }
        field(23; OnSkip; Integer) { FieldClass = FlowField; Editable = false; CalcFormula = count("CP Tgt" where(Grp = field(LkSkip))); }
    }
    keys { key(PK; Code) { } }
}

page 78673 "CP Tgt List"
{
    PageType = List;
    SourceTable = "CP Tgt";
    layout
    {
        area(Content)
        {
            repeater(G) { field("No."; Rec."No.") { } field(Grp; Rec.Grp) { } }
        }
    }
    trigger OnOpenPage()
    var
        Log: Codeunit "DP Log";
    begin
        Rec.FilterGroup(0);
        Log.Add('f=' + Rec.GetFilter(Grp));
    end;
}

page 78674 "CP Card"
{
    PageType = Card;
    SourceTable = "CP Hdr";
    layout
    {
        area(Content)
        {
            group(G)
            {
                field(Code; Rec.Code) { }
                field(OnNone; Rec.OnNone) { }
                field(LkNone; Rec.LkNone) { Visible = false; }
                field(OnRec; Rec.OnRec) { }
                field(LkRec; Rec.LkRec) { Visible = false; }
                field(OnCurr; Rec.OnCurr) { }
                field(LkCurr; Rec.LkCurr) { Visible = false; }
                field(OnAuto; Rec.OnAuto) { }
                field(LkAuto; Rec.LkAuto) { Visible = false; }
                field(OnExt; Rec.OnExt) { }
                field(LkExt; Rec.LkExt) { Visible = false; }
                field(OnUnit; Rec.OnUnit) { }
                field(LkUnit; Rec.LkUnit) { Visible = false; }
                field(OnSkip; Rec.OnSkip) { }
                field(LkSkip; Rec.LkSkip) { Visible = false; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetAutoCalcFields(LkAuto);
    end;

    trigger OnAfterGetRecord()
    var
        Calc: Codeunit "CP Calc";
    begin
        Rec.CalcFields(LkRec);
        Calc.Unit(Rec);
        if Rec.Code = 'ZZ' then
            Rec.CalcFields(LkSkip);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Rec.CalcFields(LkCurr);
    end;
}

pageextension 78675 "CP Card Ext" extends "CP Card"
{
    trigger OnAfterGetRecord()
    begin
        Rec.CalcFields(LkExt);
    end;
}

codeunit 78677 "CP Calc"
{
    procedure Unit(var Hdr: Record "CP Hdr")
    begin
        Hdr.CalcFields(LkUnit);
    end;
}

codeunit 78676 "CP Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "DP Log";

    local procedure Setup()
    var
        Hdr: Record "CP Hdr";
        Bare: Record "CP Bare";
        Tgt: Record "CP Tgt";
        I: Integer;
    begin
        Hdr.DeleteAll();
        Bare.DeleteAll();
        Tgt.DeleteAll();
        for I := 1 to 4 do begin
            Bare."No." := I;
            Bare.Grp := 'G1';
            Tgt."No." := I;
            Tgt.Grp := 'G1';
            if I = 3 then begin
                Bare.Grp := 'G2';
                Tgt.Grp := 'G2';
            end;
            Bare.Insert();
            Tgt.Insert();
        end;
        Hdr.Code := 'H1';
        Hdr.Insert();
        Log.Take();
    end;

    [Test]
    [HandlerFunctions('HF')]
    procedure NoneHidden()
    var
        Card: TestPage "CP Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.OnNone.DrillDown();
        Log.Expect('f='''';tf='''';row=;');
    end;

    [Test]
    [HandlerFunctions('HF')]
    procedure RecHidden()
    var
        Card: TestPage "CP Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.OnRec.DrillDown();
        Log.Expect('f=G2;tf=G2;row=3;');
    end;

    [Test]
    [HandlerFunctions('HF')]
    procedure CurrHidden()
    var
        Card: TestPage "CP Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.OnCurr.DrillDown();
        Log.Expect('f=G2;tf=G2;row=3;');
    end;

    [Test]
    [HandlerFunctions('HF')]
    procedure AutoHidden()
    var
        Card: TestPage "CP Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.OnAuto.DrillDown();
        Log.Expect('f=G2;tf=G2;row=3;');
    end;

    [Test]
    [HandlerFunctions('HF')]
    procedure ExtHidden()
    var
        Card: TestPage "CP Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.OnExt.DrillDown();
        Log.Expect('f=G2;tf=G2;row=3;');
    end;

    [Test]
    [HandlerFunctions('HF')]
    procedure UnitHidden()
    var
        Card: TestPage "CP Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.OnUnit.DrillDown();
        Log.Expect('f=G2;tf=G2;row=3;');
    end;

    [Test]
    [HandlerFunctions('HF')]
    procedure SkipHidden()
    var
        Card: TestPage "CP Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.OnSkip.DrillDown();
        Log.Expect('f='''';tf='''';row=;');
    end;

    [PageHandler]
    procedure HF(var P: TestPage "CP Tgt List")
    begin
        Log.Add('tf=' + P.Filter.GetFilter(Grp));
        Log.Add('row=' + P."No.".Value());
    end;
}
