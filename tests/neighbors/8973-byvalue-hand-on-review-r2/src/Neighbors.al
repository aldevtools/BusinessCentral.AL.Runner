// Review round 2 of al-runner PR 9775 (issue 8973): group A serves only a codeunit's record that read its row with Get or
// FindFirst and ran no other record method since but Validate, Insert and Modify of AL code. Each test a codeunit of its own.
table 50200 "HV2 Row"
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
        // Table 7501 Value (Base App): TestField on Rec in the OnValidate before the hand-on (SCM 137413).
        field(6; Code2; Code[10])
        {
            trigger OnValidate()
            begin
                TestField(Code2);
                Check(Rec);
            end;
        }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    trigger OnInsert()
    begin
        Check(Rec);
    end;

    trigger OnModify()
    begin
        Check(Rec);
    end;

    procedure CallOwn()
    begin
        Check(Rec);
    end;

    local procedure Check(R: Record "HV2 Row")
    var
        Log: Codeunit "HV2 Log";
    begin
        Log.Put('f={' + R.GetFilters() + '} n=' + Format(R.Count()) + ' key=' + R.CurrentKey() + ' asc=' + Format(R.Ascending()));
    end;
}

page 50201 "HV2 Rows"
{
    PageType = List;
    SourceTable = "HV2 Row";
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
    actions
    {
        area(Processing)
        {
            action(ValidateCode)
            {
                trigger OnAction()
                begin
                    Rec.Validate(Code, 'P');
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Status, 0);
        Rec.FilterGroup(0);
    end;
}

codeunit 50202 "HV2 Log"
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

codeunit 50203 "HV2 Subscriber"
{
    EventSubscriberInstance = StaticAutomatic;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"HV2 Publisher", 'OnRead', '', false, false)]
    local procedure ReadIn(var R: Record "HV2 Row")
    begin
        R.FindFirst();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"HV2 Publisher", 'OnValidateCode', '', false, false)]
    local procedure ValidateIn(var R: Record "HV2 Row")
    begin
        R.Validate(Code, 'X');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"HV2 Publisher", 'OnCallOwn', '', false, false)]
    local procedure CallOwnIn(var R: Record "HV2 Row")
    begin
        R.CallOwn();
    end;
}

codeunit 50204 "HV2 Publisher"
{
    [IntegrationEvent(false, false)]
    procedure OnRead(var R: Record "HV2 Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnValidateCode(var R: Record "HV2 Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnCallOwn(var R: Record "HV2 Row")
    begin
    end;
}

codeunit 50210 "NB HV2 A_Validate_Group0FindFi"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "HV2 Row";
    begin
        R.DeleteAll();
        AddRow(1, 'C', 0);
        AddRow(2, 'B', 0);
        AddRow(3, 'A', 1);
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[20]; NewStatus: Integer)
    var
        R: Record "HV2 Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Status := NewStatus;
        R.Insert();
    end;

    local procedure ExpectLogged(Want: Text)
    var
        Log: Codeunit "HV2 Log";
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> Want then
            Error('%1', Got);
    end;

    [Test]
    procedure A_Validate_Group0FindFirst_Flagged()
    var
        R: Record "HV2 Row";
    begin
        Seed();
        R.SetRange(Status, 0);
        R.FindFirst();
        R.Validate(Code, 'X');
        ExpectLogged('f={} n=3 key=Id asc=Yes');
    end;
}

codeunit 50211 "NB HV2 A_Validate_Get_Flagged"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "HV2 Row";
    begin
        R.DeleteAll();
        AddRow(1, 'C', 0);
        AddRow(2, 'B', 0);
        AddRow(3, 'A', 1);
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[20]; NewStatus: Integer)
    var
        R: Record "HV2 Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Status := NewStatus;
        R.Insert();
    end;

    local procedure ExpectLogged(Want: Text)
    var
        Log: Codeunit "HV2 Log";
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> Want then
            Error('%1', Got);
    end;

    [Test]
    procedure A_Validate_Get_Flagged()
    var
        R: Record "HV2 Row";
    begin
        Seed();
        R.SetRange(Status, 0);
        R.Get(1);
        R.Validate(Code, 'X');
        ExpectLogged('f={} n=3 key=Id asc=Yes');
    end;
}

