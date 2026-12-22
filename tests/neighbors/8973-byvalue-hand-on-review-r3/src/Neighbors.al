// Review round 3 of al-runner PR 9775 (issue 8973): group A serves only code of the test codeunit's own procedures, the
// test method ([Test] alone) at the bottom of the stack and procedures without attributes above it. Event subscribers of
// platform table and page events (no event frame), helpers of subscribers, handlers and other codeunits keep main's answer.
// Each test a codeunit of its own.
table 50250 "HV3 Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[20]) { }
        field(3; Status; Integer) { }
        field(5; Code; Code[10])
        {
            trigger OnValidate()
            begin
                Check(Rec);
            end;
        }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    local procedure Check(R: Record "HV3 Row")
    var
        Log: Codeunit "HV3 Log";
    begin
        Log.Put('f={' + R.GetFilters() + '} n=' + Format(R.Count()) + ' key=' + R.CurrentKey() + ' asc=' + Format(R.Ascending()));
    end;
}

// Raises the platform's OnAfterInsertEvent and OnAfterValidateEvent for the subscribers that read and validate HV3 Row.
table 50251 "HV3 Ev"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Note; Text[20]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

// Raises OnAfterInsertEvent for the subscriber that only reads, into a single-instance codeunit's global.
table 50252 "HV3 Ev Read"
{
    fields
    {
        field(1; Id; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

page 50253 "HV3 Rows"
{
    PageType = List;
    SourceTable = "HV3 Row";
    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(Id; Rec.Id) { }
                field(Code; Rec.Code) { }
            }
        }
    }
}

page 50254 "HV3 Ev Page"
{
    PageType = Card;
    SourceTable = "HV3 Ev";
    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { }
        }
    }
}

codeunit 50255 "HV3 Log"
{
    SingleInstance = true;
    var
        Last: Text;

    procedure Put(Value: Text)
    begin
        Last := Value;
    end;

    procedure Take(): Text
    begin
        exit(Last);
    end;
}

codeunit 50256 "HV3 Table Subscriber"
{
    [EventSubscriber(ObjectType::Table, Database::"HV3 Ev", 'OnAfterInsertEvent', '', false, false)]
    local procedure ValidateOnAfterInsert(var Rec: Record "HV3 Ev"; RunTrigger: Boolean)
    var
        Row: Record "HV3 Row";
    begin
        Row.SetRange(Status, 0);
        Row.FindFirst();
        Row.Validate(Code, 'X');
    end;

    [EventSubscriber(ObjectType::Table, Database::"HV3 Ev", 'OnAfterValidateEvent', 'Note', false, false)]
    local procedure ValidateOnAfterValidateNote(var Rec: Record "HV3 Ev"; var xRec: Record "HV3 Ev"; CurrFieldNo: Integer)
    var
        Row: Record "HV3 Row";
    begin
        Row.SetRange(Status, 0);
        Row.FindFirst();
        Row.Validate(Code, 'X');
    end;

    [EventSubscriber(ObjectType::Page, Page::"HV3 Ev Page", 'OnOpenPageEvent', '', false, false)]
    local procedure ValidateOnOpenPage(var Rec: Record "HV3 Ev")
    var
        Row: Record "HV3 Row";
    begin
        Row.SetRange(Status, 0);
        Row.FindFirst();
        Row.Validate(Code, 'X');
    end;
}

codeunit 50257 "HV3 Holder"
{
    SingleInstance = true;
    var
        GRow: Record "HV3 Row";

    [EventSubscriber(ObjectType::Table, Database::"HV3 Ev Read", 'OnAfterInsertEvent', '', false, false)]
    local procedure ReadOnAfterInsert(var Rec: Record "HV3 Ev Read"; RunTrigger: Boolean)
    begin
        GRow.SetRange(Status, 0);
        GRow.FindFirst();
    end;

    procedure ValidateHeld()
    begin
        GRow.Validate(Code, 'X');
    end;
}

codeunit 50258 "HV3 Publisher"
{
    [IntegrationEvent(false, false)]
    procedure OnHelp()
    begin
    end;
}

codeunit 50259 "HV3 Helper Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"HV3 Publisher", 'OnHelp', '', false, false)]
    local procedure HelpIn()
    begin
        ReadAndValidate();
    end;

    local procedure ReadAndValidate()
    var
        Row: Record "HV3 Row";
    begin
        Row.SetRange(Status, 0);
        Row.FindFirst();
        Row.Validate(Code, 'X');
    end;
}

// A codeunit that is not the test codeunit: its procedure reads and validates, called from the test method.
codeunit 50260 "HV3 Other"
{
    procedure ReadAndValidate()
    var
        Row: Record "HV3 Row";
    begin
        Row.SetRange(Status, 0);
        Row.FindFirst();
        Row.Validate(Code, 'X');
    end;
}

