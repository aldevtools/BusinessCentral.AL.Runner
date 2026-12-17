// Shapes next to a bare receiver (which is a compile error of the whole app on main, so no per-test comparison exists; see the PR body): under an absent dependency a name that stands where a Base Application object would resolve is refused per use, never a compile error of the app.
codeunit 50640 "NNB Neighbors"
{
    Subtype = Test;

    [Test]
    procedure Control_LocalOnly_Passes()
    var
        i: Integer;
    begin
        i := 1;
        if i <> 1 then
            Error('i');
    end;

    [Test]
    procedure QualifiedEnumValue()
    var
        v: Enum "Sales Document Type";
    begin
        v := Enum::"Sales Document Type"::Order;
    end;

    [Test]
    procedure RecordVariableOfUnloadedTable()
    var
        Cust: Record Customer;
    begin
        Cust.Init();
    end;

    [Test]
    procedure CodeunitVariableOfUnloadedCodeunit()
    var
        Mgt: Codeunit "Sales-Post";
    begin
        Mgt.Run();
    end;

    [Test]
    procedure EnumVariableCase()
    var
        v: Enum "Sales Document Type";
    begin
        case v of
            v::Order:
                exit;
        end;
    end;
}
