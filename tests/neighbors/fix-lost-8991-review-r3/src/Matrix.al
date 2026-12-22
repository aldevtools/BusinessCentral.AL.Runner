// The differential matrix of review round 3 (al-runner issue 8991), one codeunit per cell so that a refusal in one cell
// leaves the others alone. A `var` RecordRef procedure (Lib.Touch) hands back, before GetTable on the copy of a typed pair:
// the pair's source, a third holder of its row (Holder := Ref) or the receiver (the copy). The hand-back goes into a `var`
// parameter of a procedure (VarHop) or into a local or by-value parameter (ByValueHop). The handed-back handle then does
// nothing (TouchOnly), Close and Open (Reopen), GetTable with a Record of another table (OtherTable) or of the same table
// (SameTable). The pair is a by-value event argument (Event) or an assignment (Assigned). The receiver's GetTable uses a
// Record of the table its buffer has.

codeunit 50040 "NB VWR3 50040"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure Source_VarHop_TouchOnly_Event()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Holder: RecordRef;
        Handler: Codeunit "NB VWR3 50040";
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        Hop(Ref);
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;

    local procedure Hop(var Ref: RecordRef)
    var
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Touch(Ref);
        OnPair(Ref);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPair(X: RecordRef)
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB VWR3 50040", 'OnPair', '', false, false)]
    local procedure HandlePair(X: RecordRef)
    var
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        if X.Number = Database::"NB VW Other" then begin
            InputO.Id := 1;
            InputO.Category := 7;
            X.GetTable(InputO);
        end else begin
            Input.Id := 1;
            Input.Category := 7;
            X.GetTable(Input);
        end;
    end;
}

codeunit 50041 "NB VWR3 50041"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure Source_VarHop_TouchOnly_Assigned()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Holder: RecordRef;
        Handler: Codeunit "NB VWR3 50041";
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        Hop(Ref);
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;

    local procedure Hop(var Ref: RecordRef)
    var
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Touch(Ref);
        Alias := Ref;
        if Alias.Number = Database::"NB VW Other" then begin
            InputO.Id := 1;
            InputO.Category := 7;
            Alias.GetTable(InputO);
        end else begin
            Input.Id := 1;
            Input.Category := 7;
            Alias.GetTable(Input);
        end;
    end;
}

codeunit 50042 "NB VWR3 50042"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure Source_VarHop_Reopen_Event()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Holder: RecordRef;
        Handler: Codeunit "NB VWR3 50042";
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        Hop(Ref);
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;

    local procedure Hop(var Ref: RecordRef)
    var
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Touch(Ref);
        Ref.Close();
        Ref.Open(Database::"NB VW Row");
        OnPair(Ref);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPair(X: RecordRef)
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB VWR3 50042", 'OnPair', '', false, false)]
    local procedure HandlePair(X: RecordRef)
    var
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        if X.Number = Database::"NB VW Other" then begin
            InputO.Id := 1;
            InputO.Category := 7;
            X.GetTable(InputO);
        end else begin
            Input.Id := 1;
            Input.Category := 7;
            X.GetTable(Input);
        end;
    end;
}

codeunit 50043 "NB VWR3 50043"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure Source_VarHop_Reopen_Assigned()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Holder: RecordRef;
        Handler: Codeunit "NB VWR3 50043";
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        Hop(Ref);
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;

    local procedure Hop(var Ref: RecordRef)
    var
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Touch(Ref);
        Ref.Close();
        Ref.Open(Database::"NB VW Row");
        Alias := Ref;
        if Alias.Number = Database::"NB VW Other" then begin
            InputO.Id := 1;
            InputO.Category := 7;
            Alias.GetTable(InputO);
        end else begin
            Input.Id := 1;
            Input.Category := 7;
            Alias.GetTable(Input);
        end;
    end;
}

codeunit 50044 "NB VWR3 50044"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure Source_VarHop_OtherTable_Event()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Holder: RecordRef;
        Handler: Codeunit "NB VWR3 50044";
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        Hop(Ref);
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;

    local procedure Hop(var Ref: RecordRef)
    var
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Touch(Ref);
        Other.Id := 1;
        Ref.GetTable(Other);
        OnPair(Ref);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPair(X: RecordRef)
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB VWR3 50044", 'OnPair', '', false, false)]
    local procedure HandlePair(X: RecordRef)
    var
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        if X.Number = Database::"NB VW Other" then begin
            InputO.Id := 1;
            InputO.Category := 7;
            X.GetTable(InputO);
        end else begin
            Input.Id := 1;
            Input.Category := 7;
            X.GetTable(Input);
        end;
    end;
}