codeunit 50270 "NB HV3 A_ControlInTestMethod_F"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "HV3 Row";
    begin
        R.DeleteAll();
        AddRow(1, 'C', 0);
        AddRow(2, 'B', 0);
        AddRow(3, 'A', 1);
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[20]; NewStatus: Integer)
    var
        R: Record "HV3 Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Status := NewStatus;
        R.Insert();
    end;

    local procedure ExpectLogged(Want: Text)
    var
        Log: Codeunit "HV3 Log";
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> Want then
            Error('%1', Got);
    end;

    [Test]
    procedure A_ControlInTestMethod_Flagged()
    var
        R: Record "HV3 Row";
    begin
        Seed();
        R.SetRange(Status, 0);
        R.FindFirst();
        R.Validate(Code, 'X');
        ExpectLogged('f={} n=3 key=Id asc=Yes');
    end;
}

codeunit 50271 "NB HV3 A_ValidateInTableEventS"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "HV3 Row";
    begin
        R.DeleteAll();
        AddRow(1, 'C', 0);
        AddRow(2, 'B', 0);
        AddRow(3, 'A', 1);
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[20]; NewStatus: Integer)
    var
        R: Record "HV3 Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Status := NewStatus;
        R.Insert();
    end;

    local procedure ExpectLogged(Want: Text)
    var
        Log: Codeunit "HV3 Log";
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> Want then
            Error('%1', Got);
    end;

    [Test]
    procedure A_ValidateInTableEventSubscriber_Refused()
    var
        Ev: Record "HV3 Ev";
    begin
        Seed();
        Ev.Id := 1;
        Ev.Insert(true);
        ExpectLogged('f={} n=3 key=Id asc=Yes');
    end;
}

codeunit 50272 "NB HV3 A_ReadInTableEventSubsc"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "HV3 Row";
    begin
        R.DeleteAll();
        AddRow(1, 'C', 0);
        AddRow(2, 'B', 0);
        AddRow(3, 'A', 1);
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[20]; NewStatus: Integer)
    var
        R: Record "HV3 Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Status := NewStatus;
        R.Insert();
    end;

    local procedure ExpectLogged(Want: Text)
    var
        Log: Codeunit "HV3 Log";
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> Want then
            Error('%1', Got);
    end;

    [Test]
    procedure A_ReadInTableEventSubscriber_Refused()
    var
        Ev: Record "HV3 Ev Read";
        Holder: Codeunit "HV3 Holder";
    begin
        Seed();
        Ev.Id := 1;
        Ev.Insert(true);
        Holder.ValidateHeld();
        ExpectLogged('f={} n=3 key=Id asc=Yes');
    end;
}

codeunit 50273 "NB HV3 A_ValidateInOnAfterVali"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "HV3 Row";
    begin
        R.DeleteAll();
        AddRow(1, 'C', 0);
        AddRow(2, 'B', 0);
        AddRow(3, 'A', 1);
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[20]; NewStatus: Integer)
    var
        R: Record "HV3 Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Status := NewStatus;
        R.Insert();
    end;

    local procedure ExpectLogged(Want: Text)
    var
        Log: Codeunit "HV3 Log";
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> Want then
            Error('%1', Got);
    end;

    [Test]
    procedure A_ValidateInOnAfterValidateEventSubscriber_Refused()
    var
        Ev: Record "HV3 Ev";
    begin
        Seed();
        Ev.Validate(Note, 'N');
        ExpectLogged('f={} n=3 key=Id asc=Yes');
    end;
}

codeunit 50274 "NB HV3 A_ValidateInOpenPageEve"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "HV3 Row";
    begin
        R.DeleteAll();
        AddRow(1, 'C', 0);
        AddRow(2, 'B', 0);
        AddRow(3, 'A', 1);
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[20]; NewStatus: Integer)
    var
        R: Record "HV3 Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Status := NewStatus;
        R.Insert();
    end;

    local procedure ExpectLogged(Want: Text)
    var
        Log: Codeunit "HV3 Log";
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> Want then
            Error('%1', Got);
    end;

    [Test]
    procedure A_ValidateInOpenPageEventSubscriber_Refused()
    var
        P: TestPage "HV3 Ev Page";
    begin
        Seed();
        P.OpenView();
        P.Close();
        ExpectLogged('f={} n=3 key=Id asc=Yes');
    end;
}