codeunit 50212 "NB HV2 A_Insert_Group0FindFirs"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "HV2 Row";
    begin
        R.DeleteAll();
        AddRow(1, 'C', 0);
        AddRow(2, 'B', 0);
        AddRow(3, 'A', 1);
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[20]; NewStatus: Integer)
    var
        R: Record "HV2 Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Status := NewStatus;
        R.Insert();
    end;

    local procedure ExpectLogged(Want: Text)
    var
        Log: Codeunit "HV2 Log";
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> Want then
            Error('%1', Got);
    end;

    [Test]
    procedure A_Insert_Group0FindFirst_Flagged()
    var
        R: Record "HV2 Row";
    begin
        Seed();
        R.SetRange(Status, 0);
        R.FindFirst();
        R.Id := 9;
        R.Insert(true);
        ExpectLogged('f={} n=3 key=Id asc=Yes');
    end;
}

codeunit 50213 "NB HV2 A_Modify_Group0FindFirs"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "HV2 Row";
    begin
        R.DeleteAll();
        AddRow(1, 'C', 0);
        AddRow(2, 'B', 0);
        AddRow(3, 'A', 1);
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[20]; NewStatus: Integer)
    var
        R: Record "HV2 Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Status := NewStatus;
        R.Insert();
    end;

    local procedure ExpectLogged(Want: Text)
    var
        Log: Codeunit "HV2 Log";
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> Want then
            Error('%1', Got);
    end;

    [Test]
    procedure A_Modify_Group0FindFirst_Flagged()
    var
        R: Record "HV2 Row";
    begin
        Seed();
        R.SetRange(Status, 0);
        R.FindFirst();
        R.Name := 'M';
        R.Modify(true);
        ExpectLogged('f={} n=3 key=Id asc=Yes');
    end;
}

codeunit 50214 "NB HV2 A_CallOwn_Group0FindFir"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "HV2 Row";
    begin
        R.DeleteAll();
        AddRow(1, 'C', 0);
        AddRow(2, 'B', 0);
        AddRow(3, 'A', 1);
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[20]; NewStatus: Integer)
    var
        R: Record "HV2 Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Status := NewStatus;
        R.Insert();
    end;

    local procedure ExpectLogged(Want: Text)
    var
        Log: Codeunit "HV2 Log";
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> Want then
            Error('%1', Got);
    end;

    [Test]
    procedure A_CallOwn_Group0FindFirst_Flagged()
    var
        R: Record "HV2 Row";
    begin
        Seed();
        R.SetRange(Status, 0);
        R.FindFirst();
        R.CallOwn();
        ExpectLogged('f={} n=3 key=Id asc=Yes');
    end;
}

codeunit 50215 "NB HV2 A_InitAfterRead_Validat"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "HV2 Row";
    begin
        R.DeleteAll();
        AddRow(1, 'C', 0);
        AddRow(2, 'B', 0);
        AddRow(3, 'A', 1);
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[20]; NewStatus: Integer)
    var
        R: Record "HV2 Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Status := NewStatus;
        R.Insert();
    end;

    local procedure ExpectLogged(Want: Text)
    var
        Log: Codeunit "HV2 Log";
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> Want then
            Error('%1', Got);
    end;

    [Test]
    procedure A_InitAfterRead_Validate_Refused()
    var
        R: Record "HV2 Row";
    begin
        Seed();
        R.SetRange(Status, 0);
        R.Get(1);
        R.Init();
        R.Validate(Code, 'X');
        ExpectLogged('');
    end;
}