codeunit 50045 "NB VWR3 50045"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure Source_VarHop_OtherTable_Assigned()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Holder: RecordRef;
        Handler: Codeunit "NB VWR3 50045";
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        Hop(Ref);
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;

    local procedure Hop(var Ref: RecordRef)
    var
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Touch(Ref);
        Other.Id := 1;
        Ref.GetTable(Other);
        Alias := Ref;
        if Alias.Number = Database::"NB VW Other" then begin
            InputO.Id := 1;
            InputO.Category := 7;
            Alias.GetTable(InputO);
        end else begin
            Input.Id := 1;
            Input.Category := 7;
            Alias.GetTable(Input);
        end;
    end;
}

codeunit 50046 "NB VWR3 50046"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure Source_VarHop_SameTable_Event()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Holder: RecordRef;
        Handler: Codeunit "NB VWR3 50046";
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        Hop(Ref);
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;

    local procedure Hop(var Ref: RecordRef)
    var
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Touch(Ref);
        Row2.Id := 1;
        Ref.GetTable(Row2);
        OnPair(Ref);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPair(X: RecordRef)
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB VWR3 50046", 'OnPair', '', false, false)]
    local procedure HandlePair(X: RecordRef)
    var
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        if X.Number = Database::"NB VW Other" then begin
            InputO.Id := 1;
            InputO.Category := 7;
            X.GetTable(InputO);
        end else begin
            Input.Id := 1;
            Input.Category := 7;
            X.GetTable(Input);
        end;
    end;
}

codeunit 50047 "NB VWR3 50047"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure Source_VarHop_SameTable_Assigned()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Holder: RecordRef;
        Handler: Codeunit "NB VWR3 50047";
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        Hop(Ref);
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;

    local procedure Hop(var Ref: RecordRef)
    var
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Touch(Ref);
        Row2.Id := 1;
        Ref.GetTable(Row2);
        Alias := Ref;
        if Alias.Number = Database::"NB VW Other" then begin
            InputO.Id := 1;
            InputO.Category := 7;
            Alias.GetTable(InputO);
        end else begin
            Input.Id := 1;
            Input.Category := 7;
            Alias.GetTable(Input);
        end;
    end;
}

codeunit 50048 "NB VWR3 50048"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure Source_ByValueHop_TouchOnly_Event()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Holder: RecordRef;
        Handler: Codeunit "NB VWR3 50048";
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        Lib.Touch(Ref);
        OnPair(Ref);
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPair(X: RecordRef)
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB VWR3 50048", 'OnPair', '', false, false)]
    local procedure HandlePair(X: RecordRef)
    var
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        if X.Number = Database::"NB VW Other" then begin
            InputO.Id := 1;
            InputO.Category := 7;
            X.GetTable(InputO);
        end else begin
            Input.Id := 1;
            Input.Category := 7;
            X.GetTable(Input);
        end;
    end;
}

codeunit 50049 "NB VWR3 50049"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure Source_ByValueHop_TouchOnly_Assigned()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Holder: RecordRef;
        Handler: Codeunit "NB VWR3 50049";
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        Lib.Touch(Ref);
        Alias := Ref;
        if Alias.Number = Database::"NB VW Other" then begin
            InputO.Id := 1;
            InputO.Category := 7;
            Alias.GetTable(InputO);
        end else begin
            Input.Id := 1;
            Input.Category := 7;
            Alias.GetTable(Input);
        end;
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;
}

codeunit 50050 "NB VWR3 50050"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure Source_ByValueHop_Reopen_Event()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Holder: RecordRef;
        Handler: Codeunit "NB VWR3 50050";
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        Lib.Touch(Ref);
        Ref.Close();
        Ref.Open(Database::"NB VW Row");
        OnPair(Ref);
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPair(X: RecordRef)
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB VWR3 50050", 'OnPair', '', false, false)]
    local procedure HandlePair(X: RecordRef)
    var
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        if X.Number = Database::"NB VW Other" then begin
            InputO.Id := 1;
            InputO.Category := 7;
            X.GetTable(InputO);
        end else begin
            Input.Id := 1;
            Input.Category := 7;
            X.GetTable(Input);
        end;
    end;
}

