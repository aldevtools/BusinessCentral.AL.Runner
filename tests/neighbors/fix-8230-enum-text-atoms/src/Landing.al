// A text with '=' after a filter of the test on a Worksheet over a database table (corpus PR 2713 Replace_DW_*), and the calls of
// OnFindRecord and OnNextRecord after SetFilter on a temporary Worksheet without record triggers (corpus PR 2713 Landing_*).
page 50180 "EL WD"
{
    PageType = Worksheet;
    SourceTable = "ES Line";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(DocTypeCtl; Rec.DocType) { ApplicationArea = All; }
            }
        }
    }
}

page 50181 "EL Find None"
{
    PageType = Worksheet;
    SourceTable = "ES Line";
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
                field(DocTypeCtl; Rec.DocType) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Fill)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    I: Integer;
                begin
                    for I := 1 to 6 do begin
                        Rec.Init();
                        Rec.Id := I;
                        Rec.DocType := "EA Doc".FromInteger((I - 1) mod 4);
                        Rec.Insert();
                    end;
                    Rec.FindFirst();
                    CurrPage.Update(false);
                end;
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "EL Log";
    begin
        Log.Add('F' + Which);
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer) Moved: Integer
    var
        Log: Codeunit "EL Log";
    begin
        Moved := Rec.Next(Steps);
        Log.Add('N' + Format(Steps) + '>' + Format(Moved));
    end;
}

page 50182 "EL Find Curr"
{
    PageType = Worksheet;
    SourceTable = "ES Line";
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
                field(DocTypeCtl; Rec.DocType) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Fill)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    I: Integer;
                begin
                    for I := 1 to 6 do begin
                        Rec.Init();
                        Rec.Id := I;
                        Rec.DocType := "EA Doc".FromInteger((I - 1) mod 4);
                        Rec.Insert();
                    end;
                    Rec.FindFirst();
                    CurrPage.Update(false);
                end;
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "EL Log";
    begin
        Log.Add('F' + Which);
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer) Moved: Integer
    var
        Log: Codeunit "EL Log";
    begin
        Moved := Rec.Next(Steps);
        Log.Add('N' + Format(Steps) + '>' + Format(Moved));
    end;
    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "EL Log";
    begin
        Log.Add('C' + Format(Rec.Id));
    end;
}

page 50183 "EL Find Where"
{
    PageType = Worksheet;
    SourceTable = "ES Line";
    SourceTableTemporary = true;
    SourceTableView = where(Id = filter(<> 0));
    InsertAllowed = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(DocTypeCtl; Rec.DocType) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Fill)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    I: Integer;
                begin
                    for I := 1 to 6 do begin
                        Rec.Init();
                        Rec.Id := I;
                        Rec.DocType := "EA Doc".FromInteger((I - 1) mod 4);
                        Rec.Insert();
                    end;
                    Rec.FindFirst();
                    CurrPage.Update(false);
                end;
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "EL Log";
    begin
        Log.Add('F' + Which);
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer) Moved: Integer
    var
        Log: Codeunit "EL Log";
    begin
        Moved := Rec.Next(Steps);
        Log.Add('N' + Format(Steps) + '>' + Format(Moved));
    end;
}

codeunit 50180 "EL Log"
{
    SingleInstance = true;

    var
        Entries: Text;

    procedure Add(T: Text)
    begin
        Entries += T + ';';
    end;

    procedure Take() R: Text
    begin
        R := Entries;
        Entries := '';
    end;
}