codeunit 50216 "NB HV2 A_InitAfterRead_Insert_"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "HV2 Row";
    begin
        R.DeleteAll();
        AddRow(1, 'C', 0);
        AddRow(2, 'B', 0);
        AddRow(3, 'A', 1);
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[20]; NewStatus: Integer)
    var
        R: Record "HV2 Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Status := NewStatus;
        R.Insert();
    end;

    local procedure ExpectLogged(Want: Text)
    var
        Log: Codeunit "HV2 Log";
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> Want then
            Error('%1', Got);
    end;

    [Test]
    procedure A_InitAfterRead_Insert_Refused()
    var
        R: Record "HV2 Row";
    begin
        Seed();
        R.SetRange(Status, 0);
        R.FindFirst();
        R.Init();
        R.Id := 9;
        R.Insert(true);
        ExpectLogged('');
    end;
}

codeunit 50217 "NB HV2 A_ResetAfterRead_Valida"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "HV2 Row";
    begin
        R.DeleteAll();
        AddRow(1, 'C', 0);
        AddRow(2, 'B', 0);
        AddRow(3, 'A', 1);
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[20]; NewStatus: Integer)
    var
        R: Record "HV2 Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Status := NewStatus;
        R.Insert();
    end;

    local procedure ExpectLogged(Want: Text)
    var
        Log: Codeunit "HV2 Log";
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> Want then
            Error('%1', Got);
    end;

    [Test]
    procedure A_ResetAfterRead_Validate_Refused()
    var
        R: Record "HV2 Row";
    begin
        Seed();
        R.SetRange(Status, 0);
        R.FindFirst();
        R.Reset();
        R.SetRange(Status, 0);
        R.Validate(Code, 'X');
        ExpectLogged('');
    end;
}

codeunit 50218 "NB HV2 A_AssignAfterRead_Valid"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "HV2 Row";
    begin
        R.DeleteAll();
        AddRow(1, 'C', 0);
        AddRow(2, 'B', 0);
        AddRow(3, 'A', 1);
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[20]; NewStatus: Integer)
    var
        R: Record "HV2 Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Status := NewStatus;
        R.Insert();
    end;

    local procedure ExpectLogged(Want: Text)
    var
        Log: Codeunit "HV2 Log";
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> Want then
            Error('%1', Got);
    end;

    [Test]
    procedure A_AssignAfterRead_Validate_Refused()
    var
        R: Record "HV2 Row";
        Other: Record "HV2 Row";
    begin
        Seed();
        R.SetRange(Status, 0);
        R.FindFirst();
        Other.Get(2);
        R := Other;
        R.Validate(Code, 'X');
        ExpectLogged('');
    end;
}

codeunit 50219 "NB HV2 A_CopyOfRead_Validate_R"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "HV2 Row";
    begin
        R.DeleteAll();
        AddRow(1, 'C', 0);
        AddRow(2, 'B', 0);
        AddRow(3, 'A', 1);
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[20]; NewStatus: Integer)
    var
        R: Record "HV2 Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Status := NewStatus;
        R.Insert();
    end;

    local procedure ExpectLogged(Want: Text)
    var
        Log: Codeunit "HV2 Log";
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> Want then
            Error('%1', Got);
    end;

    [Test]
    procedure A_CopyOfRead_Validate_Refused()
    var
        R: Record "HV2 Row";
        Other: Record "HV2 Row";
    begin
        Seed();
        Other.SetRange(Status, 0);
        Other.FindFirst();
        R.Copy(Other);
        R.Validate(Code, 'X');
        ExpectLogged('');
    end;
}

codeunit 50220 "NB HV2 A_FindSetRead_Validate_"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "HV2 Row";
    begin
        R.DeleteAll();
        AddRow(1, 'C', 0);
        AddRow(2, 'B', 0);
        AddRow(3, 'A', 1);
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[20]; NewStatus: Integer)
    var
        R: Record "HV2 Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Status := NewStatus;
        R.Insert();
    end;

    local procedure ExpectLogged(Want: Text)
    var
        Log: Codeunit "HV2 Log";
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> Want then
            Error('%1', Got);
    end;

    [Test]
    procedure A_FindSetRead_Validate_Refused()
    var
        R: Record "HV2 Row";
    begin
        Seed();
        R.SetRange(Status, 0);
        R.FindSet();
        R.Validate(Code, 'X');
        ExpectLogged('');
    end;
}