codeunit 50051 "NB VWR3 50051"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure Source_ByValueHop_Reopen_Assigned()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Holder: RecordRef;
        Handler: Codeunit "NB VWR3 50051";
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        Lib.Touch(Ref);
        Ref.Close();
        Ref.Open(Database::"NB VW Row");
        Alias := Ref;
        if Alias.Number = Database::"NB VW Other" then begin
            InputO.Id := 1;
            InputO.Category := 7;
            Alias.GetTable(InputO);
        end else begin
            Input.Id := 1;
            Input.Category := 7;
            Alias.GetTable(Input);
        end;
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;
}

codeunit 50052 "NB VWR3 50052"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure Source_ByValueHop_OtherTable_Event()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Holder: RecordRef;
        Handler: Codeunit "NB VWR3 50052";
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        Lib.Touch(Ref);
        Other.Id := 1;
        Ref.GetTable(Other);
        OnPair(Ref);
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPair(X: RecordRef)
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB VWR3 50052", 'OnPair', '', false, false)]
    local procedure HandlePair(X: RecordRef)
    var
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        if X.Number = Database::"NB VW Other" then begin
            InputO.Id := 1;
            InputO.Category := 7;
            X.GetTable(InputO);
        end else begin
            Input.Id := 1;
            Input.Category := 7;
            X.GetTable(Input);
        end;
    end;
}

codeunit 50053 "NB VWR3 50053"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure Source_ByValueHop_OtherTable_Assigned()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Holder: RecordRef;
        Handler: Codeunit "NB VWR3 50053";
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        Lib.Touch(Ref);
        Other.Id := 1;
        Ref.GetTable(Other);
        Alias := Ref;
        if Alias.Number = Database::"NB VW Other" then begin
            InputO.Id := 1;
            InputO.Category := 7;
            Alias.GetTable(InputO);
        end else begin
            Input.Id := 1;
            Input.Category := 7;
            Alias.GetTable(Input);
        end;
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;
}

codeunit 50054 "NB VWR3 50054"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure Source_ByValueHop_SameTable_Event()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Holder: RecordRef;
        Handler: Codeunit "NB VWR3 50054";
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        Lib.Touch(Ref);
        Row2.Id := 1;
        Ref.GetTable(Row2);
        OnPair(Ref);
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPair(X: RecordRef)
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB VWR3 50054", 'OnPair', '', false, false)]
    local procedure HandlePair(X: RecordRef)
    var
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        if X.Number = Database::"NB VW Other" then begin
            InputO.Id := 1;
            InputO.Category := 7;
            X.GetTable(InputO);
        end else begin
            Input.Id := 1;
            Input.Category := 7;
            X.GetTable(Input);
        end;
    end;
}

codeunit 50055 "NB VWR3 50055"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure Source_ByValueHop_SameTable_Assigned()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Holder: RecordRef;
        Handler: Codeunit "NB VWR3 50055";
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        Lib.Touch(Ref);
        Row2.Id := 1;
        Ref.GetTable(Row2);
        Alias := Ref;
        if Alias.Number = Database::"NB VW Other" then begin
            InputO.Id := 1;
            InputO.Category := 7;
            Alias.GetTable(InputO);
        end else begin
            Input.Id := 1;
            Input.Category := 7;
            Alias.GetTable(Input);
        end;
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;
}

codeunit 50056 "NB VWR3 50056"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure Holder_VarHop_TouchOnly_Event()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Holder: RecordRef;
        Handler: Codeunit "NB VWR3 50056";
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        Holder := Ref;
        Hop(Holder, Ref);
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;

    local procedure Hop(var Holder: RecordRef; var Ref: RecordRef)
    var
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Touch(Holder);
        OnPair(Ref);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPair(X: RecordRef)
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB VWR3 50056", 'OnPair', '', false, false)]
    local procedure HandlePair(X: RecordRef)
    var
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        if X.Number = Database::"NB VW Other" then begin
            InputO.Id := 1;
            InputO.Category := 7;
            X.GetTable(InputO);
        end else begin
            Input.Id := 1;
            Input.Category := 7;
            X.GetTable(Input);
        end;
    end;
}

