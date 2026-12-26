// Enum kinds with a blank member (caption a space, or empty), "=" before another caption, and the SetFilter after a Hist walk.

enum 50160 "EB Kind"
{
    value(0; " ") { Caption = ' '; }
    value(1; Open) { Caption = 'Open'; }
    value(2; Released) { Caption = 'Released'; }
    value(3; Pending) { Caption = 'Pending Approval'; }
}

enum 50161 "EC Kind"
{
    value(0; " ") { Caption = ''; }
    value(1; Open) { Caption = 'Open'; }
    value(2; Released) { Caption = 'Released'; }
    value(3; Pending) { Caption = 'Pending Approval'; }
}

table 50160 "EB Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; IsHist; Boolean) { }
        field(3; EB; Enum "EB Kind") { }
        field(4; EC; Enum "EC Kind") { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    procedure Fill()
    var
        I: Integer;
    begin
        Rec.Reset();
        Rec.DeleteAll();
        for I := 1 to 8 do begin
            Rec.Init();
            Rec.Id := I;
            Rec.EB := "EB Kind".FromInteger((I - 1) mod 4);
            Rec.EC := "EC Kind".FromInteger((I - 1) mod 4);
            Rec.Insert();
        end;
    end;
}

page 50160 "EB WT"
{
    PageType = Worksheet;
    SourceTable = "EB Line";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(EBCtl; Rec.EB) { ApplicationArea = All; }
                field(ECCtl; Rec.EC) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(FillAction)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Fill();
                    if Rec.FindFirst() then;
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 50161 "EB LD"
{
    PageType = List;
    SourceTable = "EB Line";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(EBCtl; Rec.EB) { ApplicationArea = All; }
                field(ECCtl; Rec.EC) { ApplicationArea = All; }
            }
        }
    }
}

