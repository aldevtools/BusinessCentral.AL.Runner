table 73100 "NB10913 Item"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[30]) { }
        field(3; Qty; Integer) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 73101 "NB10913 State"
{
    SingleInstance = true;
    var
        Target: Record "NB10913 Item";
        Mode: Integer;

    procedure Setup(NewMode: Integer)
    var
        Item: Record "NB10913 Item";
    begin
        Item.DeleteAll();
        Item.Id := 1; Item.Name := 'One'; Item.Qty := 10; Item.Insert();
        Item.Id := 2; Item.Name := 'Two'; Item.Qty := 20; Item.Insert();
        Item.Id := 3; Item.Name := 'Three'; Item.Qty := 30; Item.Insert();
        Mode := NewMode;
        Clear(Target);
    end;

    procedure Prepare()
    begin
        case Mode of
            1: // empty
                ;
            2: // assigned, not inserted
                begin
                    Target.Id := 99; Target.Name := 'BUF'; Target.Qty := 7;
                end;
            3: // row 3 by Get
                Target.Get(3);
            4: // row 3 by Get and marked
                begin
                    Target.Get(3);
                    Target.Mark(true);
                end;
            5: // filtered, empty buffer
                Target.SetRange(Qty, 30);
        end;
    end;

    procedure GetTarget(var Result: Record "NB10913 Item")
    begin
        Result.Copy(Target);
    end;

    procedure Keep(var Result: Record "NB10913 Item")
    begin
        Target.Copy(Result);
    end;

    procedure UseMode(): Integer
    begin
        exit(Mode);
    end;
}

page 73102 "NB10913 List"
{
    PageType = List;
    ApplicationArea = All;
    SourceTable = "NB10913 Item";
    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Sel)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Target: Record "NB10913 Item";
                    State: Codeunit "NB10913 State";
                begin
                    State.Prepare();
                    State.GetTarget(Target);
                    CurrPage.SetSelectionFilter(Target);
                    State.Keep(Target);
                end;
            }
        }
    }
}

codeunit 73103 "NB10913 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Run(Mode: Integer; var Target: Record "NB10913 Item")
    var
        State: Codeunit "NB10913 State";
        P: TestPage "NB10913 List";
    begin
        State.Setup(Mode);
        P.OpenView();
        P.GoToKey(2);
        P.Sel.Invoke();
        State.GetTarget(Target);
    end;

    local procedure Check(Expected: Variant; Actual: Variant; What: Text)
    begin
        if Format(Expected) <> Format(Actual) then
            Error('%1: expected %2, got %3', What, Expected, Actual);
    end;

    [Test]
    procedure Empty_FieldsStay()
    var
        T: Record "NB10913 Item";
    begin
        Run(1, T);
        Check(0, T.Id, 'id');
        Check('', T.Name, 'name');
        Check('Id: 2', T.GetFilters(), 'filters');
        Check(1, T.Count(), 'count');
    end;

    [Test]
    procedure Assigned_FieldsStay()
    var
        T: Record "NB10913 Item";
    begin
        Run(2, T);
        Check(99, T.Id, 'id');
        Check('BUF', T.Name, 'name');
        Check(7, T.Qty, 'qty');
        Check('Id: 2', T.GetFilters(), 'filters');
    end;

    [Test]
    procedure GetOtherRow_FieldsStay()
    var
        T: Record "NB10913 Item";
    begin
        Run(3, T);
        Check(3, T.Id, 'id');
        Check('Three', T.Name, 'name');
        Check('Id: 2', T.GetFilters(), 'filters');
        Check(false, T.Find('='), 'find =');
        Check(3, T.Id, 'id after find');
    end;

    [Test]
    procedure GetOtherRow_FindSetLoadsSelected()
    var
        T: Record "NB10913 Item";
    begin
        Run(3, T);
        Check(true, T.FindSet(), 'findset');
        Check(2, T.Id, 'id');
        Check('Two', T.Name, 'name');
    end;

    [Test]
    procedure MarkedOtherRow_MarkCleared()
    var
        T: Record "NB10913 Item";
    begin
        Run(4, T);
        Check(3, T.Id, 'id');
        Check(false, T.Mark(), 'mark');
    end;

    [Test]
    procedure FilteredEmpty_OldFilterGone()
    var
        T: Record "NB10913 Item";
    begin
        Run(5, T);
        Check(0, T.Id, 'id');
        Check('Id: 2', T.GetFilters(), 'filters');
    end;

    [Test]
    procedure Empty_FindSetLoadsSelected()
    var
        T: Record "NB10913 Item";
    begin
        Run(1, T);
        Check(true, T.FindSet(), 'findset');
        Check(20, T.Qty, 'qty');
        Check(true, T.Mark(), 'mark');
    end;

    [Test]
    procedure PlainRecord_FindEqual_OutsideFilter()
    var
        T: Record "NB10913 Item";
    begin
        T.Id := 3;
        T.Insert();
        T.Id := 2;
        T.Insert();
        T.Get(3);
        T.SetRange(Id, 2);
        Check(false, T.Find('='), 'find =');
    end;

    [Test]
    procedure PlainRecord_Marked_FindEqual_OutsideFilter()
    var
        T: Record "NB10913 Item";
        U: Record "NB10913 Item";
    begin
        T.Id := 3;
        T.Insert();
        T.Id := 2;
        T.Insert();
        T.Get(3);
        T.Reset();
        T.SetRange(Id, 2);
        T.MarkedOnly(false);
        T.ClearMarks();
        T.Id := 2;
        T.Mark(true);
        U.Copy(T);
        U.Get(3);
        Check(false, U.Find('='), 'find =');
    end;
}