codeunit 50057 "NB VWR3 50057"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure Holder_VarHop_TouchOnly_Assigned()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Holder: RecordRef;
        Handler: Codeunit "NB VWR3 50057";
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        Holder := Ref;
        Hop(Holder, Ref);
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;

    local procedure Hop(var Holder: RecordRef; var Ref: RecordRef)
    var
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Touch(Holder);
        Alias := Ref;
        if Alias.Number = Database::"NB VW Other" then begin
            InputO.Id := 1;
            InputO.Category := 7;
            Alias.GetTable(InputO);
        end else begin
            Input.Id := 1;
            Input.Category := 7;
            Alias.GetTable(Input);
        end;
    end;
}

codeunit 50058 "NB VWR3 50058"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure Holder_VarHop_Reopen_Event()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Holder: RecordRef;
        Handler: Codeunit "NB VWR3 50058";
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        Holder := Ref;
        Hop(Holder, Ref);
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;

    local procedure Hop(var Holder: RecordRef; var Ref: RecordRef)
    var
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Touch(Holder);
        Holder.Close();
        Holder.Open(Database::"NB VW Row");
        OnPair(Ref);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPair(X: RecordRef)
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB VWR3 50058", 'OnPair', '', false, false)]
    local procedure HandlePair(X: RecordRef)
    var
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        if X.Number = Database::"NB VW Other" then begin
            InputO.Id := 1;
            InputO.Category := 7;
            X.GetTable(InputO);
        end else begin
            Input.Id := 1;
            Input.Category := 7;
            X.GetTable(Input);
        end;
    end;
}

codeunit 50059 "NB VWR3 50059"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure Holder_VarHop_Reopen_Assigned()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Holder: RecordRef;
        Handler: Codeunit "NB VWR3 50059";
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        Holder := Ref;
        Hop(Holder, Ref);
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;

    local procedure Hop(var Holder: RecordRef; var Ref: RecordRef)
    var
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Touch(Holder);
        Holder.Close();
        Holder.Open(Database::"NB VW Row");
        Alias := Ref;
        if Alias.Number = Database::"NB VW Other" then begin
            InputO.Id := 1;
            InputO.Category := 7;
            Alias.GetTable(InputO);
        end else begin
            Input.Id := 1;
            Input.Category := 7;
            Alias.GetTable(Input);
        end;
    end;
}

codeunit 50060 "NB VWR3 50060"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure Holder_VarHop_OtherTable_Event()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Holder: RecordRef;
        Handler: Codeunit "NB VWR3 50060";
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        Holder := Ref;
        Hop(Holder, Ref);
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;

    local procedure Hop(var Holder: RecordRef; var Ref: RecordRef)
    var
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Touch(Holder);
        Other.Id := 1;
        Holder.GetTable(Other);
        OnPair(Ref);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPair(X: RecordRef)
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB VWR3 50060", 'OnPair', '', false, false)]
    local procedure HandlePair(X: RecordRef)
    var
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        if X.Number = Database::"NB VW Other" then begin
            InputO.Id := 1;
            InputO.Category := 7;
            X.GetTable(InputO);
        end else begin
            Input.Id := 1;
            Input.Category := 7;
            X.GetTable(Input);
        end;
    end;
}

codeunit 50061 "NB VWR3 50061"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure Holder_VarHop_OtherTable_Assigned()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Holder: RecordRef;
        Handler: Codeunit "NB VWR3 50061";
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        Holder := Ref;
        Hop(Holder, Ref);
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;

    local procedure Hop(var Holder: RecordRef; var Ref: RecordRef)
    var
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Touch(Holder);
        Other.Id := 1;
        Holder.GetTable(Other);
        Alias := Ref;
        if Alias.Number = Database::"NB VW Other" then begin
            InputO.Id := 1;
            InputO.Category := 7;
            Alias.GetTable(InputO);
        end else begin
            Input.Id := 1;
            Input.Category := 7;
            Alias.GetTable(Input);
        end;
    end;
}

codeunit 50062 "NB VWR3 50062"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure Holder_VarHop_SameTable_Event()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Holder: RecordRef;
        Handler: Codeunit "NB VWR3 50062";
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        Holder := Ref;
        Hop(Holder, Ref);
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;

    local procedure Hop(var Holder: RecordRef; var Ref: RecordRef)
    var
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Touch(Holder);
        Row2.Id := 1;
        Holder.GetTable(Row2);
        OnPair(Ref);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPair(X: RecordRef)
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB VWR3 50062", 'OnPair', '', false, false)]
    local procedure HandlePair(X: RecordRef)
    var
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        if X.Number = Database::"NB VW Other" then begin
            InputO.Id := 1;
            InputO.Category := 7;
            X.GetTable(InputO);
        end else begin
            Input.Id := 1;
            Input.Category := 7;
            X.GetTable(Input);
        end;
    end;
}

