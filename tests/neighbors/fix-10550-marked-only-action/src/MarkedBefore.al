// MarkedOnly was on before the action (OnOpenPage, OnDrillDown or OnValidate turned it on) and the client holds no marked
// view of the action's own: main's result, without the flag of marked-only-action-rows.

page 64760 "NB Open Marked"
{
    PageType = List;
    SourceTable = Integer;
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Number; Rec.Number)
                {
                    Editable = false;
                }
                field(Turn; Turn)
                {
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Nop)
            {
                trigger OnAction()
                begin
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        i: Integer;
    begin
        for i := 1 to 5 do begin
            Rec.Number := i;
            Rec.Insert(false);
            if i in [2, 4] then
                Rec.Mark(true);
        end;
        Rec.MarkedOnly(true);
        Rec.FindFirst();
    end;

    trigger OnAfterGetRecord()
    begin
        Seen += 1;
    end;

    var
        Turn: Boolean;
        Seen: Integer;
}

page 64761 "NB Drill Marked"
{
    PageType = List;
    SourceTable = Integer;
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Number; Rec.Number)
                {
                    Editable = false;
                    trigger OnDrillDown()
                    begin
                        Rec.MarkedOnly(true);
                    end;
                }
                field(Turn; Turn)
                {
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Nop)
            {
                trigger OnAction()
                begin
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        i: Integer;
    begin
        for i := 1 to 5 do begin
            Rec.Number := i;
            Rec.Insert(false);
            if i in [2, 4] then
                Rec.Mark(true);
        end;
        Rec.FindFirst();
    end;

    trigger OnAfterGetRecord()
    begin
        Seen += 1;
    end;

    var
        Turn: Boolean;
        Seen: Integer;
}

page 64762 "NB Val Marked"
{
    PageType = List;
    SourceTable = Integer;
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Number; Rec.Number)
                {
                    Editable = false;
                }
                field(Turn; Turn)
                {
                    trigger OnValidate()
                    begin
                        Rec.MarkedOnly(true);
                    end;
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Nop)
            {
                trigger OnAction()
                begin
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        i: Integer;
    begin
        for i := 1 to 5 do begin
            Rec.Number := i;
            Rec.Insert(false);
            if i in [2, 4] then
                Rec.Mark(true);
        end;
        Rec.FindFirst();
    end;

    trigger OnAfterGetRecord()
    begin
        Seen += 1;
    end;

    var
        Turn: Boolean;
        Seen: Integer;
}

codeunit 64763 "NB Before open First"
{
    Subtype = Test;

    [Test]
    procedure MarkedBefore_open_Action_First()
    var
        P: TestPage "NB Open Marked";
    begin
        P.OpenView();
        P.Nop.Invoke();
        P.First();
        Error(P.Number.Value());
    end;
}

codeunit 64764 "NB Before open Next"
{
    Subtype = Test;

    [Test]
    procedure MarkedBefore_open_Action_Next()
    var
        P: TestPage "NB Open Marked";
    begin
        P.OpenView();
        P.Nop.Invoke();
        P.First();
        Error('%1 %2', P.Next(), P.Number.Value());
    end;
}

codeunit 64765 "NB Before open Filter"
{
    Subtype = Test;

    [Test]
    procedure MarkedBefore_open_Action_Filter()
    var
        P: TestPage "NB Open Marked";
    begin
        P.OpenView();
        P.Nop.Invoke();
        P.Filter.SetFilter(Number, '4');
        Error(P.Number.Value());
    end;
}

codeunit 64766 "NB Before drill First"
{
    Subtype = Test;

    [Test]
    procedure MarkedBefore_drill_Action_First()
    var
        P: TestPage "NB Drill Marked";
    begin
        P.OpenView();
        P.Number.Drilldown();
        P.Nop.Invoke();
        P.First();
        Error(P.Number.Value());
    end;
}

codeunit 64767 "NB Before drill Next"
{
    Subtype = Test;

    [Test]
    procedure MarkedBefore_drill_Action_Next()
    var
        P: TestPage "NB Drill Marked";
    begin
        P.OpenView();
        P.Number.Drilldown();
        P.Nop.Invoke();
        P.First();
        Error('%1 %2', P.Next(), P.Number.Value());
    end;
}

codeunit 64768 "NB Before drill Filter"
{
    Subtype = Test;

    [Test]
    procedure MarkedBefore_drill_Action_Filter()
    var
        P: TestPage "NB Drill Marked";
    begin
        P.OpenView();
        P.Number.Drilldown();
        P.Nop.Invoke();
        P.Filter.SetFilter(Number, '4');
        Error(P.Number.Value());
    end;
}

codeunit 64769 "NB Before val First"
{
    Subtype = Test;

    [Test]
    procedure MarkedBefore_val_Action_First()
    var
        P: TestPage "NB Val Marked";
    begin
        P.OpenView();
        P.Turn.SetValue(true);
        P.Nop.Invoke();
        P.First();
        Error(P.Number.Value());
    end;
}

codeunit 64770 "NB Before val Next"
{
    Subtype = Test;

    [Test]
    procedure MarkedBefore_val_Action_Next()
    var
        P: TestPage "NB Val Marked";
    begin
        P.OpenView();
        P.Turn.SetValue(true);
        P.Nop.Invoke();
        P.First();
        Error('%1 %2', P.Next(), P.Number.Value());
    end;
}

codeunit 64771 "NB Before val Filter"
{
    Subtype = Test;

    [Test]
    procedure MarkedBefore_val_Action_Filter()
    var
        P: TestPage "NB Val Marked";
    begin
        P.OpenView();
        P.Turn.SetValue(true);
        P.Nop.Invoke();
        P.Filter.SetFilter(Number, '4');
        Error(P.Number.Value());
    end;
}
