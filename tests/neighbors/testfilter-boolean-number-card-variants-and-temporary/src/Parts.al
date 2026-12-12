// The parts of the Card variants: HandedFilterCardLanding.al:1005 (corpus PR 2058 at c322d074) measures a ListPart linked by
// SubPageLink and nothing else. Every other part keeps main's row: main and the head must answer alike. The action is the
// SetRange body of the cells, started on row 3 (Flag false), which lands on 4 where a part is measured.
page 52050 "TF4 Card Part"
{
    PageType = CardPart;
    SourceTable = "TF4 Row";

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { }
        }
    }
}

page 52051 "TF4 Kids Trigger"
{
    PageType = ListPart;
    SourceTable = "TF4 Child";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(LabelCtl; Rec.Label) { }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
    end;
}

page 52052 "TF4 Link Card"
{
    PageType = Card;
    SourceTable = "TF4 Row";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(IdCtl; Rec.Id) { }
            }
            part(Kids; "TF4 Kids")
            {
                SubPageLink = RowId = field(Id);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(SetRangeOnly)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                end;
            }
        }
    }
}

page 52053 "TF4 No Link Card"
{
    PageType = Card;
    SourceTable = "TF4 Row";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(IdCtl; Rec.Id) { }
            }
            part(Kids; "TF4 Kids") { }
        }
    }

    actions
    {
        area(Processing)
        {
            action(SetRangeOnly)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                end;
            }
        }
    }
}

page 52054 "TF4 Card Part Card"
{
    PageType = Card;
    SourceTable = "TF4 Row";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(IdCtl; Rec.Id) { }
            }
            part(Other; "TF4 Card Part")
            {
                SubPageLink = Id = field(Id);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(SetRangeOnly)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                end;
            }
        }
    }
}

page 52055 "TF4 System Card"
{
    PageType = Card;
    SourceTable = "TF4 Row";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(IdCtl; Rec.Id) { }
            }
        }
        area(FactBoxes)
        {
            systempart(NotesPart; Notes) { }
        }
    }

    actions
    {
        area(Processing)
        {
            action(SetRangeOnly)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                end;
            }
        }
    }
}

page 52056 "TF4 Trigger Part Card"
{
    PageType = Card;
    SourceTable = "TF4 Row";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(IdCtl; Rec.Id) { }
            }
            part(Kids; "TF4 Kids Trigger")
            {
                SubPageLink = RowId = field(Id);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(SetRangeOnly)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                end;
            }
        }
    }
}

codeunit 52057 "TF4 Part Tests"
{
    Subtype = Test;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got %1, want %2', Got, Want);
    end;

    // Card_A1_WithPart :1005: a ListPart linked by SubPageLink lands on the next row that passes.
    [Test]
    procedure ListPartWithSubPageLink_SetRange_FromRow3()
    var
        R: Record "TF4 Row";
        C: TestPage "TF4 Link Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(3);
        C.SetRangeOnly.Invoke();
        Check(C.IdCtl.Value(), '4');
    end;

    [Test]
    procedure ListPartWithoutSubPageLink_SetRange_FromRow3()
    var
        R: Record "TF4 Row";
        C: TestPage "TF4 No Link Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(3);
        C.SetRangeOnly.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure CardPart_SetRange_FromRow3()
    var
        R: Record "TF4 Row";
        C: TestPage "TF4 Card Part Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(3);
        C.SetRangeOnly.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure SystemPart_SetRange_FromRow3()
    var
        R: Record "TF4 Row";
        C: TestPage "TF4 System Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(3);
        C.SetRangeOnly.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure ListPartWithTriggers_SetRange_FromRow3()
    var
        R: Record "TF4 Row";
        C: TestPage "TF4 Trigger Part Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(3);
        C.SetRangeOnly.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;
}