codeunit 50063 "NB VWR3 50063"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure Holder_VarHop_SameTable_Assigned()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Holder: RecordRef;
        Handler: Codeunit "NB VWR3 50063";
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        Holder := Ref;
        Hop(Holder, Ref);
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;

    local procedure Hop(var Holder: RecordRef; var Ref: RecordRef)
    var
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Touch(Holder);
        Row2.Id := 1;
        Holder.GetTable(Row2);
        Alias := Ref;
        if Alias.Number = Database::"NB VW Other" then begin
            InputO.Id := 1;
            InputO.Category := 7;
            Alias.GetTable(InputO);
        end else begin
            Input.Id := 1;
            Input.Category := 7;
            Alias.GetTable(Input);
        end;
    end;
}

codeunit 50064 "NB VWR3 50064"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure Holder_ByValueHop_TouchOnly_Event()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Holder: RecordRef;
        Handler: Codeunit "NB VWR3 50064";
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        Holder := Ref;
        Lib.Touch(Holder);
        OnPair(Ref);
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPair(X: RecordRef)
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB VWR3 50064", 'OnPair', '', false, false)]
    local procedure HandlePair(X: RecordRef)
    var
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        if X.Number = Database::"NB VW Other" then begin
            InputO.Id := 1;
            InputO.Category := 7;
            X.GetTable(InputO);
        end else begin
            Input.Id := 1;
            Input.Category := 7;
            X.GetTable(Input);
        end;
    end;
}

codeunit 50065 "NB VWR3 50065"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure Holder_ByValueHop_TouchOnly_Assigned()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Holder: RecordRef;
        Handler: Codeunit "NB VWR3 50065";
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        Holder := Ref;
        Lib.Touch(Holder);
        Alias := Ref;
        if Alias.Number = Database::"NB VW Other" then begin
            InputO.Id := 1;
            InputO.Category := 7;
            Alias.GetTable(InputO);
        end else begin
            Input.Id := 1;
            Input.Category := 7;
            Alias.GetTable(Input);
        end;
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;
}

codeunit 50066 "NB VWR3 50066"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure Holder_ByValueHop_Reopen_Event()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Holder: RecordRef;
        Handler: Codeunit "NB VWR3 50066";
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        Holder := Ref;
        Lib.Touch(Holder);
        Holder.Close();
        Holder.Open(Database::"NB VW Row");
        OnPair(Ref);
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPair(X: RecordRef)
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB VWR3 50066", 'OnPair', '', false, false)]
    local procedure HandlePair(X: RecordRef)
    var
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        if X.Number = Database::"NB VW Other" then begin
            InputO.Id := 1;
            InputO.Category := 7;
            X.GetTable(InputO);
        end else begin
            Input.Id := 1;
            Input.Category := 7;
            X.GetTable(Input);
        end;
    end;
}

codeunit 50067 "NB VWR3 50067"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure Holder_ByValueHop_Reopen_Assigned()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Holder: RecordRef;
        Handler: Codeunit "NB VWR3 50067";
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        Holder := Ref;
        Lib.Touch(Holder);
        Holder.Close();
        Holder.Open(Database::"NB VW Row");
        Alias := Ref;
        if Alias.Number = Database::"NB VW Other" then begin
            InputO.Id := 1;
            InputO.Category := 7;
            Alias.GetTable(InputO);
        end else begin
            Input.Id := 1;
            Input.Category := 7;
            Alias.GetTable(Input);
        end;
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;
}

codeunit 50068 "NB VWR3 50068"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure Holder_ByValueHop_OtherTable_Event()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Holder: RecordRef;
        Handler: Codeunit "NB VWR3 50068";
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        Holder := Ref;
        Lib.Touch(Holder);
        Other.Id := 1;
        Holder.GetTable(Other);
        OnPair(Ref);
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPair(X: RecordRef)
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB VWR3 50068", 'OnPair', '', false, false)]
    local procedure HandlePair(X: RecordRef)
    var
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        if X.Number = Database::"NB VW Other" then begin
            InputO.Id := 1;
            InputO.Category := 7;
            X.GetTable(InputO);
        end else begin
            Input.Id := 1;
            Input.Category := 7;
            X.GetTable(Input);
        end;
    end;
}