codeunit 50181 "EA Landing Tests"
{
    Subtype = Test;

    [Test]
    procedure L01_DW_Edit_NeThenEq()
    var
        P: TestPage "EL WD";
    begin
        Fill();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, '<>Order');
        P.Filter.SetFilter(DocType, '=Order');
        Check(P.Filter.GetFilter(DocType) + ' ' + P.IdCtl.Value(), '<>1 1');
        P.Close();
    end;

    [Test]
    procedure L02_DW_View_NeThenEq()
    var
        P: TestPage "EL WD";
    begin
        Fill();
        P.OpenView();
        P.Filter.SetFilter(DocType, '<>Order');
        P.Filter.SetFilter(DocType, '=Order');
        Check(P.Filter.GetFilter(DocType) + ' ' + P.IdCtl.Value(), '<>1 1');
        P.Close();
    end;

    [Test]
    procedure L03_DW_Edit_ValueThenEq()
    var
        P: TestPage "EL WD";
    begin
        Fill();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, 'Order');
        P.Filter.SetFilter(DocType, '=Order');
        Check(P.Filter.GetFilter(DocType) + ' ' + P.IdCtl.Value(), 'Order 2');
        P.Close();
    end;

    [Test]
    procedure L04_DW_View_ValueThenEq()
    var
        P: TestPage "EL WD";
    begin
        Fill();
        P.OpenView();
        P.Filter.SetFilter(DocType, 'Order');
        P.Filter.SetFilter(DocType, '=Order');
        Check(P.Filter.GetFilter(DocType) + ' ' + P.IdCtl.Value(), 'Order 2');
        P.Close();
    end;

    [Test]
    procedure L05_DW_View_ValueThenOtherEq()
    var
        P: TestPage "EL WD";
    begin
        Fill();
        P.OpenView();
        P.Filter.SetFilter(DocType, 'Order');
        P.Filter.SetFilter(DocType, '=Quote');
        Check(P.Filter.GetFilter(DocType) + ' ' + P.IdCtl.Value(), 'Order 2');
        P.Close();
    end;

    [Test]
    procedure L06_DW_View_ValueThenEqOrdinal()
    var
        P: TestPage "EL WD";
    begin
        Fill();
        P.OpenView();
        P.Filter.SetFilter(DocType, 'Order');
        P.Filter.SetFilter(DocType, '=1');
        Check(P.Filter.GetFilter(DocType) + ' ' + P.IdCtl.Value(), 'Order 2');
        P.Close();
    end;

    [Test]
    procedure L07_None_Edit_Range()
    var
        P: TestPage "EL Find None";
        Log: Codeunit "EL Log";
    begin
        P.OpenEdit();
        P.Fill.Invoke();
        P.GoToKey(3);
        Log.Take();
        P.Filter.SetFilter(Id, '2..5');
        Check(Log.Take() + ' at ' + P.IdCtl.Value(), 'F-;N1>1;N1>1;N1>1;N1>0; at 2');
        P.Close();
    end;

    [Test]
    procedure L08_None_View_Range()
    var
        P: TestPage "EL Find None";
        Log: Codeunit "EL Log";
    begin
        P.OpenView();
        P.Fill.Invoke();
        P.GoToKey(3);
        Log.Take();
        P.Filter.SetFilter(Id, '2..5');
        Check(Log.Take() + ' at ' + P.IdCtl.Value(), 'F-;N1>1;N1>1;N1>1;N1>0; at 2');
        P.Close();
    end;

    [Test]
    procedure L09_None_Edit_One()
    var
        P: TestPage "EL Find None";
        Log: Codeunit "EL Log";
    begin
        P.OpenEdit();
        P.Fill.Invoke();
        P.GoToKey(3);
        Log.Take();
        P.Filter.SetFilter(Id, '5');
        Check(Log.Take() + ' at ' + P.IdCtl.Value(), 'F-;N1>0; at 5');
        P.Close();
    end;

    [Test]
    procedure L10_Curr_Edit_Range()
    var
        P: TestPage "EL Find Curr";
        Log: Codeunit "EL Log";
    begin
        P.OpenEdit();
        P.Fill.Invoke();
        P.GoToKey(3);
        Log.Take();
        P.Filter.SetFilter(Id, '2..5');
        Check(Log.Take() + ' at ' + P.IdCtl.Value(), 'F-;N1>1;N1>1;N1>1;N1>0;F=;C2; at 2');
        P.Close();
    end;

    // The view has a WHERE part and the page no record trigger: Next() on the last row asks the page nothing, as on main.
    [Test]
    procedure L11_Where_View_NextOnLastRow()
    var
        P: TestPage "EL Find Where";
        Log: Codeunit "EL Log";
    begin
        P.OpenView();
        P.Fill.Invoke();
        P.Filter.SetFilter(Id, '2');
        Log.Take();
        Check(Format(P.Next()) + ' ' + Log.Take() + ' at ' + P.IdCtl.Value(), 'No  at 2');
        P.Close();
    end;

    local procedure Fill()
    var
        Line: Record "ES Line";
        I: Integer;
    begin
        Line.DeleteAll();
        for I := 1 to 6 do begin
            Line.Init();
            Line.Id := I;
            Line.DocType := "EA Doc".FromInteger((I - 1) mod 4);
            Line.Insert();
        end;
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('actual %1, expected %2', Actual, Expected);
    end;
}
