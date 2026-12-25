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

// MarkedOnly on since OnOpenPage, and an action that saves: the client holds no marked view of an action, so main's answer.
table 64772 "NB SM Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Txt; Text[30]) { }
    }
    keys
    {
        key(PK; Id) { }
    }
}

page 64773 "NB SM Open"
{
    PageType = List;
    SourceTable = "NB SM Row";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { }
                field(Txt; Rec.Txt) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Save)
            {
                trigger OnAction()
                var
                    Other: Record "NB SM Row";
                begin
                    CurrPage.SaveRecord();
                end;
            }
            action(SaveAssign)
            {
                trigger OnAction()
                var
                    Other: Record "NB SM Row";
                begin
                    CurrPage.SaveRecord(); Rec.Txt := 'x';
                end;
            }
            action(UpdateAssign)
            {
                trigger OnAction()
                var
                    Other: Record "NB SM Row";
                begin
                    CurrPage.Update(true); Rec.Txt := 'x';
                end;
            }
            action(SaveDelete)
            {
                trigger OnAction()
                var
                    Other: Record "NB SM Row";
                begin
                    CurrPage.SaveRecord(); Other.Get(Rec.Id); Other.Delete();
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        i: Integer;
    begin
        for i := 1 to 3 do begin
            Rec.Get(2 * i);
            Rec.Mark(true);
        end;
        Rec.MarkedOnly(true);
        Rec.FindFirst();
    end;

    trigger OnAfterGetRecord()
    begin
    end;
}

