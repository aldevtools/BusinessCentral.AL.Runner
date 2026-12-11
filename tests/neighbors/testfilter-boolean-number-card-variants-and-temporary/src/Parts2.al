// Round 6: zero, one and two linked ListParts, OpenView and OpenEdit (HandedFilterCardLanding.al:1005 measures one linked part on a
// Card opened with OpenView, :989 OpenEdit on a Card without a part). Main and the head answer alike on every row here: the
// Card with a part keeps main's row. Started on row 3 (Flag false) with the SetRange(Flag, true) body.
page 52058 "TF4 Two Part Card"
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
            part(Kids2; "TF4 Kids")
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

codeunit 52059 "TF4 Part Tests 2"
{
    Subtype = Test;

    [Test]
    procedure TwoLinkedParts_OpenView_FromRow3()
    var
        R: Record "TF4 Row";
        C: TestPage "TF4 Two Part Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(3);
        C.SetRangeOnly.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure OneLinkedPart_OpenEdit_FromRow3()
    var
        R: Record "TF4 Row";
        C: TestPage "TF4 Link Card";
    begin
        R.Seed();
        C.OpenEdit();
        C.GoToKey(3);
        C.SetRangeOnly.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure TwoLinkedParts_OpenEdit_FromRow3()
    var
        R: Record "TF4 Row";
        C: TestPage "TF4 Two Part Card";
    begin
        R.Seed();
        C.OpenEdit();
        C.GoToKey(3);
        C.SetRangeOnly.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;
}