codeunit 50069 "NB VWR3 50069"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure Holder_ByValueHop_OtherTable_Assigned()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Holder: RecordRef;
        Handler: Codeunit "NB VWR3 50069";
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        Holder := Ref;
        Lib.Touch(Holder);
        Other.Id := 1;
        Holder.GetTable(Other);
        Alias := Ref;
        if Alias.Number = Database::"NB VW Other" then begin
            InputO.Id := 1;
            InputO.Category := 7;
            Alias.GetTable(InputO);
        end else begin
            Input.Id := 1;
            Input.Category := 7;
            Alias.GetTable(Input);
        end;
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;
}

codeunit 50070 "NB VWR3 50070"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure Holder_ByValueHop_SameTable_Event()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Holder: RecordRef;
        Handler: Codeunit "NB VWR3 50070";
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        Holder := Ref;
        Lib.Touch(Holder);
        Row2.Id := 1;
        Holder.GetTable(Row2);
        OnPair(Ref);
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPair(X: RecordRef)
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB VWR3 50070", 'OnPair', '', false, false)]
    local procedure HandlePair(X: RecordRef)
    var
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        if X.Number = Database::"NB VW Other" then begin
            InputO.Id := 1;
            InputO.Category := 7;
            X.GetTable(InputO);
        end else begin
            Input.Id := 1;
            Input.Category := 7;
            X.GetTable(Input);
        end;
    end;
}

codeunit 50071 "NB VWR3 50071"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure Holder_ByValueHop_SameTable_Assigned()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Holder: RecordRef;
        Handler: Codeunit "NB VWR3 50071";
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        Holder := Ref;
        Lib.Touch(Holder);
        Row2.Id := 1;
        Holder.GetTable(Row2);
        Alias := Ref;
        if Alias.Number = Database::"NB VW Other" then begin
            InputO.Id := 1;
            InputO.Category := 7;
            Alias.GetTable(InputO);
        end else begin
            Input.Id := 1;
            Input.Category := 7;
            Alias.GetTable(Input);
        end;
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;
}

codeunit 50072 "NB VWR3 50072"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure Receiver_VarHop_TouchOnly_Event()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Holder: RecordRef;
        Handler: Codeunit "NB VWR3 50072";
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        OnPair(Ref);
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;

    local procedure Hop(var X: RecordRef)
    var
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Touch(X);
        if X.Number = Database::"NB VW Other" then begin
            InputO.Id := 1;
            InputO.Category := 7;
            X.GetTable(InputO);
        end else begin
            Input.Id := 1;
            Input.Category := 7;
            X.GetTable(Input);
        end;
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPair(X: RecordRef)
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB VWR3 50072", 'OnPair', '', false, false)]
    local procedure HandlePair(X: RecordRef)
    var
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Hop(X);
    end;
}

codeunit 50073 "NB VWR3 50073"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure Receiver_VarHop_TouchOnly_Assigned()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Holder: RecordRef;
        Handler: Codeunit "NB VWR3 50073";
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        Alias := Ref;
        Hop(Alias);
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;

    local procedure Hop(var X: RecordRef)
    var
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Touch(X);
        if X.Number = Database::"NB VW Other" then begin
            InputO.Id := 1;
            InputO.Category := 7;
            X.GetTable(InputO);
        end else begin
            Input.Id := 1;
            Input.Category := 7;
            X.GetTable(Input);
        end;
    end;
}

codeunit 50074 "NB VWR3 50074"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure Receiver_VarHop_Reopen_Event()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Holder: RecordRef;
        Handler: Codeunit "NB VWR3 50074";
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        OnPair(Ref);
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;

    local procedure Hop(var X: RecordRef)
    var
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Touch(X);
        X.Close();
        X.Open(Database::"NB VW Row");
        if X.Number = Database::"NB VW Other" then begin
            InputO.Id := 1;
            InputO.Category := 7;
            X.GetTable(InputO);
        end else begin
            Input.Id := 1;
            Input.Category := 7;
            X.GetTable(Input);
        end;
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPair(X: RecordRef)
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB VWR3 50074", 'OnPair', '', false, false)]
    local procedure HandlePair(X: RecordRef)
    var
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Hop(X);
    end;
}