codeunit 50221 "NB HV2 A_ReadInSubscriber_Vali"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "HV2 Row";
    begin
        R.DeleteAll();
        AddRow(1, 'C', 0);
        AddRow(2, 'B', 0);
        AddRow(3, 'A', 1);
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[20]; NewStatus: Integer)
    var
        R: Record "HV2 Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Status := NewStatus;
        R.Insert();
    end;

    local procedure ExpectLogged(Want: Text)
    var
        Log: Codeunit "HV2 Log";
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> Want then
            Error('%1', Got);
    end;

    [Test]
    procedure A_ReadInSubscriber_Validate_Refused()
    var
        R: Record "HV2 Row";
        Pub: Codeunit "HV2 Publisher";
    begin
        Seed();
        R.SetRange(Status, 0);
        Pub.OnRead(R);
        R.Validate(Code, 'X');
        ExpectLogged('');
    end;
}

codeunit 50222 "NB HV2 A_ReadByRecordRef_Valid"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "HV2 Row";
    begin
        R.DeleteAll();
        AddRow(1, 'C', 0);
        AddRow(2, 'B', 0);
        AddRow(3, 'A', 1);
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[20]; NewStatus: Integer)
    var
        R: Record "HV2 Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Status := NewStatus;
        R.Insert();
    end;

    local procedure ExpectLogged(Want: Text)
    var
        Log: Codeunit "HV2 Log";
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> Want then
            Error('%1', Got);
    end;

    [Test]
    procedure A_ReadByRecordRef_Validate_Refused()
    var
        R: Record "HV2 Row";
        RR: RecordRef;
    begin
        Seed();
        R.SetRange(Status, 0);
        RR.GetTable(R);
        RR.FindFirst();
        RR.SetTable(R);
        R.Validate(Code, 'X');
        ExpectLogged('');
    end;
}

codeunit 50223 "NB HV2 A_FieldRefValidate_Refu"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "HV2 Row";
    begin
        R.DeleteAll();
        AddRow(1, 'C', 0);
        AddRow(2, 'B', 0);
        AddRow(3, 'A', 1);
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[20]; NewStatus: Integer)
    var
        R: Record "HV2 Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Status := NewStatus;
        R.Insert();
    end;

    local procedure ExpectLogged(Want: Text)
    var
        Log: Codeunit "HV2 Log";
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> Want then
            Error('%1', Got);
    end;

    [Test]
    procedure A_FieldRefValidate_Refused()
    var
        R: Record "HV2 Row";
        RR: RecordRef;
    begin
        Seed();
        R.SetRange(Status, 0);
        R.FindFirst();
        RR.GetTable(R);
        RR.Field(5).Validate('X');
        ExpectLogged('');
    end;
}

codeunit 50224 "NB HV2 A_PageNewLine_SetValue_"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "HV2 Row";
    begin
        R.DeleteAll();
        AddRow(1, 'C', 0);
        AddRow(2, 'B', 0);
        AddRow(3, 'A', 1);
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[20]; NewStatus: Integer)
    var
        R: Record "HV2 Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Status := NewStatus;
        R.Insert();
    end;

    local procedure ExpectLogged(Want: Text)
    var
        Log: Codeunit "HV2 Log";
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> Want then
            Error('%1', Got);
    end;

    [Test]
    procedure A_PageNewLine_SetValue_Refused()
    var
        R: Record "HV2 Row";
        Rows: TestPage "HV2 Rows";
    begin
        Seed();
        R.SetRange(Status, 0);
        Rows.Trap();
        Page.Run(Page::"HV2 Rows", R);
        Rows.New();
        Rows.Code.SetValue('X');
        ExpectLogged('');
    end;
}