page 64774 "NB SM Bare"
{
    PageType = List;
    SourceTable = "NB SM Row";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { }
                field(Txt; Rec.Txt) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(SaveDelete)
            {
                trigger OnAction()
                var
                    Other: Record "NB SM Row";
                begin
                    Rec.MarkedOnly(true); CurrPage.SaveRecord(); Other.Get(Rec.Id); Other.Delete();
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        i: Integer;
    begin
        for i := 1 to 3 do begin
            Rec.Get(2 * i);
            Rec.Mark(true);
        end;
        Rec.FindFirst();
    end;
}

codeunit 64775 "NB SM open Save First"
{
    Subtype = Test;

    [Test]
    procedure MarkedSave_open_Save_First()
    var
        R: Record "NB SM Row";
        P: TestPage "NB SM Open";
        i: Integer;
    begin
        R.DeleteAll();
        for i := 1 to 6 do begin
            R.Id := i;
            R.Txt := 't' + Format(i);
            R.Insert();
        end;
        P.OpenEdit();
        P.Save.Invoke();
        P.First();
        Error('%1 %2', P.Id.Value(), P.Txt.Value());
    end;
}

codeunit 64776 "NB SM open Save Next"
{
    Subtype = Test;

    [Test]
    procedure MarkedSave_open_Save_Next()
    var
        R: Record "NB SM Row";
        P: TestPage "NB SM Open";
        i: Integer;
    begin
        R.DeleteAll();
        for i := 1 to 6 do begin
            R.Id := i;
            R.Txt := 't' + Format(i);
            R.Insert();
        end;
        P.OpenEdit();
        P.Save.Invoke();
        Error('%1 %2 %3', P.Next(), P.Id.Value(), P.Txt.Value());
    end;
}

codeunit 64777 "NB SM open Save Filter"
{
    Subtype = Test;

    [Test]
    procedure MarkedSave_open_Save_Filter()
    var
        R: Record "NB SM Row";
        P: TestPage "NB SM Open";
        i: Integer;
    begin
        R.DeleteAll();
        for i := 1 to 6 do begin
            R.Id := i;
            R.Txt := 't' + Format(i);
            R.Insert();
        end;
        P.OpenEdit();
        P.Save.Invoke();
        P.Filter.SetFilter(Id, '4');
        Error('%1 %2', P.Id.Value(), P.Txt.Value());
    end;
}

codeunit 64778 "NB SM open Save GoToRecord"
{
    Subtype = Test;

    [Test]
    procedure MarkedSave_open_Save_GoToRecord()
    var
        R: Record "NB SM Row";
        P: TestPage "NB SM Open";
        i: Integer;
    begin
        R.DeleteAll();
        for i := 1 to 6 do begin
            R.Id := i;
            R.Txt := 't' + Format(i);
            R.Insert();
        end;
        P.OpenEdit();
        P.Save.Invoke();
        R.Get(4);
        P.GoToRecord(R);
        Error('%1 %2', P.Id.Value(), P.Txt.Value());
    end;
}

codeunit 64779 "NB SM open SaveAssign First"
{
    Subtype = Test;

    [Test]
    procedure MarkedSave_open_SaveAssign_First()
    var
        R: Record "NB SM Row";
        P: TestPage "NB SM Open";
        i: Integer;
    begin
        R.DeleteAll();
        for i := 1 to 6 do begin
            R.Id := i;
            R.Txt := 't' + Format(i);
            R.Insert();
        end;
        P.OpenEdit();
        P.SaveAssign.Invoke();
        P.First();
        Error('%1 %2', P.Id.Value(), P.Txt.Value());
    end;
}

codeunit 64780 "NB SM open SaveAssign Next"
{
    Subtype = Test;

    [Test]
    procedure MarkedSave_open_SaveAssign_Next()
    var
        R: Record "NB SM Row";
        P: TestPage "NB SM Open";
        i: Integer;
    begin
        R.DeleteAll();
        for i := 1 to 6 do begin
            R.Id := i;
            R.Txt := 't' + Format(i);
            R.Insert();
        end;
        P.OpenEdit();
        P.SaveAssign.Invoke();
        Error('%1 %2 %3', P.Next(), P.Id.Value(), P.Txt.Value());
    end;
}

codeunit 64781 "NB SM open SaveAssign Filter"
{
    Subtype = Test;

    [Test]
    procedure MarkedSave_open_SaveAssign_Filter()
    var
        R: Record "NB SM Row";
        P: TestPage "NB SM Open";
        i: Integer;
    begin
        R.DeleteAll();
        for i := 1 to 6 do begin
            R.Id := i;
            R.Txt := 't' + Format(i);
            R.Insert();
        end;
        P.OpenEdit();
        P.SaveAssign.Invoke();
        P.Filter.SetFilter(Id, '4');
        Error('%1 %2', P.Id.Value(), P.Txt.Value());
    end;
}

codeunit 64782 "NB SM open SaveAssign GoToRecord"
{
    Subtype = Test;

    [Test]
    procedure MarkedSave_open_SaveAssign_GoToRecord()
    var
        R: Record "NB SM Row";
        P: TestPage "NB SM Open";
        i: Integer;
    begin
        R.DeleteAll();
        for i := 1 to 6 do begin
            R.Id := i;
            R.Txt := 't' + Format(i);
            R.Insert();
        end;
        P.OpenEdit();
        P.SaveAssign.Invoke();
        R.Get(4);
        P.GoToRecord(R);
        Error('%1 %2', P.Id.Value(), P.Txt.Value());
    end;
}

codeunit 64783 "NB SM open UpdateAssign First"
{
    Subtype = Test;

    [Test]
    procedure MarkedSave_open_UpdateAssign_First()
    var
        R: Record "NB SM Row";
        P: TestPage "NB SM Open";
        i: Integer;
    begin
        R.DeleteAll();
        for i := 1 to 6 do begin
            R.Id := i;
            R.Txt := 't' + Format(i);
            R.Insert();
        end;
        P.OpenEdit();
        P.UpdateAssign.Invoke();
        P.First();
        Error('%1 %2', P.Id.Value(), P.Txt.Value());
    end;
}

codeunit 64784 "NB SM open UpdateAssign Next"
{
    Subtype = Test;

    [Test]
    procedure MarkedSave_open_UpdateAssign_Next()
    var
        R: Record "NB SM Row";
        P: TestPage "NB SM Open";
        i: Integer;
    begin
        R.DeleteAll();
        for i := 1 to 6 do begin
            R.Id := i;
            R.Txt := 't' + Format(i);
            R.Insert();
        end;
        P.OpenEdit();
        P.UpdateAssign.Invoke();
        Error('%1 %2 %3', P.Next(), P.Id.Value(), P.Txt.Value());
    end;
}

codeunit 64785 "NB SM open UpdateAssign Filter"
{
    Subtype = Test;

    [Test]
    procedure MarkedSave_open_UpdateAssign_Filter()
    var
        R: Record "NB SM Row";
        P: TestPage "NB SM Open";
        i: Integer;
    begin
        R.DeleteAll();
        for i := 1 to 6 do begin
            R.Id := i;
            R.Txt := 't' + Format(i);
            R.Insert();
        end;
        P.OpenEdit();
        P.UpdateAssign.Invoke();
        P.Filter.SetFilter(Id, '4');
        Error('%1 %2', P.Id.Value(), P.Txt.Value());
    end;
}

codeunit 64786 "NB SM open UpdateAssign GoToRecord"
{
    Subtype = Test;

    [Test]
    procedure MarkedSave_open_UpdateAssign_GoToRecord()
    var
        R: Record "NB SM Row";
        P: TestPage "NB SM Open";
        i: Integer;
    begin
        R.DeleteAll();
        for i := 1 to 6 do begin
            R.Id := i;
            R.Txt := 't' + Format(i);
            R.Insert();
        end;
        P.OpenEdit();
        P.UpdateAssign.Invoke();
        R.Get(4);
        P.GoToRecord(R);
        Error('%1 %2', P.Id.Value(), P.Txt.Value());
    end;
}

codeunit 64787 "NB SM open SaveDelete First"
{
    Subtype = Test;

    [Test]
    procedure MarkedSave_open_SaveDelete_First()
    var
        R: Record "NB SM Row";
        P: TestPage "NB SM Open";
        i: Integer;
    begin
        R.DeleteAll();
        for i := 1 to 6 do begin
            R.Id := i;
            R.Txt := 't' + Format(i);
            R.Insert();
        end;
        P.OpenEdit();
        P.SaveDelete.Invoke();
        P.First();
        Error('%1 %2', P.Id.Value(), P.Txt.Value());
    end;
}

codeunit 64788 "NB SM open SaveDelete Next"
{
    Subtype = Test;

    [Test]
    procedure MarkedSave_open_SaveDelete_Next()
    var
        R: Record "NB SM Row";
        P: TestPage "NB SM Open";
        i: Integer;
    begin
        R.DeleteAll();
        for i := 1 to 6 do begin
            R.Id := i;
            R.Txt := 't' + Format(i);
            R.Insert();
        end;
        P.OpenEdit();
        P.SaveDelete.Invoke();
        Error('%1 %2 %3', P.Next(), P.Id.Value(), P.Txt.Value());
    end;
}

codeunit 64789 "NB SM open SaveDelete Filter"
{
    Subtype = Test;

    [Test]
    procedure MarkedSave_open_SaveDelete_Filter()
    var
        R: Record "NB SM Row";
        P: TestPage "NB SM Open";
        i: Integer;
    begin
        R.DeleteAll();
        for i := 1 to 6 do begin
            R.Id := i;
            R.Txt := 't' + Format(i);
            R.Insert();
        end;
        P.OpenEdit();
        P.SaveDelete.Invoke();
        P.Filter.SetFilter(Id, '4');
        Error('%1 %2', P.Id.Value(), P.Txt.Value());
    end;
}

codeunit 64790 "NB SM open SaveDelete GoToRecord"
{
    Subtype = Test;

    [Test]
    procedure MarkedSave_open_SaveDelete_GoToRecord()
    var
        R: Record "NB SM Row";
        P: TestPage "NB SM Open";
        i: Integer;
    begin
        R.DeleteAll();
        for i := 1 to 6 do begin
            R.Id := i;
            R.Txt := 't' + Format(i);
            R.Insert();
        end;
        P.OpenEdit();
        P.SaveDelete.Invoke();
        R.Get(4);
        P.GoToRecord(R);
        Error('%1 %2', P.Id.Value(), P.Txt.Value());
    end;
}

codeunit 64791 "NB SM bare SaveDelete First"
{
    Subtype = Test;

    [Test]
    procedure MarkedSave_bare_SaveDelete_First()
    var
        R: Record "NB SM Row";
        P: TestPage "NB SM Bare";
        i: Integer;
    begin
        R.DeleteAll();
        for i := 1 to 6 do begin
            R.Id := i;
            R.Txt := 't' + Format(i);
            R.Insert();
        end;
        P.OpenEdit();
        P.SaveDelete.Invoke();
        P.First();
        Error('%1 %2', P.Id.Value(), P.Txt.Value());
    end;
}

codeunit 64792 "NB SM bare SaveDelete Next"
{
    Subtype = Test;

    [Test]
    procedure MarkedSave_bare_SaveDelete_Next()
    var
        R: Record "NB SM Row";
        P: TestPage "NB SM Bare";
        i: Integer;
    begin
        R.DeleteAll();
        for i := 1 to 6 do begin
            R.Id := i;
            R.Txt := 't' + Format(i);
            R.Insert();
        end;
        P.OpenEdit();
        P.SaveDelete.Invoke();
        Error('%1 %2 %3', P.Next(), P.Id.Value(), P.Txt.Value());
    end;
}

codeunit 64793 "NB SM bare SaveDelete Filter"
{
    Subtype = Test;

    [Test]
    procedure MarkedSave_bare_SaveDelete_Filter()
    var
        R: Record "NB SM Row";
        P: TestPage "NB SM Bare";
        i: Integer;
    begin
        R.DeleteAll();
        for i := 1 to 6 do begin
            R.Id := i;
            R.Txt := 't' + Format(i);
            R.Insert();
        end;
        P.OpenEdit();
        P.SaveDelete.Invoke();
        P.Filter.SetFilter(Id, '4');
        Error('%1 %2', P.Id.Value(), P.Txt.Value());
    end;
}

codeunit 64794 "NB SM bare SaveDelete GoToRecord"
{
    Subtype = Test;

    [Test]
    procedure MarkedSave_bare_SaveDelete_GoToRecord()
    var
        R: Record "NB SM Row";
        P: TestPage "NB SM Bare";
        i: Integer;
    begin
        R.DeleteAll();
        for i := 1 to 6 do begin
            R.Id := i;
            R.Txt := 't' + Format(i);
            R.Insert();
        end;
        P.OpenEdit();
        P.SaveDelete.Invoke();
        R.Get(4);
        P.GoToRecord(R);
        Error('%1 %2', P.Id.Value(), P.Txt.Value());
    end;
}
