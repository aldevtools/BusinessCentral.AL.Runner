// Beside an own Update(Integer), Update with a Boolean is the platform method and Update with an Integer the procedure.
// An app of its own: main rejects the Boolean calls with AL0133, which fails every test beside them.

codeunit 50150 "NB12339I Log"
{
    SingleInstance = true;

    var
        Logged: Text;
        Cell: Integer;

    procedure Add(Value: Text)
    begin
        Logged += Value;
    end;

    procedure Take(): Text
    var
        Result: Text;
    begin
        Result := Logged;
        Logged := '';
        exit(Result);
    end;

    procedure SetCell(Value: Integer)
    begin
        Cell := Value;
    end;

    procedure GetCell(): Integer
    begin
        exit(Cell);
    end;
}

page 50150 "NB12339I Own Update"
{
    PageType = Card;
    ApplicationArea = All;

    actions
    {
        area(Processing)
        {
            action(Go)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    case Log.GetCell() of
                        1:
                            CurrPage.Update(false);
                        2:
                            Update(false);
                        3:
                            CurrPage.Update(5);
                        4:
                            Update(5);
                    end;
                end;
            }
        }
    }

    var
        Log: Codeunit "NB12339I Log";

    local procedure Update(Number: Integer)
    begin
        Log.Add('own');
    end;
}

codeunit 50151 "NB12339I Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB12339I Log";

    local procedure Check(Cell: Integer; Expected: Text)
    var
        Page_: TestPage "NB12339I Own Update";
        Actual: Text;
    begin
        Log.Take();
        Log.SetCell(Cell);
        Page_.OpenView();
        Page_.Go.Invoke();
        Actual := Log.Take();
        if Actual <> Expected then
            Error('got [%1] expected [%2]', Actual, Expected);
    end;

    [Test]
    procedure CurrPage_UpdateBoolean()
    begin
        Check(1, '');
    end;

    [Test]
    procedure Bare_UpdateBoolean()
    begin
        Check(2, '');
    end;

    [Test]
    procedure CurrPage_UpdateInteger()
    begin
        Check(3, 'own');
    end;

    [Test]
    procedure Bare_UpdateInteger()
    begin
        Check(4, 'own');
    end;
}