codeunit 50275 "NB HV3 A_ValidateInHelperOfSub"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "HV3 Row";
    begin
        R.DeleteAll();
        AddRow(1, 'C', 0);
        AddRow(2, 'B', 0);
        AddRow(3, 'A', 1);
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[20]; NewStatus: Integer)
    var
        R: Record "HV3 Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Status := NewStatus;
        R.Insert();
    end;

    local procedure ExpectLogged(Want: Text)
    var
        Log: Codeunit "HV3 Log";
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> Want then
            Error('%1', Got);
    end;

    [Test]
    procedure A_ValidateInHelperOfSubscriber_Refused()
    var
        Pub: Codeunit "HV3 Publisher";
    begin
        Seed();
        Pub.OnHelp();
        ExpectLogged('f={} n=3 key=Id asc=Yes');
    end;
}

codeunit 50276 "NB HV3 A_ValidateInModalPageHa"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "HV3 Row";
    begin
        R.DeleteAll();
        AddRow(1, 'C', 0);
        AddRow(2, 'B', 0);
        AddRow(3, 'A', 1);
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[20]; NewStatus: Integer)
    var
        R: Record "HV3 Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Status := NewStatus;
        R.Insert();
    end;

    local procedure ExpectLogged(Want: Text)
    var
        Log: Codeunit "HV3 Log";
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> Want then
            Error('%1', Got);
    end;

    [ModalPageHandler]
    procedure ReadAndValidateHandler(var P: TestPage "HV3 Rows")
    var
        R: Record "HV3 Row";
    begin
        R.SetRange(Status, 0);
        R.FindFirst();
        R.Validate(Code, 'X');
        P.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('ReadAndValidateHandler')]
    procedure A_ValidateInModalPageHandler_Refused()
    begin
        Seed();
        Page.RunModal(Page::"HV3 Rows");
        ExpectLogged('f={} n=3 key=Id asc=Yes');
    end;
}

codeunit 50277 "NB HV3 A_ValidateInTestWithHan"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "HV3 Row";
    begin
        R.DeleteAll();
        AddRow(1, 'C', 0);
        AddRow(2, 'B', 0);
        AddRow(3, 'A', 1);
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[20]; NewStatus: Integer)
    var
        R: Record "HV3 Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Status := NewStatus;
        R.Insert();
    end;

    local procedure ExpectLogged(Want: Text)
    var
        Log: Codeunit "HV3 Log";
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> Want then
            Error('%1', Got);
    end;

    [ConfirmHandler]
    procedure UnusedConfirm(Question: Text[1024]; var Reply: Boolean)
    begin
        Reply := true;
    end;

    [Test]
    [HandlerFunctions('UnusedConfirm')]
    procedure A_ValidateInTestWithHandlerFunctions_Refused()
    var
        R: Record "HV3 Row";
    begin
        Seed();
        R.SetRange(Status, 0);
        R.FindFirst();
        R.Validate(Code, 'X');
        if Confirm('Q') then;
        ExpectLogged('f={} n=3 key=Id asc=Yes');
    end;
}

codeunit 50278 "NB HV3 A_ValidateInOtherCodeun"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "HV3 Row";
    begin
        R.DeleteAll();
        AddRow(1, 'C', 0);
        AddRow(2, 'B', 0);
        AddRow(3, 'A', 1);
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[20]; NewStatus: Integer)
    var
        R: Record "HV3 Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Status := NewStatus;
        R.Insert();
    end;

    local procedure ExpectLogged(Want: Text)
    var
        Log: Codeunit "HV3 Log";
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> Want then
            Error('%1', Got);
    end;

    [Test]
    procedure A_ValidateInOtherCodeunit_Refused()
    var
        Other: Codeunit "HV3 Other";
    begin
        Seed();
        Other.ReadAndValidate();
        ExpectLogged('f={} n=3 key=Id asc=Yes');
    end;
}

codeunit 50279 "NB HV3 A_ValidateInTryFunction"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "HV3 Row";
    begin
        R.DeleteAll();
        AddRow(1, 'C', 0);
        AddRow(2, 'B', 0);
        AddRow(3, 'A', 1);
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[20]; NewStatus: Integer)
    var
        R: Record "HV3 Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Status := NewStatus;
        R.Insert();
    end;

    local procedure ExpectLogged(Want: Text)
    var
        Log: Codeunit "HV3 Log";
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> Want then
            Error('%1', Got);
    end;

    [TryFunction]
    local procedure TryReadAndValidate()
    var
        R: Record "HV3 Row";
    begin
        R.SetRange(Status, 0);
        R.FindFirst();
        R.Validate(Code, 'X');
    end;

    [Test]
    procedure A_ValidateInTryFunction_Refused()
    begin
        Seed();
        if not TryReadAndValidate() then
            Error('try failed');
        ExpectLogged('f={} n=3 key=Id asc=Yes');
    end;
}