codeunit 50075 "NB VWR3 50075"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure Receiver_VarHop_Reopen_Assigned()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Holder: RecordRef;
        Handler: Codeunit "NB VWR3 50075";
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        Alias := Ref;
        Hop(Alias);
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;

    local procedure Hop(var X: RecordRef)
    var
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Touch(X);
        X.Close();
        X.Open(Database::"NB VW Row");
        if X.Number = Database::"NB VW Other" then begin
            InputO.Id := 1;
            InputO.Category := 7;
            X.GetTable(InputO);
        end else begin
            Input.Id := 1;
            Input.Category := 7;
            X.GetTable(Input);
        end;
    end;
}

codeunit 50076 "NB VWR3 50076"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure Receiver_VarHop_OtherTable_Event()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Holder: RecordRef;
        Handler: Codeunit "NB VWR3 50076";
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        OnPair(Ref);
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;

    local procedure Hop(var X: RecordRef)
    var
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Touch(X);
        Other.Id := 1;
        X.GetTable(Other);
        if X.Number = Database::"NB VW Other" then begin
            InputO.Id := 1;
            InputO.Category := 7;
            X.GetTable(InputO);
        end else begin
            Input.Id := 1;
            Input.Category := 7;
            X.GetTable(Input);
        end;
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPair(X: RecordRef)
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB VWR3 50076", 'OnPair', '', false, false)]
    local procedure HandlePair(X: RecordRef)
    var
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Hop(X);
    end;
}

codeunit 50077 "NB VWR3 50077"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure Receiver_VarHop_OtherTable_Assigned()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Holder: RecordRef;
        Handler: Codeunit "NB VWR3 50077";
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        Alias := Ref;
        Hop(Alias);
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;

    local procedure Hop(var X: RecordRef)
    var
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Touch(X);
        Other.Id := 1;
        X.GetTable(Other);
        if X.Number = Database::"NB VW Other" then begin
            InputO.Id := 1;
            InputO.Category := 7;
            X.GetTable(InputO);
        end else begin
            Input.Id := 1;
            Input.Category := 7;
            X.GetTable(Input);
        end;
    end;
}

codeunit 50078 "NB VWR3 50078"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure Receiver_VarHop_SameTable_Event()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Holder: RecordRef;
        Handler: Codeunit "NB VWR3 50078";
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        OnPair(Ref);
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;

    local procedure Hop(var X: RecordRef)
    var
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Touch(X);
        Row2.Id := 1;
        X.GetTable(Row2);
        if X.Number = Database::"NB VW Other" then begin
            InputO.Id := 1;
            InputO.Category := 7;
            X.GetTable(InputO);
        end else begin
            Input.Id := 1;
            Input.Category := 7;
            X.GetTable(Input);
        end;
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPair(X: RecordRef)
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB VWR3 50078", 'OnPair', '', false, false)]
    local procedure HandlePair(X: RecordRef)
    var
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Hop(X);
    end;
}

codeunit 50079 "NB VWR3 50079"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure Receiver_VarHop_SameTable_Assigned()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Holder: RecordRef;
        Handler: Codeunit "NB VWR3 50079";
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        Alias := Ref;
        Hop(Alias);
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;

    local procedure Hop(var X: RecordRef)
    var
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Touch(X);
        Row2.Id := 1;
        X.GetTable(Row2);
        if X.Number = Database::"NB VW Other" then begin
            InputO.Id := 1;
            InputO.Category := 7;
            X.GetTable(InputO);
        end else begin
            Input.Id := 1;
            Input.Category := 7;
            X.GetTable(Input);
        end;
    end;
}

codeunit 50080 "NB VWR3 50080"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure Receiver_ByValueHop_TouchOnly_Event()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Holder: RecordRef;
        Handler: Codeunit "NB VWR3 50080";
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        OnPair(Ref);
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPair(X: RecordRef)
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB VWR3 50080", 'OnPair', '', false, false)]
    local procedure HandlePair(X: RecordRef)
    var
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Touch(X);
        if X.Number = Database::"NB VW Other" then begin
            InputO.Id := 1;
            InputO.Category := 7;
            X.GetTable(InputO);
        end else begin
            Input.Id := 1;
            Input.Category := 7;
            X.GetTable(Input);
        end;
    end;
}

codeunit 50081 "NB VWR3 50081"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure Receiver_ByValueHop_TouchOnly_Assigned()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Holder: RecordRef;
        Handler: Codeunit "NB VWR3 50081";
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        Alias := Ref;
        Lib.Touch(Alias);
        if Alias.Number = Database::"NB VW Other" then begin
            InputO.Id := 1;
            InputO.Category := 7;
            Alias.GetTable(InputO);
        end else begin
            Input.Id := 1;
            Input.Category := 7;
            Alias.GetTable(Input);
        end;
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;
}