codeunit 50225 "NB HV2 A_PageStoredRow_SetValu"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "HV2 Row";
    begin
        R.DeleteAll();
        AddRow(1, 'C', 0);
        AddRow(2, 'B', 0);
        AddRow(3, 'A', 1);
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[20]; NewStatus: Integer)
    var
        R: Record "HV2 Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Status := NewStatus;
        R.Insert();
    end;

    local procedure ExpectLogged(Want: Text)
    var
        Log: Codeunit "HV2 Log";
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> Want then
            Error('%1', Got);
    end;

    [Test]
    procedure A_PageStoredRow_SetValue_Refused()
    var
        R: Record "HV2 Row";
        Rows: TestPage "HV2 Rows";
    begin
        Seed();
        R.SetRange(Status, 0);
        Rows.Trap();
        Page.Run(Page::"HV2 Rows", R);
        Rows.First();
        Rows.Code.SetValue('X');
        ExpectLogged('');
    end;
}

codeunit 50226 "NB HV2 A_PageAction_Validate_R"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "HV2 Row";
    begin
        R.DeleteAll();
        AddRow(1, 'C', 0);
        AddRow(2, 'B', 0);
        AddRow(3, 'A', 1);
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[20]; NewStatus: Integer)
    var
        R: Record "HV2 Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Status := NewStatus;
        R.Insert();
    end;

    local procedure ExpectLogged(Want: Text)
    var
        Log: Codeunit "HV2 Log";
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> Want then
            Error('%1', Got);
    end;

    [Test]
    procedure A_PageAction_Validate_Refused()
    var
        R: Record "HV2 Row";
        Rows: TestPage "HV2 Rows";
    begin
        Seed();
        R.SetRange(Status, 0);
        Rows.Trap();
        Page.Run(Page::"HV2 Rows", R);
        Rows.First();
        Rows.ValidateCode.Invoke();
        ExpectLogged('');
    end;
}

codeunit 50227 "NB HV2 A_ValidateInSubscriber_"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "HV2 Row";
    begin
        R.DeleteAll();
        AddRow(1, 'C', 0);
        AddRow(2, 'B', 0);
        AddRow(3, 'A', 1);
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[20]; NewStatus: Integer)
    var
        R: Record "HV2 Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Status := NewStatus;
        R.Insert();
    end;

    local procedure ExpectLogged(Want: Text)
    var
        Log: Codeunit "HV2 Log";
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> Want then
            Error('%1', Got);
    end;

    [Test]
    procedure A_ValidateInSubscriber_Refused()
    var
        R: Record "HV2 Row";
        Pub: Codeunit "HV2 Publisher";
    begin
        Seed();
        R.SetRange(Status, 0);
        R.FindFirst();
        Pub.OnValidateCode(R);
        ExpectLogged('');
    end;
}

codeunit 50228 "NB HV2 A_CallOwnInSubscriber_R"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "HV2 Row";
    begin
        R.DeleteAll();
        AddRow(1, 'C', 0);
        AddRow(2, 'B', 0);
        AddRow(3, 'A', 1);
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[20]; NewStatus: Integer)
    var
        R: Record "HV2 Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Status := NewStatus;
        R.Insert();
    end;

    local procedure ExpectLogged(Want: Text)
    var
        Log: Codeunit "HV2 Log";
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> Want then
            Error('%1', Got);
    end;

    [Test]
    procedure A_CallOwnInSubscriber_Refused()
    var
        R: Record "HV2 Row";
        Pub: Codeunit "HV2 Publisher";
    begin
        Seed();
        R.SetRange(Status, 0);
        R.FindFirst();
        Pub.OnCallOwn(R);
        ExpectLogged('');
    end;
}

codeunit 50229 "NB HV2 A_TestFieldInTrigger_Re"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "HV2 Row";
    begin
        R.DeleteAll();
        AddRow(1, 'C', 0);
        AddRow(2, 'B', 0);
        AddRow(3, 'A', 1);
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[20]; NewStatus: Integer)
    var
        R: Record "HV2 Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Status := NewStatus;
        R.Insert();
    end;

    local procedure ExpectLogged(Want: Text)
    var
        Log: Codeunit "HV2 Log";
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> Want then
            Error('%1', Got);
    end;

    [Test]
    procedure A_TestFieldInTrigger_Refused()
    var
        R: Record "HV2 Row";
    begin
        Seed();
        R.SetRange(Status, 0);
        R.FindFirst();
        R.Validate(Code2, 'X');
        ExpectLogged('');
    end;
}