page 50162 "EB Hist"
{
    PageType = Worksheet;
    SourceTable = "EB Line";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(EBCtl; Rec.EB) { ApplicationArea = All; }
                field(ECCtl; Rec.EC) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(FillAction)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Fill();
                    if Rec.FindFirst() then;
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

codeunit 50160 "EB Tests"
{
    Subtype = Test;

    // ' '
    [Test]
    procedure WT_EB_00()
    var
        P: TestPage "EB WT";
    begin
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(EB, ' ');
        Check(P.Filter.GetFilter(EB), ''' ''');
        Check(WalkWT(P), '1,5');
        P.Close();
    end;

    // ''
    [Test]
    procedure WT_EB_01()
    var
        P: TestPage "EB WT";
    begin
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(EB, '');
        Check(P.Filter.GetFilter(EB), '');
        Check(WalkWT(P), '1,2,3,4,5,6,7,8');
        P.Close();
    end;

    // '|'
    [Test]
    procedure WT_EB_02()
    var
        P: TestPage "EB WT";
    begin
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(EB, '|');
        Check(P.Filter.GetFilter(EB), '');
        Check(WalkWT(P), '1,2,3,4,5,6,7,8');
        P.Close();
    end;

    // ' |Released'
    [Test]
    procedure WT_EB_03()
    var
        P: TestPage "EB WT";
    begin
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(EB, ' |Released');
        Check(P.Filter.GetFilter(EB), ''' ''|Released');
        Check(WalkWT(P), '1,3,5,7');
        P.Close();
    end;

    // 'Released|'
    [Test]
    procedure WT_EB_04()
    var
        P: TestPage "EB WT";
    begin
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(EB, 'Released|');
        Check(P.Filter.GetFilter(EB), 'Released');
        Check(WalkWT(P), '3,7');
        P.Close();
    end;

    // '''''|Released'
    [Test]
    procedure WT_EB_05()
    var
        P: TestPage "EB WT";
    begin
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(EB, '''''|Released');
        Check(P.Filter.GetFilter(EB), 'Released');
        Check(WalkWT(P), '3,7');
        P.Close();
    end;

    // '=Released'
    [Test]
    procedure WT_EB_06()
    var
        P: TestPage "EB WT";
    begin
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(EB, '=Released');
        Check(P.Filter.GetFilter(EB), '');
        Check(WalkWT(P), '1,2,3,4,5,6,7,8');
        P.Close();
    end;

    // 'Released| |Open'
    [Test]
    procedure WT_EB_08()
    var
        P: TestPage "EB WT";
    begin
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(EB, 'Released| |Open');
        Check(P.Filter.GetFilter(EB), 'Released|'' ''|Open');
        Check(WalkWT(P), '1,2,3,5,6,7');
        P.Close();
    end;

    // '|'
    [Test]
    procedure WT_EC_12()
    var
        P: TestPage "EB WT";
    begin
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(EC, '|');
        Check(P.Filter.GetFilter(EC), '|');
        Check(WalkWT(P), '1,5');
        P.Close();
    end;

    // '||'
    [Test]
    procedure WT_EC_13()
    var
        P: TestPage "EB WT";
    begin
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(EC, '||');
        Check(P.Filter.GetFilter(EC), '||');
        Check(WalkWT(P), '1,5');
        P.Close();
    end;

    // 'Released|'
    [Test]
    procedure WT_EC_14()
    var
        P: TestPage "EB WT";
    begin
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(EC, 'Released|');
        Check(P.Filter.GetFilter(EC), 'Released|');
        Check(WalkWT(P), '1,3,5,7');
        P.Close();
    end;

    // '|Released'
    [Test]
    procedure WT_EC_15()
    var
        P: TestPage "EB WT";
    begin
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(EC, '|Released');
        Check(P.Filter.GetFilter(EC), '|Released');
        Check(WalkWT(P), '1,3,5,7');
        P.Close();
    end;

    // ' |Released'
    [Test]
    procedure WT_EC_16()
    var
        P: TestPage "EB WT";
    begin
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(EC, ' |Released');
        Check(P.Filter.GetFilter(EC), 'Released');
        Check(WalkWT(P), '3,7');
        P.Close();
    end;

    // ' | Released'
    [Test]
    procedure WT_EC_17()
    var
        P: TestPage "EB WT";
    begin
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(EC, ' | Released');
        Check(P.Filter.GetFilter(EC), '');
        Check(WalkWT(P), '1,2,3,4,5,6,7,8');
        P.Close();
    end;

    // '=Released|'
    [Test]
    procedure WT_EC_18()
    var
        P: TestPage "EB WT";
    begin
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(EC, '=Released|');
        Check(P.Filter.GetFilter(EC), '');
        Check(WalkWT(P), '1,5');
        P.Close();
    end;

    // '''''|Released'
    [Test]
    procedure WT_EC_19()
    var
        P: TestPage "EB WT";
    begin
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(EC, '''''|Released');
        Check(P.Filter.GetFilter(EC), 'Released');
        Check(WalkWT(P), '3,7');
        P.Close();
    end;

    // ' '
    [Test]
    procedure LD_EB_00()
    var
        Line: Record "EB Line";
        P: TestPage "EB LD";
    begin
        Line.Fill();
        Commit();
        P.OpenEdit();
        P.Filter.SetFilter(EB, ' ');
        Check(P.Filter.GetFilter(EB), ''' ''');
        Check(WalkLD(P), '1,5');
        P.Close();
    end;

    // '|'
    [Test]
    procedure LD_EB_02()
    var
        Line: Record "EB Line";
        P: TestPage "EB LD";
    begin
        Line.Fill();
        Commit();
        P.OpenEdit();
        P.Filter.SetFilter(EB, '|');
        Check(P.Filter.GetFilter(EB), '');
        Check(WalkLD(P), '1,2,3,4,5,6,7,8');
        P.Close();
    end;

    // ' |Released'
    [Test]
    procedure LD_EB_03()
    var
        Line: Record "EB Line";
        P: TestPage "EB LD";
    begin
        Line.Fill();
        Commit();
        P.OpenEdit();
        P.Filter.SetFilter(EB, ' |Released');
        Check(P.Filter.GetFilter(EB), ''' ''|Released');
        Check(WalkLD(P), '1,3,5,7');
        P.Close();
    end;

    // 'Released|'
    [Test]
    procedure LD_EB_04()
    var
        Line: Record "EB Line";
        P: TestPage "EB LD";
    begin
        Line.Fill();
        Commit();
        P.OpenEdit();
        P.Filter.SetFilter(EB, 'Released|');
        Check(P.Filter.GetFilter(EB), 'Released');
        Check(WalkLD(P), '3,7');
        P.Close();
    end;

    // '''''|Released'
    [Test]
    procedure LD_EB_05()
    var
        Line: Record "EB Line";
        P: TestPage "EB LD";
    begin
        Line.Fill();
        Commit();
        P.OpenEdit();
        P.Filter.SetFilter(EB, '''''|Released');
        Check(P.Filter.GetFilter(EB), 'Released');
        Check(WalkLD(P), '3,7');
        P.Close();
    end;

    // '=Released'
    [Test]
    procedure LD_EB_06()
    var
        Line: Record "EB Line";
        P: TestPage "EB LD";
    begin
        Line.Fill();
        Commit();
        P.OpenEdit();
        P.Filter.SetFilter(EB, '=Released');
        Check(P.Filter.GetFilter(EB), '');
        Check(WalkLD(P), '1,2,3,4,5,6,7,8');
        P.Close();
    end;

    // 'Released| |Open'
    [Test]
    procedure LD_EB_08()
    var
        Line: Record "EB Line";
        P: TestPage "EB LD";
    begin
        Line.Fill();
        Commit();
        P.OpenEdit();
        P.Filter.SetFilter(EB, 'Released| |Open');
        Check(P.Filter.GetFilter(EB), 'Released|'' ''|Open');
        Check(WalkLD(P), '1,2,3,5,6,7');
        P.Close();
    end;

    // '|'
    [Test]
    procedure LD_EC_12()
    var
        Line: Record "EB Line";
        P: TestPage "EB LD";
    begin
        Line.Fill();
        Commit();
        P.OpenEdit();
        P.Filter.SetFilter(EC, '|');
        Check(P.Filter.GetFilter(EC), '|');
        Check(WalkLD(P), '1,5');
        P.Close();
    end;

    // '||'
    [Test]
    procedure LD_EC_13()
    var
        Line: Record "EB Line";
        P: TestPage "EB LD";
    begin
        Line.Fill();
        Commit();
        P.OpenEdit();
        P.Filter.SetFilter(EC, '||');
        Check(P.Filter.GetFilter(EC), '||');
        Check(WalkLD(P), '1,5');
        P.Close();
    end;

    // 'Released|'
    [Test]
    procedure LD_EC_14()
    var
        Line: Record "EB Line";
        P: TestPage "EB LD";
    begin
        Line.Fill();
        Commit();
        P.OpenEdit();
        P.Filter.SetFilter(EC, 'Released|');
        Check(P.Filter.GetFilter(EC), 'Released|');
        Check(WalkLD(P), '1,3,5,7');
        P.Close();
    end;

    // '|Released'
    [Test]
    procedure LD_EC_15()
    var
        Line: Record "EB Line";
        P: TestPage "EB LD";
    begin
        Line.Fill();
        Commit();
        P.OpenEdit();
        P.Filter.SetFilter(EC, '|Released');
        Check(P.Filter.GetFilter(EC), '|Released');
        Check(WalkLD(P), '1,3,5,7');
        P.Close();
    end;

    // ' |Released'
    [Test]
    procedure LD_EC_16()
    var
        Line: Record "EB Line";
        P: TestPage "EB LD";
    begin
        Line.Fill();
        Commit();
        P.OpenEdit();
        P.Filter.SetFilter(EC, ' |Released');
        Check(P.Filter.GetFilter(EC), 'Released');
        Check(WalkLD(P), '3,7');
        P.Close();
    end;

    // ' | Released'
    [Test]
    procedure LD_EC_17()
    var
        Line: Record "EB Line";
        P: TestPage "EB LD";
    begin
        Line.Fill();
        Commit();
        P.OpenEdit();
        P.Filter.SetFilter(EC, ' | Released');
        Check(P.Filter.GetFilter(EC), '');
        Check(WalkLD(P), '1,2,3,4,5,6,7,8');
        P.Close();
    end;

    // '=Released|'
    [Test]
    procedure LD_EC_18()
    var
        Line: Record "EB Line";
        P: TestPage "EB LD";
    begin
        Line.Fill();
        Commit();
        P.OpenEdit();
        P.Filter.SetFilter(EC, '=Released|');
        Check(P.Filter.GetFilter(EC), '');
        Check(WalkLD(P), '1,5');
        P.Close();
    end;

    // '''''|Released'
    [Test]
    procedure LD_EC_19()
    var
        Line: Record "EB Line";
        P: TestPage "EB LD";
    begin
        Line.Fill();
        Commit();
        P.OpenEdit();
        P.Filter.SetFilter(EC, '''''|Released');
        Check(P.Filter.GetFilter(EC), 'Released');
        Check(WalkLD(P), '3,7');
        P.Close();
    end;

    [Test]
    procedure Hist_EqCaption()
    var
        P: TestPage "EB Hist";
        Got: Text;
    begin
        P.OpenEdit();
        P.FillAction.Invoke();
        if P.First() then;
        P.Filter.SetFilter(IsHist, '=0');
        P.Filter.SetFilter(EB, '=Open');
        Got += '[' + P.Filter.GetFilter(EB) + ']';
        Check(Got, '[]');
        P.Close();
    end;

    [Test]
    procedure Hist_NeCaption()
    var
        P: TestPage "EB Hist";
        Got: Text;
    begin
        P.OpenEdit();
        P.FillAction.Invoke();
        if P.First() then;
        P.Filter.SetFilter(IsHist, '=0');
        P.Filter.SetFilter(EB, '<>Open');
        Got += '[' + P.Filter.GetFilter(EB) + ']';
        Check(Got, '[<>1]');
        P.Close();
    end;

    [Test]
    procedure Hist_Caption()
    var
        P: TestPage "EB Hist";
        Got: Text;
    begin
        P.OpenEdit();
        P.FillAction.Invoke();
        if P.First() then;
        P.Filter.SetFilter(IsHist, '=0');
        P.Filter.SetFilter(EB, 'Open');
        Got += '[' + P.Filter.GetFilter(EB) + ']';
        Check(Got, '[Open]');
        P.Close();
    end;

    [Test]
    procedure Hist_NeBlank()
    var
        P: TestPage "EB Hist";
        Got: Text;
    begin
        P.OpenEdit();
        P.FillAction.Invoke();
        if P.First() then;
        P.Filter.SetFilter(IsHist, '=0');
        P.Filter.SetFilter(EB, '<>''''');
        Got += '[' + P.Filter.GetFilter(EB) + ']';
        Check(Got, '[<>0]');
        P.Close();
    end;

    [Test]
    procedure Hist_EqNeCaption()
    var
        P: TestPage "EB Hist";
        Got: Text;
    begin
        P.OpenEdit();
        P.FillAction.Invoke();
        if P.First() then;
        P.Filter.SetFilter(IsHist, '=0');
        P.Filter.SetFilter(EB, '=Open');
        Got += '[' + P.Filter.GetFilter(EB) + ']';
        P.Filter.SetFilter(EB, '<>Open');
        Got += '[' + P.Filter.GetFilter(EB) + ']';
        P.Filter.SetFilter(EB, 'Open');
        Got += '[' + P.Filter.GetFilter(EB) + ']';
        Check(Got, '[][<>1][1]');
        P.Close();
    end;

    local procedure WalkWT(var P: TestPage "EB WT") Ids: Text
    begin
        if P.First() then
            repeat
                if P.IdCtl.AsInteger() <> 0 then begin
                    if Ids <> '' then
                        Ids += ',';
                    Ids += P.IdCtl.Value();
                end;
            until not P.Next();
    end;

    local procedure WalkLD(var P: TestPage "EB LD") Ids: Text
    begin
        if P.First() then
            repeat
                if P.IdCtl.AsInteger() <> 0 then begin
                    if Ids <> '' then
                        Ids += ',';
                    Ids += P.IdCtl.Value();
                end;
            until not P.Next();
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('Expected <%1>, got <%2>', Expected, Actual);
    end;
}

// Cells that main answers: a codeunit of their own, so that no refused test of main runs before them.
codeunit 50162 "EB Main Tests"
{
    Subtype = Test;

    // ''
    [Test]
    procedure LD_EB_01()
    var
        Line: Record "EB Line";
        P: TestPage "EB LD";
    begin
        Line.Fill();
        Commit();
        P.OpenEdit();
        P.Filter.SetFilter(EB, '');
        Check(P.Filter.GetFilter(EB), '');
        Check(WalkLD(P), '1,2,3,4,5,6,7,8');
        P.Close();
    end;

    // '<>Released'
    [Test]
    procedure LD_EB_07()
    var
        Line: Record "EB Line";
        P: TestPage "EB LD";
    begin
        Line.Fill();
        Commit();
        P.OpenEdit();
        P.Filter.SetFilter(EB, '<>Released');
        Check(P.Filter.GetFilter(EB), '<>2');
        Check(WalkLD(P), '1,2,4,5,6,8');
        P.Close();
    end;

    // '<>'''''
    [Test]
    procedure LD_EB_09()
    var
        Line: Record "EB Line";
        P: TestPage "EB LD";
    begin
        Line.Fill();
        Commit();
        P.OpenEdit();
        P.Filter.SetFilter(EB, '<>''''');
        Check(P.Filter.GetFilter(EB), '<>0');
        Check(WalkLD(P), '2,3,4,6,7,8');
        P.Close();
    end;

    // ''
    [Test]
    procedure LD_EC_10()
    var
        Line: Record "EB Line";
        P: TestPage "EB LD";
    begin
        Line.Fill();
        Commit();
        P.OpenEdit();
        P.Filter.SetFilter(EC, '');
        Check(P.Filter.GetFilter(EC), '');
        Check(WalkLD(P), '1,2,3,4,5,6,7,8');
        P.Close();
    end;

    // ' '
    [Test]
    procedure LD_EC_11()
    var
        Line: Record "EB Line";
        P: TestPage "EB LD";
    begin
        Line.Fill();
        Commit();
        P.OpenEdit();
        P.Filter.SetFilter(EC, ' ');
        Check(P.Filter.GetFilter(EC), '');
        Check(WalkLD(P), '1,2,3,4,5,6,7,8');
        P.Close();
    end;

    // '<>Released'
    [Test]
    procedure LD_EC_20()
    var
        Line: Record "EB Line";
        P: TestPage "EB LD";
    begin
        Line.Fill();
        Commit();
        P.OpenEdit();
        P.Filter.SetFilter(EC, '<>Released');
        Check(P.Filter.GetFilter(EC), '<>2');
        Check(WalkLD(P), '1,2,4,5,6,8');
        P.Close();
    end;

    // '<>Released'
    [Test]
    procedure WT_EB_07()
    var
        P: TestPage "EB WT";
    begin
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(EB, '<>Released');
        Check(P.Filter.GetFilter(EB), '<>2');
        Check(WalkWT(P), '1,2,4,5,6,8');
        P.Close();
    end;

    // '<>'''''
    [Test]
    procedure WT_EB_09()
    var
        P: TestPage "EB WT";
    begin
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(EB, '<>''''');
        Check(P.Filter.GetFilter(EB), '<>0');
        Check(WalkWT(P), '2,3,4,6,7,8');
        P.Close();
    end;

    // ''
    [Test]
    procedure WT_EC_10()
    var
        P: TestPage "EB WT";
    begin
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(EC, '');
        Check(P.Filter.GetFilter(EC), '');
        Check(WalkWT(P), '1,2,3,4,5,6,7,8');
        P.Close();
    end;

    // ' '
    [Test]
    procedure WT_EC_11()
    var
        P: TestPage "EB WT";
    begin
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(EC, ' ');
        Check(P.Filter.GetFilter(EC), '');
        Check(WalkWT(P), '1,2,3,4,5,6,7,8');
        P.Close();
    end;

    // '<>Released'
    [Test]
    procedure WT_EC_20()
    var
        P: TestPage "EB WT";
    begin
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(EC, '<>Released');
        Check(P.Filter.GetFilter(EC), '<>2');
        Check(WalkWT(P), '1,2,4,5,6,8');
        P.Close();
    end;

    local procedure WalkWT(var P: TestPage "EB WT") Ids: Text
    begin
        if P.First() then
            repeat
                if P.IdCtl.AsInteger() <> 0 then begin
                    if Ids <> '' then
                        Ids += ',';
                    Ids += P.IdCtl.Value();
                end;
            until not P.Next();
    end;

    local procedure WalkLD(var P: TestPage "EB LD") Ids: Text
    begin
        if P.First() then
            repeat
                if P.IdCtl.AsInteger() <> 0 then begin
                    if Ids <> '' then
                        Ids += ',';
                    Ids += P.IdCtl.Value();
                end;
            until not P.Next();
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('Expected <%1>, got <%2>', Expected, Actual);
    end;
}

codeunit 50161 "EB Eq Tests"
{
    Subtype = Test;

    var
        Fill: Codeunit "EA Fill";

    [Test]
    procedure WT_Eq0()
    var
        P: TestPage "EA WT";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, '=Quote');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure WT_Eq1()
    var
        P: TestPage "EA WT";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, '=Blanket Order');
        Check(P.Filter.GetFilter(DocType), '');
        Check(Walk(P), '1,2,3,4,5,6');
        P.Close();
    end;

    [Test]
    procedure WT_Eq2()
    var
        P: TestPage "EA WT";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, '=Quote|Order');
        Check(P.Filter.GetFilter(DocType), 'Order');
        Check(Walk(P), '2,6');
        P.Close();
    end;

    local procedure Walk(var P: TestPage "EA WT") Ids: Text
    begin
        if P.First() then
            repeat
                if P.IdCtl.AsInteger() <> 0 then begin
                    if Ids <> '' then
                        Ids += ',';
                    Ids += P.IdCtl.Value();
                end;
            until not P.Next();
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('Expected <%1>, got <%2>', Expected, Actual);
    end;
}
