// A copy of page xRec keeps main's general Validate behavior even though
// it is not evidence for the paired Rename or TransferFields path.
table 69854 "Previous Hand On Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Units; Integer)
        {
            trigger OnValidate()
            begin
                CheckView(Rec);
            end;
        }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    local procedure CheckView(Current: Record "Previous Hand On Row")
    begin
        if Current.GetFilters() <> '' then
            Error('Expected a fresh view, got %1.', Current.GetFilters());
    end;
}

codeunit 69853 "Previous Hand On Helper"
{
    procedure ValidateCopy(Row: Record "Previous Hand On Row")
    begin
        Row.SetRange(Id, 1);
        Row.Validate(Units, 2);
    end;
}

page 69856 "Previous Hand On Card"
{
    PageType = Card;
    SourceTable = "Previous Hand On Row";

    actions
    {
        area(Processing)
        {
            action(CheckPrevious)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Helper: Codeunit "Previous Hand On Helper";
                begin
                    Helper.ValidateCopy(xRec);
                end;
            }
        }
    }
}

codeunit 69857 "Previous Hand On Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure PageXRecByValueKeepsValidateView()
    var
        Row: Record "Previous Hand On Row";
        Card: TestPage "Previous Hand On Card";
    begin
        Row.Id := 1;
        Row.Insert();
        Card.OpenEdit();
        Card.CheckPrevious.Invoke();
        Card.Close();
    end;
}