codeunit 50082 "NB VWR3 50082"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure Receiver_ByValueHop_Reopen_Event()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Holder: RecordRef;
        Handler: Codeunit "NB VWR3 50082";
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        OnPair(Ref);
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPair(X: RecordRef)
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB VWR3 50082", 'OnPair', '', false, false)]
    local procedure HandlePair(X: RecordRef)
    var
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Touch(X);
        X.Close();
        X.Open(Database::"NB VW Row");
        if X.Number = Database::"NB VW Other" then begin
            InputO.Id := 1;
            InputO.Category := 7;
            X.GetTable(InputO);
        end else begin
            Input.Id := 1;
            Input.Category := 7;
            X.GetTable(Input);
        end;
    end;
}

codeunit 50083 "NB VWR3 50083"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure Receiver_ByValueHop_Reopen_Assigned()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Holder: RecordRef;
        Handler: Codeunit "NB VWR3 50083";
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        Alias := Ref;
        Lib.Touch(Alias);
        Alias.Close();
        Alias.Open(Database::"NB VW Row");
        if Alias.Number = Database::"NB VW Other" then begin
            InputO.Id := 1;
            InputO.Category := 7;
            Alias.GetTable(InputO);
        end else begin
            Input.Id := 1;
            Input.Category := 7;
            Alias.GetTable(Input);
        end;
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;
}

codeunit 50084 "NB VWR3 50084"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure Receiver_ByValueHop_OtherTable_Event()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Holder: RecordRef;
        Handler: Codeunit "NB VWR3 50084";
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        OnPair(Ref);
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPair(X: RecordRef)
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB VWR3 50084", 'OnPair', '', false, false)]
    local procedure HandlePair(X: RecordRef)
    var
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Touch(X);
        Other.Id := 1;
        X.GetTable(Other);
        if X.Number = Database::"NB VW Other" then begin
            InputO.Id := 1;
            InputO.Category := 7;
            X.GetTable(InputO);
        end else begin
            Input.Id := 1;
            Input.Category := 7;
            X.GetTable(Input);
        end;
    end;
}

codeunit 50085 "NB VWR3 50085"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure Receiver_ByValueHop_OtherTable_Assigned()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Holder: RecordRef;
        Handler: Codeunit "NB VWR3 50085";
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        Alias := Ref;
        Lib.Touch(Alias);
        Other.Id := 1;
        Alias.GetTable(Other);
        if Alias.Number = Database::"NB VW Other" then begin
            InputO.Id := 1;
            InputO.Category := 7;
            Alias.GetTable(InputO);
        end else begin
            Input.Id := 1;
            Input.Category := 7;
            Alias.GetTable(Input);
        end;
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;
}

codeunit 50086 "NB VWR3 50086"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure Receiver_ByValueHop_SameTable_Event()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Holder: RecordRef;
        Handler: Codeunit "NB VWR3 50086";
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        OnPair(Ref);
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPair(X: RecordRef)
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB VWR3 50086", 'OnPair', '', false, false)]
    local procedure HandlePair(X: RecordRef)
    var
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Touch(X);
        Row2.Id := 1;
        X.GetTable(Row2);
        if X.Number = Database::"NB VW Other" then begin
            InputO.Id := 1;
            InputO.Category := 7;
            X.GetTable(InputO);
        end else begin
            Input.Id := 1;
            Input.Category := 7;
            X.GetTable(Input);
        end;
    end;
}

codeunit 50087 "NB VWR3 50087"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure Receiver_ByValueHop_SameTable_Assigned()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Holder: RecordRef;
        Handler: Codeunit "NB VWR3 50087";
        Row2: Record "NB VW Row";
        Other: Record "NB VW Other";
        Input: Record "NB VW Row";
        InputO: Record "NB VW Other";
        Alias: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        Alias := Ref;
        Lib.Touch(Alias);
        Row2.Id := 1;
        Alias.GetTable(Row2);
        if Alias.Number = Database::"NB VW Other" then begin
            InputO.Id := 1;
            InputO.Category := 7;
            Alias.GetTable(InputO);
        end else begin
            Input.Id := 1;
            Input.Category := 7;
            Alias.GetTable(Input);
        end;
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;
}
